import 'package:flutter/cupertino.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_checker.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_status.dart';
import 'package:the_witness_flutter/puzzle/logic/trajectory_stack.dart';
import 'package:the_witness_flutter/util.dart';

class PuzzleState {
  final Puzzle puzzle;
  final PuzzleStatus status;
  final TrajectoryStack trajectoryStack;
  final bool isSolved;
  final Offset cursorPosition;

  const PuzzleState({
    required this.puzzle,
    required this.status,
    required this.trajectoryStack,
    required this.isSolved,
    required this.cursorPosition,
  });

  PuzzleState copyWith({
    Puzzle? puzzle,
    PuzzleStatus? status,
    TrajectoryStack? trajectoryStack,
    bool? isSolved,
    Offset? cursorPosition,
  }) {
    return PuzzleState(
      puzzle: puzzle ?? this.puzzle,
      status: status ?? this.status,
      trajectoryStack: trajectoryStack ?? this.trajectoryStack,
      isSolved: isSolved ?? this.isSolved,
      cursorPosition: cursorPosition ?? this.cursorPosition,
    );
  }
}

class PuzzleStateNotifier extends ValueNotifier<PuzzleState> {
  final bool Function(Offset relativePositionCandidate) hitTest;
  final void Function(Offset nodePosition) onPuzzleStarted;
  final void Function() onPuzzleReleased;
  PuzzleStateNotifier(
    Puzzle puzzle,
    this.hitTest,
    this.onPuzzleStarted,
    this.onPuzzleReleased,
  ) : super(
        PuzzleState(
          puzzle: puzzle,
          status: PuzzleStatus.free,
          trajectoryStack: TrajectoryStack.empty,
          isSolved: false,
          cursorPosition: Offset.zero,
        ),
      );

  Puzzle get puzzle => value.puzzle;

  Offset? onMoveCursor(Offset relativePosition, Offset relativeDelta) {
    Offset resolvedCursor = value.cursorPosition;
    if (value.status == PuzzleStatus.inPuzzle) {
      final movement = relativeDelta;
      final lastElement = value.trajectoryStack.lastOrNull;
      if (lastElement is PuzzleEdge) {
        // Update the progress of the last edge in the trajectory
        final nVector = lastElement.getNVector(value.trajectoryStack.fromStart);
        final movementAlongNVector = movement.dot(nVector);

        final newProgress =
            (value.trajectoryStack.progress +
                    movementAlongNVector / lastElement.length)
                .clamp(0.0, 1.0);
        final newCursorPosition = Offset.lerp(
          value.trajectoryStack.fromStart
              ? lastElement.startNode.position
              : lastElement.endNode.position,
          value.trajectoryStack.fromStart
              ? lastElement.endNode.position
              : lastElement.startNode.position,
          newProgress,
        )!;

        if (hitTest(newCursorPosition)) return resolvedCursor;

        value = value.copyWith(
          trajectoryStack: value.trajectoryStack.updateProgress(newProgress),
          cursorPosition: newCursorPosition,
        );
        resolvedCursor = newCursorPosition;
        if (value.trajectoryStack.progress >= 1.0) {
          // If the progress reaches the end, pop the edge from the stack
          final newNode = value.trajectoryStack.fromStart
              ? lastElement.endNode
              : lastElement.startNode;
          value = value.copyWith(
            trajectoryStack: value.trajectoryStack.push(newNode),
            cursorPosition: newNode.position,
          );
          resolvedCursor = newNode.position;
        } else if (value.trajectoryStack.progress <= 0.0) {
          // If the progress goes below 0, pop the edge from the stack
          value = value.copyWith(trajectoryStack: value.trajectoryStack.pop());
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
              final edge = value.puzzle.edges[edgeId];
              if (edge != null) {
                value = value.copyWith(
                  trajectoryStack: value.trajectoryStack.moveOnNewEdge(edge),
                );
              }
              break;
            }
          }
        }
      }
    }
    return resolvedCursor;
  }

  void onClick(int? nodeId) {
    if (value.status == PuzzleStatus.free ||
        value.status == PuzzleStatus.cleared) {
      if (nodeId != null) {
        final startNode = value.puzzle.nodes[nodeId];
        value = value.copyWith(
          status: PuzzleStatus.inPuzzle,
          trajectoryStack: TrajectoryStack.fromStart(startNode!),
          cursorPosition: startNode.position,
        );
        onPuzzleStarted(startNode.position);
      }
      return;
    }
    if (value.status == PuzzleStatus.inPuzzle) {
      if (value.trajectoryStack.lastOrNull is PuzzleNode) {
        final lastNode = value.trajectoryStack.last as PuzzleNode;
        if (value.puzzle.endNodes.contains(lastNode.id)) {
          final isSolved = PuzzleChecker().isPuzzleSolved(
            value.puzzle,
            value.trajectoryStack,
          );
          value = value.copyWith(
            status: PuzzleStatus.cleared,
            isSolved: isSolved,
          );
          onPuzzleReleased();
          return;
        }
      }
      freePuzzle();
      onPuzzleReleased();
    }
  }

  void freePuzzle() {
    if (value.status == PuzzleStatus.inPuzzle) {
      value = value.copyWith(
        status: PuzzleStatus.free,
        trajectoryStack: TrajectoryStack.empty,
      );
    }
  }
}
