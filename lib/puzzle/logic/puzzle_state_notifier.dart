import 'package:flutter/cupertino.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_status.dart';
import 'package:the_witness_flutter/util.dart';

class PuzzleState {
  final Puzzle puzzle;
  final PuzzleStatus status;
  final List<PuzzleElement> trajectoryStack;
  final ({bool fromStart, double progress}) currentTrajectoryState;
  final bool isSolved;
  final Offset relativeCursorPosition;

  const PuzzleState({
    required this.puzzle,
    required this.status,
    required this.trajectoryStack,
    required this.currentTrajectoryState,
    required this.isSolved,
    required this.relativeCursorPosition,
  });

  PuzzleState copyWith({
    Puzzle? puzzle,
    PuzzleStatus? status,
    List<PuzzleElement>? trajectoryStack,
    ({bool fromStart, double progress})? currentTrajectoryState,
    bool? isSolved,
    Offset? relativeCursorPosition,
  }) {
    return PuzzleState(
      puzzle: puzzle ?? this.puzzle,
      status: status ?? this.status,
      trajectoryStack: trajectoryStack ?? this.trajectoryStack,
      currentTrajectoryState:
          currentTrajectoryState ?? this.currentTrajectoryState,
      isSolved: isSolved ?? this.isSolved,
      relativeCursorPosition:
          relativeCursorPosition ?? this.relativeCursorPosition,
    );
  }
}

class PuzzleStateNotifier extends ValueNotifier<PuzzleState> {
  final bool Function(Offset relativePositionCandidate) hitTest;
  PuzzleStateNotifier(Puzzle puzzle, this.hitTest)
    : super(
        PuzzleState(
          puzzle: puzzle,
          status: PuzzleStatus.none,
          trajectoryStack: [],
          currentTrajectoryState: (fromStart: true, progress: 0.0),
          isSolved: false,
          relativeCursorPosition: Offset.zero,
        ),
      );

  void togglePuzzleFocus() {
    switch (value.status) {
      case PuzzleStatus.none:
        value = value.copyWith(status: PuzzleStatus.free);
      default:
        {
          value = value.copyWith(status: PuzzleStatus.none);
          if (!value.isSolved) {
            value = value.copyWith(
              trajectoryStack: [],
              currentTrajectoryState: (fromStart: true, progress: 0.0),
            );
          }
        }
    }
  }

  void onMoveCursor(Offset relativePosition, Offset relativeDelta) {
    if (value.status == PuzzleStatus.none) {
      value = value.copyWith(relativeCursorPosition: relativePosition);
      return;
    }
    if (value.status == PuzzleStatus.free ||
        value.status == PuzzleStatus.cleared) {
      value = value.copyWith(
        relativeCursorPosition: value.relativeCursorPosition + relativeDelta,
      );
    }
    if (value.status == PuzzleStatus.inPuzzle) {
      final movement = relativeDelta;
      final lastElement = value.trajectoryStack.lastOrNull;
      if (lastElement is PuzzleEdge) {
        // Update the progress of the last edge in the trajectory
        final nVector = lastElement.getNVector(
          value.currentTrajectoryState.fromStart,
        );
        final movementAlongNVector = movement.dot(nVector);

        final newProgress =
            (value.currentTrajectoryState.progress +
                    movementAlongNVector / lastElement.length)
                .clamp(0.0, 1.0);
        final newCursorPosition = Offset.lerp(
          value.currentTrajectoryState.fromStart
              ? lastElement.startNode.position
              : lastElement.endNode.position,
          value.currentTrajectoryState.fromStart
              ? lastElement.endNode.position
              : lastElement.startNode.position,
          newProgress,
        )!;

        if (hitTest(newCursorPosition)) return;

        value = value.copyWith(
          currentTrajectoryState: (
            fromStart: value.currentTrajectoryState.fromStart,
            progress: newProgress,
          ),
          relativeCursorPosition: newCursorPosition,
        );
        if (value.currentTrajectoryState.progress >= 1.0) {
          // If the progress reaches the end, pop the edge from the stack
          final newNode = value.currentTrajectoryState.fromStart
              ? lastElement.endNode
              : lastElement.startNode;
          value = value.copyWith(
            trajectoryStack: value.trajectoryStack..add(newNode),
            currentTrajectoryState: (fromStart: true, progress: 0.0),
            relativeCursorPosition: newNode.position,
          );
        } else if (value.currentTrajectoryState.progress <= 0.0) {
          // If the progress goes below 0, pop the edge from the stack
          value = value.copyWith(
            trajectoryStack: value.trajectoryStack..removeLast(),
            currentTrajectoryState: (fromStart: true, progress: 0.0),
          );
        }
      } else if (lastElement is PuzzleNode) {
        // If the last element is a node, we can start a new edge
        final escapeEdge = value.puzzle.escapeEdges[lastElement.id];
        if (escapeEdge != null && escapeEdge.isNotEmpty) {
          // Find the edge that matches the jcurrent direction
          final angle = movement.direction;
          for (var (edgeId: edgeId, start: startAngle, end: endAngle)
              in escapeEdge) {
            if (angle >= startAngle && angle < endAngle) {
              // Create a new edge and add it to the trajectory
              if (value.trajectoryStack.length >= 2 &&
                  (value.trajectoryStack[value.trajectoryStack.length - 2]
                              as PuzzleEdge?)
                          ?.edgeId ==
                      edgeId) {
                value = value.copyWith(
                  trajectoryStack: value.trajectoryStack..removeLast(),
                  currentTrajectoryState: (
                    fromStart:
                        lastElement.id ==
                        value.puzzle.edges[edgeId]!.endNode.id,
                    progress: 1.0,
                  ),
                );
              } else {
                value = value.copyWith(
                  trajectoryStack: value.trajectoryStack
                    ..add(value.puzzle.edges[edgeId]!),
                  currentTrajectoryState: (
                    fromStart:
                        lastElement.id ==
                        value.puzzle.edges[edgeId]!.startNode.id,
                    progress: 0.0,
                  ),
                );
              }
              break;
            }
          }
        }
      }
    }
  }

  void onClick(int? nodeId) {
    if (value.status == PuzzleStatus.none) return;
    if (value.status == PuzzleStatus.free ||
        value.status == PuzzleStatus.cleared) {
      if (nodeId != null) {
        final startNode = value.puzzle.nodes[nodeId];
        value = value.copyWith(
          status: PuzzleStatus.inPuzzle,
          trajectoryStack: [startNode!],
          currentTrajectoryState: (fromStart: true, progress: 0.0),
          relativeCursorPosition: startNode.position,
        );
      }
      return;
    }
    if (value.status == PuzzleStatus.inPuzzle) {
      if (value.trajectoryStack.lastOrNull is PuzzleNode) {
        final lastNode = value.trajectoryStack.last as PuzzleNode;
        if (value.puzzle.endNodes.contains(lastNode.id)) {
          value = value.copyWith(status: PuzzleStatus.cleared, isSolved: true);
          return;
        }
      }
      value = value.copyWith(
        status: PuzzleStatus.free,
        trajectoryStack: [],
        currentTrajectoryState: (fromStart: true, progress: 0.0),
      );
    }
  }
}
