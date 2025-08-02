import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:the_witness_flutter/component/lockable_listener.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_state_notifier.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_status.dart';
import 'package:the_witness_flutter/puzzle/puzzle_painter.dart';
import 'package:the_witness_flutter/puzzle/trajectory_painter.dart';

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

class _PuzzleBoardViewState extends State<PuzzleBoardView> {
  late final PuzzleStateNotifier _puzzleStateNotifier;
  FocusNode? _focusNode;
  LockableListenerController? _lockableListenerController;
  double puzzleSize = 0.0;

  @override
  void initState() {
    super.initState();
    _puzzleStateNotifier = PuzzleStateNotifier(widget.puzzle, hitTest);
    _focusNode = FocusNode();
    _lockableListenerController = LockableListenerController();
  }

  @override
  void dispose() {
    _focusNode?.dispose();
    _puzzleStateNotifier.dispose();
    _lockableListenerController?.dispose();
    super.dispose();
  }

  bool hitTest(Offset relativePositionCandidate) {
    final currentTrajectory =
        _puzzleStateNotifier.value.trajectoryStack.lastOrNull;
    if (currentTrajectory == null) return false;
    if (currentTrajectory is PuzzleNode) return false;
    final currentEdge = currentTrajectory as PuzzleEdge;

    final outNode = _puzzleStateNotifier.value.trajectoryStack.fromStart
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

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.space) {
      // TODO: ここにあるのは違和感
      if (_puzzleStateNotifier.value.status == PuzzleStatus.none) {
        _lockableListenerController?.startLock();
      } else {
        _lockableListenerController?.stopLock();
      }
      _puzzleStateNotifier.togglePuzzleFocus();
    }
  }

  void _onPointerMoved(Offset position, Offset delta) {
    _puzzleStateNotifier.onMoveCursor(
      position / puzzleSize,
      delta / puzzleSize,
    );
  }

  void _onPointerDown(Offset position) {
    print('Pointer down at: $position');
    for (var startNodeId in widget.puzzle.startNodes) {
      final startNode = widget.puzzle.nodes[startNodeId]!;
      final distance =
          (_puzzleStateNotifier.value.relativeCursorPosition -
              startNode.position) *
          puzzleSize;
      if (distance.distance < puzzleSize * 9 / 80 / 2) {
        _puzzleStateNotifier.onClick(startNodeId);
        return;
      }
    }
    _puzzleStateNotifier.onClick(null);
  }

  @override
  Widget build(BuildContext context) {
    final cursorDiameter = puzzleSize / 25;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: AspectRatio(
          aspectRatio: 1.0,
          child: LayoutBuilder(
            builder: (context, constraints) {
              puzzleSize = constraints.biggest.width;
              return ValueListenableBuilder<PuzzleState>(
                valueListenable: _puzzleStateNotifier,
                builder: (context, puzzleState, child) {
                  return GestureDetector(
                    // onTap: () {
                    //   print('Tapped on puzzle board');
                    // },
                    // onTapDown: (details) {
                    //   print('Tap down at: ${details.localPosition}');
                    // },
                    onLongPressStart: (details) {
                      print('Long press started at: ${details.localPosition}');
                      _puzzleStateNotifier.togglePuzzleFocus();
                      _onPointerDown(details.localPosition);
                    },
                    child: KeyboardListener(
                      focusNode: _focusNode!,
                      autofocus: true,
                      onKeyEvent: _handleKeyEvent,
                      child: LockableListener(
                        controller: _lockableListenerController!,
                        onPointerHover: (event) {
                          _onPointerMoved(event.localPosition, event.delta);
                        },
                        onPointerDown: (event) {
                          _onPointerDown(event.localPosition);
                        },
                        onPointerUp: (event) {},
                        onPointerCancel: (event) {},
                        onPointerMove: (event) {
                          _onPointerMoved(event.localPosition, event.delta);
                        },
                        child: Container(
                          color: widget.backgroundColor,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: PuzzleCustomPainter(
                                    puzzle: puzzleState.puzzle,
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: TrajectoryPainter(
                                    trajectoryStack:
                                        puzzleState.trajectoryStack,
                                    startNodes: puzzleState.puzzle.startNodes,
                                    endNodes: puzzleState.puzzle.endNodes,
                                  ),
                                ),
                              ),
                              if (puzzleState.status != PuzzleStatus.none)
                                Positioned(
                                  left:
                                      puzzleState.relativeCursorPosition.dx *
                                          puzzleSize -
                                      cursorDiameter / 2,
                                  top:
                                      puzzleState.relativeCursorPosition.dy *
                                          puzzleSize -
                                      cursorDiameter / 2,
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
                              if (puzzleState.status != PuzzleStatus.none)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: Container(
                                      width: 200,
                                      height: 200,
                                      decoration: BoxDecoration(
                                        // 背景色は指定しない（またはColors.transparent）
                                        // これにより下のウィジェットが透けて見える
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.5,
                                          ),
                                          width: 48.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              Align(
                                alignment: Alignment.bottomLeft,
                                child: Text(
                                  "Puzzle Status: ${puzzleState.status}\n"
                                          "Trajectory Stack Length: ${puzzleState.trajectoryStack.length}\n"
                                          "Current Trajectory State: ${puzzleState.trajectoryStack.fromStart ? 'From Start' : 'From End'}, "
                                          "Progress: ${puzzleState.trajectoryStack.progress.toStringAsFixed(2)}\n"
                                          "Cursor Position: ${puzzleState.relativeCursorPosition}\n"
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
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
