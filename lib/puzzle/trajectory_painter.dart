import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';

class TrajectoryPainter extends CustomPainter {
  final List<PuzzleElement> trajectoryStack;
  final ({bool fromStart, double progress}) currentTrajectoryState;
  final Map<int, PuzzleNode> nodes;
  final Map<int, PuzzleEdge> edges;
  final Set<int> startNodes;
  final Set<int> endNodes;
  const TrajectoryPainter({
    required this.trajectoryStack,
    required this.currentTrajectoryState,
    required this.nodes,
    required this.edges,
    required this.startNodes,
    required this.endNodes,
  });

  static final trajectoryColor = Colors.yellow.shade100;

  @override
  void paint(Canvas canvas, Size size) {
    if (trajectoryStack.isEmpty) return;
    final width = size.width;

    // 大きさが背景と同じだと、若干はみ出すのでこちらを少し大きくしておく
    final startDiameter = width * 9 / 80 + 2;
    final lineWidth = width / 20 + 2;
    // nodeを描画
    final nodePaint = Paint()
      ..color = trajectoryColor
      ..style = PaintingStyle.fill;
    // edgeを描画
    final edgePaint = Paint()
      ..color = trajectoryColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke;
    int length = trajectoryStack.length;
    if (trajectoryStack.last is PuzzleEdge) {
      length--;
      final lastEdge = trajectoryStack.last as PuzzleEdge;
      final inNodePosition =
          nodes[currentTrajectoryState.fromStart
                  ? lastEdge.startNode.id
                  : lastEdge.endNode.id]!
              .position;
      final outNodePosition =
          nodes[currentTrajectoryState.fromStart
                  ? lastEdge.endNode.id
                  : lastEdge.startNode.id]!
              .position;
      final progress = currentTrajectoryState.progress;
      final inOffset = Offset(
        inNodePosition.dx * width,
        inNodePosition.dy * width,
      );
      final outOffset = Offset(
        outNodePosition.dx * width,
        outNodePosition.dy * width,
      );
      final currentOffset = Offset.lerp(inOffset, outOffset, progress)!;

      canvas.drawCircle(currentOffset, lineWidth / 2, nodePaint);
      canvas.drawLine(inOffset, currentOffset, edgePaint);
    }

    for (int i = 0; i < length; i++) {
      final element = trajectoryStack[i];
      if (element is PuzzleNode) {
        canvas.drawCircle(
          Offset(element.position.dx * width, element.position.dy * width),
          i == 0 && startNodes.contains(element.id)
              ? startDiameter / 2
              : lineWidth / 2,
          nodePaint,
        );
      } else if (element is PuzzleEdge) {
        canvas.drawLine(
          Offset(
            nodes[element.startNode.id]!.position.dx * width,
            nodes[element.startNode.id]!.position.dy * width,
          ),
          Offset(
            nodes[element.endNode.id]!.position.dx * width,
            nodes[element.endNode.id]!.position.dy * width,
          ),
          edgePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
