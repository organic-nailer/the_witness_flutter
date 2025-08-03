import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_state_notifier.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_status.dart';
import 'package:the_witness_flutter/puzzle/puzzle_field.dart';
import 'package:the_witness_flutter/puzzle/puzzle_painter.dart';
import 'package:the_witness_flutter/puzzle/trajectory_painter.dart';
import 'package:the_witness_flutter/util.dart';

abstract class PuzzleBoardInterface {
  void handlePointerDown(Offset localPosition);
  Offset? handlePointerMoved(Offset localDelta);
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

  PuzzleFieldInterface? get _puzzleFieldState {
    return PuzzleFieldInteractor.maybeOf(context, listen: true);
  }

  @override
  void initState() {
    super.initState();
    _puzzleStateNotifier = PuzzleStateNotifier(
      widget.puzzle,
      hitTest,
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
    );
    _focusNode = FocusNode();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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

  @override
  RenderObject? get renderObject {
    return context.findRenderObject();
  }

  @override
  Offset? handlePointerMoved(Offset localDelta) {
    print('Pointer moved by: $localDelta in PuzzleBoardView');
    final result = _puzzleStateNotifier.onMoveCursor(
      Offset.zero, // relativePosition is not used here
      localDelta / puzzleSize,
    );
    if (result != null) {
      print("Cursor position updated to: $result (${result * puzzleSize})");
      return result * puzzleSize; // Convert back to absolute position
    }
    return null; // No cursor position update
  }

  @override
  void handlePointerDown(Offset localPosition) {
    print('Pointer down at: $localPosition in PuzzleBoardView');

    // start node check
    for (var startNodeId in widget.puzzle.startNodes) {
      final startNode = widget.puzzle.nodes[startNodeId]!;
      final distance = localPosition - startNode.position * puzzleSize;
      if (distance.distance < puzzleSize * 9 / 80 / 2) {
        _puzzleStateNotifier.onClick(startNodeId);
        return;
      }
    }

    // end node check
    if (_puzzleStateNotifier.value.status == PuzzleStatus.inPuzzle) {
      final currentElement =
          _puzzleStateNotifier.value.trajectoryStack.lastOrNull;
      if (currentElement is PuzzleNode) {
        _puzzleStateNotifier.onClick(currentElement.id);
        return;
      }
    }
    _puzzleStateNotifier.onClick(null);
  }

  @override
  void freePuzzleStack() {
    _puzzleStateNotifier.freePuzzle();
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
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        "Puzzle Status: ${puzzleState.status}\n"
                                "Trajectory Stack Length: ${puzzleState.trajectoryStack.length}\n"
                                "Current Trajectory State: ${puzzleState.trajectoryStack.fromStart ? 'From Start' : 'From End'}, "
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
