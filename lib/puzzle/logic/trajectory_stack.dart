import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';

class TrajectoryStack {
  final List<PuzzleElement> stack;
  final bool isFromStart;
  final double progress;

  const TrajectoryStack({
    required this.stack,
    required this.isFromStart,
    required this.progress,
  });

  static const TrajectoryStack empty = TrajectoryStack(
    stack: [],
    isFromStart: true,
    progress: 0.0,
  );

  TrajectoryStack.startsAt(PuzzleNode startNode)
    : stack = [startNode],
      isFromStart = true,
      progress = 0.0;

  PuzzleElement get last => stack.last;
  PuzzleElement? get lastOrNull => stack.lastOrNull;

  PuzzleEdge? get lastEdge {
    if (stack.lastOrNull is PuzzleEdge) {
      return stack.last as PuzzleEdge;
    }
    if (stack.length >= 2 && stack[stack.length - 2] is PuzzleEdge) {
      return stack[stack.length - 2] as PuzzleEdge;
    }
    return null;
  }

  TrajectoryStack updateProgress(double newProgress) {
    assert(
      stack.isNotEmpty && stack.last is PuzzleEdge,
      'Last element must be a PuzzleEdge to update progress',
    );
    if (newProgress < 0.0 || newProgress > 1.0) {
      throw ArgumentError('Progress must be between 0.0 and 1.0');
    }
    return TrajectoryStack(
      stack: stack,
      isFromStart: isFromStart,
      progress: newProgress,
    );
  }

  TrajectoryStack pushNode(PuzzleNode node) {
    return TrajectoryStack(
      stack: [...stack, node],
      isFromStart: true,
      progress: 0.0,
    );
  }

  TrajectoryStack pop() {
    if (stack.isEmpty) return this;
    if (stack.length == 1) {
      // ノードが1つだけの場合、空のスタックを返す
      return TrajectoryStack.empty;
    }
    final newStack = stack.sublist(0, stack.length - 1);
    final newLast = newStack.last;
    if (newLast is PuzzleEdge) {
      // 最後の要素がEdgeの場合、進行方向を更新
      final fromStart = (last as PuzzleNode).id == newLast.endNode.id;
      return TrajectoryStack(
        stack: newStack,
        isFromStart: fromStart,
        progress: 1.0,
      );
    } else {
      // 最後の要素がNodeの場合、fromStartとprogressは気にしない
      return TrajectoryStack(stack: newStack, isFromStart: true, progress: 0.0);
    }
  }

  TrajectoryStack moveOnEdge(PuzzleEdge edge) {
    assert(
      stack.lastOrNull is PuzzleNode,
      'Last element must be a PuzzleNode to start a new edge',
    );

    if (lastEdge == edge) {
      // 新しいEdgeと直前のEdgeが同じ場合は戻っているので、
      // 直前のEdgeを削除して進行方向を反転させる
      return TrajectoryStack(
        stack: stack.sublist(0, stack.length - 1),
        isFromStart: edge.endNode == last,
        progress: 1.0,
      );
    } else {
      return TrajectoryStack(
        stack: [...stack, edge],
        isFromStart: edge.startNode == last,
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

  @override
  String toString() {
    StringBuffer sb = StringBuffer('TraSt(');
    for (var i = 0; i < stack.length; i++) {
      if (stack[i] is PuzzleNode) {
        sb.write('N${(stack[i] as PuzzleNode).id}');
      } else if (stack[i] is PuzzleEdge) {
        final isFromStart =
            i == 0 ||
            (stack[i - 1] as PuzzleNode).id ==
                (stack[i] as PuzzleEdge).startNode.id;
        if (isFromStart) {
          sb.write('>E${(stack[i] as PuzzleEdge).edgeId}>');
        } else {
          sb.write('<E${(stack[i] as PuzzleEdge).edgeId}<');
        }
      } else {
        sb.write('Unknown');
      }
    }
    if (stack.isNotEmpty && stack.last is PuzzleEdge) {
      sb.write("p${progress.toStringAsFixed(2)}");
    }
    sb.write(')');
    return sb.toString();
  }
}
