import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';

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
