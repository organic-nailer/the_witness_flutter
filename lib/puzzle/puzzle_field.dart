import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:the_witness_flutter/component/lockable_listener.dart';
import 'package:the_witness_flutter/puzzle/cursor_strategy.dart';
import 'package:the_witness_flutter/puzzle/puzzle_board_view.dart';
import 'package:the_witness_flutter/util.dart';

enum PuzzleInteractionType { keyMouse, touch }

enum PuzzleFieldStatus { inactive, activeFree, activePuzzle }

sealed class PuzzleStateData {}

class StartPuzzle extends PuzzleStateData {
  final Offset startPosition;

  StartPuzzle(this.startPosition);
}

class EndPuzzle extends PuzzleStateData {
  final bool isCompleted;

  EndPuzzle(this.isCompleted);
}

abstract class PuzzleFieldInterface {
  void registerBoard(PuzzleBoardInterface board);
  void unregisterBoard(PuzzleBoardInterface board);
  RenderObject? get renderObject;
  void updatePuzzleState(PuzzleBoardInterface board, PuzzleStateData data);
  void setCanSolve(bool value);
}

class PuzzleFieldInteractor extends InheritedWidget {
  final PuzzleFieldState? _state;

  const PuzzleFieldInteractor(this._state, {super.key, required super.child})
    : super();

  @override
  bool updateShouldNotify(PuzzleFieldInteractor oldWidget) {
    return true;
  }

  static PuzzleFieldInterface? maybeOf(
    BuildContext context, {
    bool listen = true,
  }) {
    return listen
        ? context
              .dependOnInheritedWidgetOfExactType<PuzzleFieldInteractor>()
              ?._state
        : context
              .findAncestorWidgetOfExactType<PuzzleFieldInteractor>()
              ?._state;
  }
}

class PuzzleField extends StatefulWidget {
  final Widget? child;
  const PuzzleField({super.key, this.child});

  @override
  State<PuzzleField> createState() => PuzzleFieldState();
}

typedef PuzzleFieldCursorDownListener = void Function(Offset localPosition);

class PuzzleFieldState extends State<PuzzleField>
    implements PuzzleFieldInterface {
  late final FocusNode _focusNode;
  PuzzleFieldStatus status = PuzzleFieldStatus.inactive;
  PuzzleInteractionType interactionType = PuzzleInteractionType.touch;
  Offset? cursorPosition;

  LockableListenerController? _lockableListenerController;
  CursorStrategy cursorStrategy = InactiveCursorStrategy();
  PuzzleBoardInterface? _targetBoard;

  final Set<PuzzleBoardInterface> _registeredBoards = {};

  bool canSolve = false;
  @override
  void setCanSolve(bool value) {
    setState(() {
      canSolve = value;
    });
  }

  @override
  void registerBoard(PuzzleBoardInterface board) {
    _registeredBoards.add(board);
  }

  @override
  void unregisterBoard(PuzzleBoardInterface board) {
    _registeredBoards.remove(board);
  }

  @override
  RenderObject? get renderObject {
    return context.findRenderObject();
  }

  @override
  void updatePuzzleState(PuzzleBoardInterface board, PuzzleStateData data) {
    if (data is StartPuzzle) {
      if (interactionType == PuzzleInteractionType.touch) {
        assert(status == PuzzleFieldStatus.inactive);
        setState(() {
          status = PuzzleFieldStatus.activePuzzle;
          cursorStrategy = FreeCursorStrategy();
          _targetBoard = board;
        });
      } else if (interactionType == PuzzleInteractionType.keyMouse) {
        assert(status == PuzzleFieldStatus.activeFree);
        final renderBox = board.renderObject as RenderBox;
        final matrix = context.findRenderObject()!.getTransformTo(renderBox);
        print('Start puzzle at: ${data.startPosition}');
        final inv = Matrix4.inverted(matrix);
        setState(() {
          cursorPosition = inv.transformOffset(data.startPosition);
          status = PuzzleFieldStatus.activePuzzle;
          cursorStrategy = PuzzleMoveCursorStrategy(board, this);
          _targetBoard = board;
        });
      }
    } else if (data is EndPuzzle) {
      print('End puzzle with completion status: ${data.isCompleted}');
      if (data.isCompleted) {
        // Handle completion logic
        print('Puzzle completed successfully!');
      } else {
        // Handle incomplete logic
        print('Puzzle was not completed.');
        _targetBoard?.freePuzzleStack();
      }
      if (interactionType == PuzzleInteractionType.touch) {
        setState(() {
          status = PuzzleFieldStatus.inactive;
          cursorStrategy = InactiveCursorStrategy();
          cursorPosition = null;
          _targetBoard = null;
        });
        return;
      } else {
        setState(() {
          status = PuzzleFieldStatus.activeFree;
          cursorStrategy = FreeCursorStrategy();
          _targetBoard = null;
        });
      }
      // Handle end puzzle logic
    }
  }

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _lockableListenerController = LockableListenerController();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _lockableListenerController?.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.space) {
      if (status == PuzzleFieldStatus.inactive) {
        setState(() {
          status = PuzzleFieldStatus.activeFree;
          interactionType = PuzzleInteractionType.keyMouse;
          cursorStrategy = FreeCursorStrategy();
        });
        _lockableListenerController?.startLock();
        return;
      }

      if (status == PuzzleFieldStatus.activeFree) {
        setState(() {
          status = PuzzleFieldStatus.inactive;
          interactionType = PuzzleInteractionType.keyMouse;
          cursorStrategy = InactiveCursorStrategy();
        });
        _lockableListenerController?.stopLock();
        return;
      }

      if (status == PuzzleFieldStatus.activePuzzle) {
        setState(() {
          status = PuzzleFieldStatus.activeFree;
          interactionType = PuzzleInteractionType.keyMouse;
          cursorStrategy = FreeCursorStrategy();
          _targetBoard?.freePuzzleStack();
          _targetBoard = null;
        });

        return;
      }
    }
  }

  void _onPointerMoved(
    Offset position,
    Offset delta, {
    bool isClicking = false,
  }) {
    setState(() {
      cursorPosition = cursorStrategy.handleCursorMove(
        cursorPosition ?? Offset.zero,
        position,
        delta,
      );
    });
    if (interactionType == PuzzleInteractionType.touch &&
        status == PuzzleFieldStatus.activePuzzle &&
        isClicking) {
      cursorPosition = position;
      for (var board in _registeredBoards) {
        final renderBox = board.renderObject as RenderBox;
        final matrix = context.findRenderObject()!.getTransformTo(renderBox);
        final offset = matrix.transformOffset(cursorPosition!);
        if (offset.dx < 0 ||
            offset.dy < 0 ||
            offset.dx > renderBox.size.width ||
            offset.dy > renderBox.size.height) {
          continue; // Ignore clicks outside the target area
        }
        print("hogehoge33");
        board.handlePointerDown(
          offset,
          interactionType == PuzzleInteractionType.keyMouse,
        );
        return;
      }
    }
  }

  void _onPointerDown(Offset localPosition) {
    if (status == PuzzleFieldStatus.inactive) return;
    if (interactionType == PuzzleInteractionType.touch) {
      cursorPosition = localPosition;
    }
    if (cursorPosition == null) return;
    for (var board in _registeredBoards) {
      final renderBox = board.renderObject as RenderBox;
      final matrix = context.findRenderObject()!.getTransformTo(renderBox);
      final offset = matrix.transformOffset(cursorPosition!);
      if (offset.dx < 0 ||
          offset.dy < 0 ||
          offset.dx > renderBox.size.width ||
          offset.dy > renderBox.size.height) {
        continue; // Ignore clicks outside the target area
      }
      print("hogehoge44");
      board.handlePointerDown(
        offset,
        interactionType == PuzzleInteractionType.keyMouse,
      );
      return;
    }
    if (interactionType == PuzzleInteractionType.touch &&
        status == PuzzleFieldStatus.activePuzzle) {
      // If no board handled the click, reset the interaction
      setState(() {
        interactionType = PuzzleInteractionType.touch;
        cursorStrategy = InactiveCursorStrategy();
        status = PuzzleFieldStatus.inactive;
        cursorPosition = null;
        _targetBoard?.freePuzzleStack();
        _targetBoard = null;
      });
    }
  }

  void _onLongPress(Offset position) {
    print('Long press at: $position in PuzzleField');
    if (status != PuzzleFieldStatus.inactive) return;
    for (var board in _registeredBoards) {
      final renderBox = board.renderObject as RenderBox;
      final matrix = context.findRenderObject()!.getTransformTo(renderBox);
      final offset = matrix.transformOffset(position);
      if (offset.dx < 0 ||
          offset.dy < 0 ||
          offset.dx > renderBox.size.width ||
          offset.dy > renderBox.size.height) {
        continue; // Ignore clicks outside the target area
      }
      setState(() {
        interactionType = PuzzleInteractionType.touch;
      });
      board.handlePointerDown(offset, false);
    }
  }

  void _onPointerUp(Offset localPosition) {
    if (status != PuzzleFieldStatus.activePuzzle) return;
    _targetBoard?.handlePointerUp(
      interactionType == PuzzleInteractionType.keyMouse,
    );
  }

  @override
  Widget build(BuildContext context) {
    double cursorDiameter = 48.0;
    bool isActive = status != PuzzleFieldStatus.inactive;
    return PuzzleFieldInteractor(
      this,
      child: GestureDetector(
        onLongPressStart: (details) {
          _onLongPress(details.localPosition);
        },
        child: KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: LockableListener(
            controller: _lockableListenerController!,
            onPointerHover: (event) {
              _onPointerMoved(event.localPosition, event.delta);
            },
            onPointerDown: (event) {
              print('Pointer down at: $cursorPosition in PuzzleField');
              _onPointerDown(event.localPosition);
            },
            onPointerUp: (event) {
              _onPointerUp(event.localPosition);
            },
            onPointerCancel: (event) {},
            onPointerMove: (event) {
              _onPointerMoved(
                event.localPosition,
                event.delta,
                isClicking: true,
              );
            },
            child: ColoredBox(
              color: Colors.teal.shade100,
              child: Stack(
                children: [
                  if (widget.child != null) widget.child!,
                  if (isActive)
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final shortest = constraints.biggest.shortestSide;
                          return IgnorePointer(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              decoration: BoxDecoration(
                                // 背景色は指定しない（またはColors.transparent）
                                // これにより下のウィジェットが透けて見える
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  width: canSolve
                                      ? shortest * 0.08
                                      : shortest * 0.05,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  if (interactionType == PuzzleInteractionType.keyMouse &&
                      isActive &&
                      cursorPosition != null)
                    Positioned(
                      left: cursorPosition!.dx - cursorDiameter / 2,
                      top: cursorPosition!.dy - cursorDiameter / 2,
                      child: Container(
                        width: cursorDiameter,
                        height: cursorDiameter,
                        decoration: BoxDecoration(
                          color: Colors.black38,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: cursorDiameter * 0.8,
                            height: cursorDiameter * 0.8,
                            decoration: BoxDecoration(
                              color: Colors.white38,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (kDebugMode)
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          'Interaction: ${interactionType.toString().split('.').last}\n'
                          'Cursor Position: ${cursorPosition?.toString() ?? "N/A"}'
                          '\nCursor Strategy: ${cursorStrategy.runtimeType.toString()}'
                          '\nRegistered Boards: ${_registeredBoards.length}',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
