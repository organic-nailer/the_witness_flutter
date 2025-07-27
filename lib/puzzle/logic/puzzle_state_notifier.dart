import 'package:flutter/cupertino.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_checker.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_status.dart';
import 'package:the_witness_flutter/util.dart';

class PuzzleState {
  final Puzzle puzzle;
  final PuzzleStatus status;
  final TrajectoryStack trajectoryStack;
  final bool isSolved;
  final Offset relativeCursorPosition;

  const PuzzleState({
    required this.puzzle,
    required this.status,
    required this.trajectoryStack,
    required this.isSolved,
    required this.relativeCursorPosition,
  });

  PuzzleState copyWith({
    Puzzle? puzzle,
    PuzzleStatus? status,
    TrajectoryStack? trajectoryStack,
    bool? isSolved,
    Offset? relativeCursorPosition,
  }) {
    return PuzzleState(
      puzzle: puzzle ?? this.puzzle,
      status: status ?? this.status,
      trajectoryStack: trajectoryStack ?? this.trajectoryStack,
      isSolved: isSolved ?? this.isSolved,
      relativeCursorPosition:
          relativeCursorPosition ?? this.relativeCursorPosition,
    );
  }
}

class TrajectoryStack {
  final List<PuzzleElement> stack;
  final bool fromStart;
  final double progress;

  const TrajectoryStack({
    required this.stack,
    required this.fromStart,
    required this.progress,
  });

  static const TrajectoryStack empty = TrajectoryStack(
    stack: [],
    fromStart: true,
    progress: 0.0,
  );

  TrajectoryStack.fromStart(PuzzleNode startNode)
    : stack = [startNode],
      fromStart = true,
      progress = 0.0;

  PuzzleElement get last => stack.last;
  PuzzleElement? get lastOrNull => stack.lastOrNull;

  TrajectoryStack updateProgress(double newProgress) {
    if (newProgress < 0.0 || newProgress > 1.0) {
      throw ArgumentError('Progress must be between 0.0 and 1.0');
    }
    return TrajectoryStack(
      stack: stack,
      fromStart: fromStart,
      progress: newProgress,
    );
  }

  TrajectoryStack push(PuzzleElement element) {
    return TrajectoryStack(
      stack: [...stack, element],
      fromStart: true,
      progress: 0.0,
    );
  }

  TrajectoryStack pop() {
    if (stack.isEmpty) return this;
    return TrajectoryStack(
      stack: stack.sublist(0, stack.length - 1),
      fromStart: true,
      progress: 0.0,
    );
  }

  TrajectoryStack moveOnNewEdge(PuzzleEdge edge) {
    assert(
      stack.isNotEmpty && stack.last is PuzzleNode,
      'Last element must be a PuzzleNode to start a new edge',
    );

    if (stack.length >= 2 &&
        (stack[stack.length - 2] as PuzzleEdge?)?.edgeId == edge.edgeId) {
      // 新しいEdgeと直前のEdgeが同じ場合は戻っているので、
      // 直前のEdgeを削除して進行方向を反転させる
      return TrajectoryStack(
        stack: stack.sublist(0, stack.length - 1),
        fromStart: edge.endNode.id == (stack.last as PuzzleNode).id,
        progress: 1.0,
      );
    } else {
      return TrajectoryStack(
        stack: [...stack, edge],
        fromStart: edge.startNode.id == (stack.last as PuzzleNode).id,
        progress: 0.0,
      );
    }
  }

  bool contains(PuzzleElement element) {
    return stack.contains(element);
  }

  bool get isEmpty => stack.isEmpty;
  bool get isNotEmpty => stack.isNotEmpty;
  int get length => stack.length;

  PuzzleElement operator [](int index) {
    return stack[index];
  }
}

class PuzzleStateNotifier extends ValueNotifier<PuzzleState> {
  final bool Function(Offset relativePositionCandidate) hitTest;
  PuzzleStateNotifier(Puzzle puzzle, this.hitTest)
    : super(
        PuzzleState(
          puzzle: puzzle,
          status: PuzzleStatus.none,
          trajectoryStack: TrajectoryStack.empty,
          isSolved: false,
          relativeCursorPosition: Offset.zero,
        ),
      );

  Puzzle get puzzle => value.puzzle;

  void togglePuzzleFocus() {
    switch (value.status) {
      case PuzzleStatus.none:
        value = value.copyWith(status: PuzzleStatus.free);
      default:
        {
          value = value.copyWith(status: PuzzleStatus.none);
          if (!value.isSolved) {
            value = value.copyWith(trajectoryStack: TrajectoryStack.empty);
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

        if (hitTest(newCursorPosition)) return;

        value = value.copyWith(
          trajectoryStack: value.trajectoryStack.updateProgress(newProgress),
          relativeCursorPosition: newCursorPosition,
        );
        if (value.trajectoryStack.progress >= 1.0) {
          // If the progress reaches the end, pop the edge from the stack
          final newNode = value.trajectoryStack.fromStart
              ? lastElement.endNode
              : lastElement.startNode;
          value = value.copyWith(
            trajectoryStack: value.trajectoryStack.push(newNode),
            relativeCursorPosition: newNode.position,
          );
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
  }

  void onClick(int? nodeId) {
    if (value.status == PuzzleStatus.none) return;
    if (value.status == PuzzleStatus.free ||
        value.status == PuzzleStatus.cleared) {
      if (nodeId != null) {
        final startNode = value.puzzle.nodes[nodeId];
        value = value.copyWith(
          status: PuzzleStatus.inPuzzle,
          trajectoryStack: TrajectoryStack.fromStart(startNode!),
          relativeCursorPosition: startNode.position,
        );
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
          return;
        }
      }
      value = value.copyWith(
        status: PuzzleStatus.free,
        trajectoryStack: TrajectoryStack.empty,
      );
    }
  }
}
