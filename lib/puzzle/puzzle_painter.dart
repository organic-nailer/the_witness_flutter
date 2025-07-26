import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';

class PuzzleCustomPainter extends CustomPainter {
  final Map<int, PuzzleNode> nodes;
  final Map<int, PuzzleEdge> edges;
  final Set<int> startNodes;
  final Set<int> endNodes;
  const PuzzleCustomPainter({
    required this.edges,
    required this.nodes,
    required this.startNodes,
    required this.endNodes,
  });

  static final backgroundColor = Colors.yellow.shade600;
  static final foregroundColor = Color.alphaBlend(
    Colors.black.withValues(alpha: 0.5),
    backgroundColor,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;

    final startDiameter = width * 9 / 80;
    final lineWidth = width / 20;

    // 背景
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = backgroundColor,
    );

    // nodeを描画
    final nodePaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill;
    for (final entry in nodes.entries) {
      final node = entry.value;
      canvas.drawCircle(
        Offset(node.position.dx * width, node.position.dy * width),
        startNodes.contains(entry.key) ? startDiameter / 2 : lineWidth / 2,
        nodePaint,
      );
    }

    // edgeを描画
    final edgePaint = Paint()
      ..color = foregroundColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke;
    for (final edge in edges.values) {
      final start = edge.startNode;
      final end = edge.endNode;
      canvas.drawLine(
        Offset(start.position.dx * width, start.position.dy * width),
        Offset(end.position.dx * width, end.position.dy * width),
        edgePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
