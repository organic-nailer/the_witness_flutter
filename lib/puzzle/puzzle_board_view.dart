import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_state_notifier.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_status.dart';
import 'package:the_witness_flutter/puzzle/puzzle_field.dart';
import 'package:the_witness_flutter/puzzle/puzzle_painter.dart';
import 'package:the_witness_flutter/puzzle/trajectory_painter.dart';

abstract class PuzzleBoardInterface {
  /// パズルボード上でポインター(マウス)が押されたときの処理
  bool handlePointerDown(Offset localPosition, bool isMouse);

  /// ポインターが移動したときの処理
  Offset? handlePointerMoved(Offset localDelta, bool isMouse);

  void handlePointerUp(bool isMouse);

  /// パズルのスタックを解放する
  void freePuzzleStack();

  RenderObject? get renderObject;
}

class PuzzleBoardView extends StatefulWidget {
  final Puzzle puzzle;
  final Color backgroundColor;

  const PuzzleBoardView({
    super.key,
    required this.puzzle,
    this.backgroundColor = Colors.yellow,
  });

  @override
  State<PuzzleBoardView> createState() => _PuzzleBoardViewState();
}

class _PuzzleBoardViewState extends State<PuzzleBoardView>
    implements PuzzleBoardInterface {
  late final PuzzleStateNotifier _puzzleStateNotifier;
  FocusNode? _focusNode;
  double puzzleSize = 0.0;
  double relativeLineWidth = 4.0 / 80;
  double relativeStartDiameter = 9.0 / 80;
  PuzzleFieldInterface? _cachedPuzzleFieldState;

  PuzzleFieldInterface? get _puzzleFieldState {
    return _cachedPuzzleFieldState ??
        PuzzleFieldInteractor.maybeOf(context, listen: true);
  }

  @override
  void initState() {
    super.initState();
    _puzzleStateNotifier = PuzzleStateNotifier(
      widget.puzzle,
      (nodePosition) {
        _puzzleFieldState?.updatePuzzleState(
          this,
          StartPuzzle(nodePosition * puzzleSize),
        );
      },
      () {
        _puzzleFieldState?.updatePuzzleState(
          this,
          EndPuzzle(_puzzleStateNotifier.value.isSolved),
        );
      },
      (canSolve) {
        _puzzleFieldState?.setCanSolve(canSolve);
      },
      relativeLineWidth,
      relativeStartDiameter,
    );
    _focusNode = FocusNode();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cachedPuzzleFieldState = PuzzleFieldInteractor.maybeOf(
      context,
      listen: true,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _puzzleFieldState?.registerBoard(this);
    });
  }

  @override
  void dispose() {
    _focusNode?.dispose();
    _puzzleStateNotifier.dispose();
    _puzzleFieldState?.unregisterBoard(this);
    super.dispose();
  }

  bool hitTest(Offset relativePositionCandidate) {
    final currentTrajectory =
        _puzzleStateNotifier.value.trajectoryStack.lastOrNull;
    if (currentTrajectory == null) return false;
    if (currentTrajectory is PuzzleNode) return false;
    final currentEdge = currentTrajectory as PuzzleEdge;

    final outNode = _puzzleStateNotifier.value.trajectoryStack.isFromStart
        ? currentEdge.endNode
        : currentEdge.startNode;

    final outNodeAlreadyVisited = _puzzleStateNotifier.value.trajectoryStack
        .contains(outNode);

    if (!outNodeAlreadyVisited) return false;

    final outNodeRadius = widget.puzzle.startNodes.contains(outNode.id)
        ? puzzleSize * 9 / 80 / 2
        : puzzleSize * 4 / 80 / 2;

    final tipRadius = puzzleSize * 4 / 80 / 2;
    final distance =
        (relativePositionCandidate - outNode.position) * puzzleSize;
    return distance.distance < outNodeRadius + tipRadius;
  }

  @override
  RenderObject? get renderObject {
    return context.findRenderObject();
  }

  @override
  Offset? handlePointerMoved(Offset localDelta, bool isMouse) {
    print('Pointer moved by: $localDelta in PuzzleBoardView');

    if (isMouse) {
      final result = _puzzleStateNotifier.onMoveCursor(
        Offset.zero, // relativePosition is not used here
        localDelta / puzzleSize,
      );
      if (result != null) {
        print("Cursor position updated to: $result (${result * puzzleSize})");
        return result * puzzleSize; // Convert back to absolute position
      }
      return null; // No cursor position update
    } else {
      return null; // No cursor movement for non-mouse input
    }
  }

  @override
  bool handlePointerDown(Offset localPosition, bool isMouse) {
    print('Pointer down at: $localPosition in PuzzleBoardView');

    if (isMouse) {
      // start node check
      for (var startNodeId in widget.puzzle.startNodes) {
        final startNode = widget.puzzle.nodes[startNodeId]!;
        final distance = localPosition - startNode.position * puzzleSize;
        if (distance.distance < puzzleSize * relativeStartDiameter / 2) {
          _puzzleStateNotifier.onClick(startNodeId);
          return true;
        }
      }

      // end node check
      if (_puzzleStateNotifier.value.status == PuzzleStatus.inPuzzle) {
        final currentElement =
            _puzzleStateNotifier.value.trajectoryStack.lastOrNull;
        if (currentElement is PuzzleNode) {
          _puzzleStateNotifier.onClick(currentElement.id);
          return true;
        }
      }
      _puzzleStateNotifier.onClick(null);
      return false;
    } else {
      if (_puzzleStateNotifier.value.status == PuzzleStatus.inPuzzle) {
        _puzzleStateNotifier.onTapDown(localPosition / puzzleSize);
        return true; // Tap was handled
      }
      // start node check
      for (var startNodeId in widget.puzzle.startNodes) {
        final startNode = widget.puzzle.nodes[startNodeId]!;
        final distance = localPosition - startNode.position * puzzleSize;
        if (distance.distance < puzzleSize * relativeStartDiameter / 2) {
          _puzzleStateNotifier.onClick(startNodeId);
          return true;
        }
      }
      _puzzleStateNotifier.onClick(null);
      return false;
    }
  }

  @override
  void freePuzzleStack() {
    _puzzleStateNotifier.freePuzzle();
  }

  @override
  void handlePointerUp(bool isMouse) {
    if (!isMouse) {
      _puzzleStateNotifier.onTapUp();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          puzzleSize = constraints.biggest.width;
          return ValueListenableBuilder<PuzzleState>(
            valueListenable: _puzzleStateNotifier,
            builder: (context, puzzleState, child) {
              return Container(
                color: widget.backgroundColor,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: PuzzleCustomPainter(
                          puzzle: puzzleState.puzzle,
                          relativeLineWidth: relativeLineWidth,
                          relativeStartDiameter: relativeStartDiameter,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: TrajectoryPainter(
                          trajectoryStack: puzzleState.trajectoryStack,
                          startNodes: puzzleState.puzzle.startNodes,
                          endNodes: puzzleState.puzzle.endNodes,
                        ),
                      ),
                    ),
                    if (kDebugMode)
                      Align(
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          "Puzzle Status: ${puzzleState.status}\n"
                                  "Trajectory Stack Length: ${puzzleState.trajectoryStack.length}\n"
                                  "Trajectory Stack: ${puzzleState.trajectoryStack}\n"
                                  "Current Trajectory State: ${puzzleState.trajectoryStack.isFromStart ? 'From Start' : 'From End'}, "
                                  "Progress: ${puzzleState.trajectoryStack.progress.toStringAsFixed(2)}\n"
                              .trim(),
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                            backgroundColor: Colors.white70,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
