import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';

class PuzzleCustomPainter extends CustomPainter {
  final Puzzle puzzle;
  final double relativeLineWidth;
  final double relativeStartDiameter;
  const PuzzleCustomPainter({
    required this.puzzle,
    required this.relativeLineWidth,
    required this.relativeStartDiameter,
  });

  static final backgroundColor = Colors.yellow.shade600;
  static final foregroundColor = Color.alphaBlend(
    Colors.black.withValues(alpha: 0.5),
    backgroundColor,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;

    final startDiameter = width * relativeStartDiameter;
    final lineWidth = width * relativeLineWidth;

    // 背景
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = backgroundColor,
    );

    // nodeを描画
    final nodePaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill;
    for (final entry in puzzle.nodes.entries) {
      final node = entry.value;
      if (puzzle.startNodes.contains(entry.key)) {
        // 開始ノードは大きく描画
        canvas.drawCircle(node.position * width, startDiameter / 2, nodePaint);
      } else if (puzzle.connectedEdges[node.id]!.length <= 1 &&
          !puzzle.endNodes.contains(entry.key)) {
        // 終端かつEndNodeでないノードは四角で描画
        canvas.drawRect(
          Rect.fromCenter(
            center: node.position * width,
            width: lineWidth,
            height: lineWidth,
          ),
          nodePaint,
        );
      } else {
        canvas.drawCircle(node.position * width, lineWidth / 2, nodePaint);
      }
    }

    // edgeを描画
    final edgePaint = Paint()
      ..color = foregroundColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke;
    for (final edge in puzzle.edges.values) {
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
