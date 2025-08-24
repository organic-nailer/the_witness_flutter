import 'package:flutter/cupertino.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_checker.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_status.dart';
import 'package:the_witness_flutter/puzzle/logic/tap_solver.dart';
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
  final void Function(Offset nodePosition) onPuzzleStarted;
  final void Function() onPuzzleReleased;
  final void Function(bool canSolve)? onCanSolveChanged;
  final double relativeLineWidth;
  final double relativeStartDiameter;
  PuzzleStateNotifier(
    Puzzle puzzle,
    this.onPuzzleStarted,
    this.onPuzzleReleased,
    this.onCanSolveChanged,
    this.relativeLineWidth,
    this.relativeStartDiameter,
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
        final nVector = lastElement.getNVector(
          value.trajectoryStack.isFromStart,
        );
        final movementAlongNVector = movement.dot(nVector);

        double newProgress =
            (value.trajectoryStack.progress +
                    movementAlongNVector / lastElement.length)
                .clamp(0.0, 1.0);
        newProgress = _simulateUpdateProgress(newProgress);
        final newCursorPosition = Offset.lerp(
          value.trajectoryStack.isFromStart
              ? lastElement.startNode.position
              : lastElement.endNode.position,
          value.trajectoryStack.isFromStart
              ? lastElement.endNode.position
              : lastElement.startNode.position,
          newProgress,
        )!;

        value = value.copyWith(
          trajectoryStack: value.trajectoryStack.updateProgress(newProgress),
          cursorPosition: newCursorPosition,
        );
        resolvedCursor = newCursorPosition;
        if (value.trajectoryStack.progress >= 1.0) {
          // If the progress reaches the end, pop the edge from the stack
          final newNode = value.trajectoryStack.isFromStart
              ? lastElement.endNode
              : lastElement.startNode;
          if (value.puzzle.endNodes.contains(newNode.id)) {
            onCanSolveChanged?.call(true);
          } else {
            onCanSolveChanged?.call(false);
          }
          value = value.copyWith(
            trajectoryStack: value.trajectoryStack.pushNode(newNode),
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
                  trajectoryStack: value.trajectoryStack.moveOnEdge(edge),
                );
              }
              break;
            }
          }
        }
        onCanSolveChanged?.call(false);
      }
    }
    return resolvedCursor;
  }

  double _simulateUpdateProgress(double candidateProgress) {
    final lastElement = value.trajectoryStack.lastOrNull;
    assert(
      lastElement is PuzzleEdge,
      'Last element must be a PuzzleEdge to update progress',
    );
    final outNode = (lastElement as PuzzleEdge).getOutNode(
      value.trajectoryStack.isFromStart,
    );
    final edgeLength = lastElement.length;
    double maxProgress;
    if (value.trajectoryStack.contains(outNode)) {
      if (value.puzzle.startNodes.contains(outNode.id)) {
        maxProgress =
            1.0 -
            (relativeStartDiameter / 2 + relativeLineWidth / 2) / edgeLength;
      } else {
        maxProgress = 1.0 - relativeLineWidth / edgeLength;
      }
    } else {
      maxProgress = 1.0;
    }
    return candidateProgress.clamp(0.0, maxProgress);
  }

  void onClick(int? nodeId) {
    if (value.status == PuzzleStatus.free ||
        value.status == PuzzleStatus.cleared) {
      if (nodeId != null) {
        final startNode = value.puzzle.nodes[nodeId];
        value = value.copyWith(
          status: PuzzleStatus.inPuzzle,
          trajectoryStack: TrajectoryStack.startsAt(startNode!),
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

  void onTapDown(Offset relativePosition) {
    // 対象となるEdgeを列挙
    Set<PuzzleEdge> targetEdges = {};
    // 既に通ったEdgeを対象とする
    targetEdges.addAll(value.trajectoryStack.stack.whereType<PuzzleEdge>());

    // 現在地点から自身を含めずに1つ先のEdgeまで対象とする
    final currentElement = value.trajectoryStack.lastOrNull;
    if (currentElement == null) return;
    // final aroundEdges = getAroundEdges(currentElement, 1, {currentElement});
    // targetEdges.addAll(aroundEdges);
    if (currentElement is PuzzleNode) {
      targetEdges.addAll(value.puzzle.connectedEdges[currentElement.id] ?? []);
    } else if (currentElement is PuzzleEdge) {
      targetEdges.addAll(
        value.puzzle.connectedEdges[currentElement.startNode.id] ?? [],
      );
      targetEdges.addAll(
        value.puzzle.connectedEdges[currentElement.endNode.id] ?? [],
      );
    }

    // 最も近いEdgeを探す
    final distanceList = targetEdges.map((edge) {
      final distance = calculateDistanceSquared(
        relativePosition,
        edge.startNode.position,
        edge.endNode.position,
      );
      return (edge, distance);
    }).toList();
    distanceList.sort((a, b) => a.$2.$1.compareTo(b.$2.$1));
    if (distanceList.isEmpty) return;
    final closestEdge = distanceList.first.$1;
    final closestPosition = distanceList.first.$2.$2;

    if (currentElement != closestEdge &&
        value.trajectoryStack.stack.contains(closestEdge)) {
      // 通り道の場合、そこまで戻る
      final index = value.trajectoryStack.stack.indexOf(closestEdge);
      final newStack = value.trajectoryStack.stack.sublist(0, index + 1);
      final fromStart =
          (newStack[index - 1] as PuzzleNode).id == closestEdge.startNode.id;
      value = value.copyWith(
        trajectoryStack: TrajectoryStack(
          stack: value.trajectoryStack.stack.sublist(0, index + 1),
          isFromStart: fromStart,
          progress: fromStart ? closestPosition : 1 - closestPosition,
        ),
      );
      onCanSolveChanged?.call(false);
      return;
    }

    bool updateEdge(double newProgress) {
      final simulatedProgress = _simulateUpdateProgress(newProgress);
      final currentEdge = value.trajectoryStack.last as PuzzleEdge;
      print("simulateUpdateProgress: $simulatedProgress");
      if (simulatedProgress == 1.0) {
        final forwardNode = currentEdge.getOutNode(
          value.trajectoryStack.isFromStart,
        );
        value = value.copyWith(
          trajectoryStack: value.trajectoryStack.pushNode(forwardNode),
        );
        onCanSolveChanged?.call(value.puzzle.endNodes.contains(forwardNode.id));
        print("stack: ${value.trajectoryStack}");
        return true;
      } else if (simulatedProgress == 0.0) {
        value = value.copyWith(trajectoryStack: value.trajectoryStack.pop());
        onCanSolveChanged?.call(false);
        print("stack: ${value.trajectoryStack}");
        return true;
      }
      value = value.copyWith(
        trajectoryStack: value.trajectoryStack.updateProgress(
          simulatedProgress,
        ),
      );
      print("stack: ${value.trajectoryStack}");
      return false;
    }

    if (currentElement is PuzzleEdge) {
      if (currentElement == closestEdge) {
        // 同じEdge内の場合
        print(
          "Edge内更新: ${value.trajectoryStack.isFromStart ? closestPosition : 1 - closestPosition}",
        );
        updateEdge(
          value.trajectoryStack.isFromStart
              ? closestPosition
              : 1 - closestPosition,
        );
        return;
      }
      // 前方のEdgeの場合
      final forwardNode = currentElement.getOutNode(
        value.trajectoryStack.isFromStart,
      );
      if (closestEdge.startNode == forwardNode ||
          closestEdge.endNode == forwardNode) {
        print("前方のEdge更新: $closestPosition");
        if (value.trajectoryStack.contains(forwardNode)) {
          // ただし、ForwardNodeが既に通ったノードの場合、そのEdgeには到達できないため
          // ノードの手前で止まったことにする
          value = value.copyWith(
            trajectoryStack: value.trajectoryStack.updateProgress(
              _simulateUpdateProgress(1.0),
            ),
          );
        } else {
          // まずはforwardNodeまで進む
          final canGoForward = updateEdge(1.0);
          if (!canGoForward) return;

          // 新しいEdgeに進む
          value = value.copyWith(
            trajectoryStack: value.trajectoryStack.moveOnEdge(closestEdge),
          );
          updateEdge(
            closestEdge.startNode == forwardNode
                ? closestPosition
                : closestPosition,
          );
        }
        print("stack: ${value.trajectoryStack}");
        return;
      }

      // 後方のEdgeの場合
      print(
        "後方のEdge更新: ${value.trajectoryStack.isFromStart ? closestPosition : 1 - closestPosition}",
      );
      final canGoFoward = updateEdge(0.0);
      if (!canGoFoward) return;

      value = value.copyWith(
        trajectoryStack: value.trajectoryStack.moveOnEdge(closestEdge),
      );

      updateEdge(
        value.trajectoryStack.isFromStart
            ? closestPosition
            : 1 - closestPosition,
      );
      print("stack: ${value.trajectoryStack}");
      return;
    } else {
      // currentElement is PuzzleNode
      print(
        "Nodeから新しいEdgeへの更新: ${value.trajectoryStack.isFromStart ? closestPosition : 1 - closestPosition}",
      );
      value = value.copyWith(
        trajectoryStack: value.trajectoryStack.moveOnEdge(closestEdge),
      );
      updateEdge(
        value.trajectoryStack.isFromStart
            ? closestPosition
            : 1 - closestPosition,
      );
      print("stack: ${value.trajectoryStack}");
      return;
    }
  }

  void onTapUp() {
    if (value.status == PuzzleStatus.inPuzzle) {
      final lastElement = value.trajectoryStack.lastOrNull;
      if (lastElement is PuzzleNode &&
          value.puzzle.endNodes.contains(lastElement.id)) {
        // If the last element is a node and it's an end node, check if the puzzle is solved
        final isSolved = PuzzleChecker().isPuzzleSolved(
          value.puzzle,
          value.trajectoryStack,
        );
        value = value.copyWith(
          status: PuzzleStatus.cleared,
          isSolved: isSolved,
        );
        onPuzzleReleased();
      }
    }
  }

  Set<PuzzleEdge> getAroundEdges(
    PuzzleElement target,
    int maxHops,
    Set<PuzzleElement> excludes,
  ) {
    if (maxHops <= 0) return {};
    if (target is PuzzleNode) {
      final connectedEdges = value.puzzle.connectedEdges[target.id]?.where(
        (edge) => !excludes.contains(edge),
      );
      return {
        ...connectedEdges ?? {},
        ...connectedEdges?.expand(
              (edge) =>
                  getAroundEdges(edge, maxHops - 1, {...excludes, target}),
            ) ??
            {},
      };
    }
    if (target is PuzzleEdge) {
      Set<PuzzleNode> connectedNodes = {};
      if (!excludes.contains(target.startNode)) {
        connectedNodes.add(target.startNode);
      }
      if (!excludes.contains(target.endNode)) {
        connectedNodes.add(target.endNode);
      }
      return {
        ...connectedNodes.expand(
          (node) => getAroundEdges(node, maxHops - 1, {...excludes, target}),
        ),
      };
    }
    return {};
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
