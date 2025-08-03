import 'dart:math';
import 'dart:ui';

import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';

final puzzleString = """
+-----------^
|        
+--+  +--+  +
   |  |  |  |
+--+--+--+  |
|     |     |
+  +--+--+--+
   |  |  |   
O--+  +--+--+
""";

const Set<String> startNodeCharSet = {'O'};
const Set<String> endNodeCharSet = {'^', 'v', '>', '<', 'L', '♢'};
const Set<String> normalNodeCharSet = {'+'};
final Set<String> nodeCharSet = {
  ...startNodeCharSet,
  ...endNodeCharSet,
  ...normalNodeCharSet,
};
final Set<String> edgeCharSet = {'-', '|'};

class DefStringParser {
  static Puzzle parse(String defString) {
    final lines = defString
        .split('\n')
        .where((line) => line.isNotEmpty)
        .toList();
    final nodes = <int, PuzzleNode>{};
    final edges = <int, PuzzleEdge>{};
    final startNodes = <int>{};
    final endNodes = <int>{};

    final columnSize = (lines[0].length + 2) ~/ 3;
    final rowSize = (lines.length + 1) ~/ 2;

    final edgeLength = 1 / max(columnSize, rowSize);

    String? getNode(int x, int y) {
      if (x < 0 || x >= columnSize || y < 0 || y >= rowSize) return null;
      if (y * 2 >= lines.length) return null;
      final line = lines[y * 2];
      final index = x * 3;
      if (index < 0 || index >= line.length) return null;
      return line[index];
    }

    String? getHorizontalEdge(int x, int y) {
      if (x < 0 || x >= columnSize - 1 || y < 0 || y >= rowSize) return null;
      final line = lines[y * 2];
      final index = x * 3 + 1;
      if (index < 0 || index >= line.length) return null;
      return line[index];
    }

    String? getVerticalEdge(int x, int y) {
      if (x < 0 || x >= columnSize || y < 0 || y >= rowSize - 1) return null;
      final line = lines[y * 2 + 1];
      final index = x * 3;
      if (index < 0 || index >= line.length) return null;
      return line[index];
    }

    final Map<(int, int), PuzzleNode> nodePositions = {};
    for (int y = 0; y < rowSize; y++) {
      for (int x = 0; x < columnSize; x++) {
        final nodeChar = getNode(x, y);
        if (nodeChar == null || !nodeCharSet.contains(nodeChar)) continue;
        final nodeId = nodes.length;
        final position = Offset(
          0.5 - (columnSize - 1) / 2 * edgeLength + x * edgeLength,
          0.5 - (rowSize - 1) / 2 * edgeLength + y * edgeLength,
        );
        nodes[nodeId] = PuzzleNode(nodeId, position);
        nodePositions[(x, y)] = nodes[nodeId]!;

        if (nodeChar == 'O') {
          // スタートノード
          startNodes.add(nodeId);
        } else if (endNodeCharSet.contains(nodeChar)) {
          // エンドノード
          final offsetSize = edgeLength / 4;
          final endNodeId = nodes.length;
          if (nodeChar == 'L') {
            double verticalOffset;
            if (y == 0) {
              verticalOffset = -offsetSize; // 左端のエンドノード
            } else if (y == columnSize - 1) {
              verticalOffset = offsetSize; // 右端のエンドノード
            } else {
              verticalOffset = 0; // 中央のエンドノード
            }
            double horizontalOffset;
            if (x == 0) {
              horizontalOffset = -offsetSize; // 上端のエンドノード
            } else if (x == rowSize - 1) {
              horizontalOffset = offsetSize; // 下端のエンドノード
            } else {
              horizontalOffset = 0; // 中央のエンドノード
            }
            endNodes.add(endNodeId);
            nodes[endNodeId] = PuzzleNode(
              endNodeId,
              position + Offset(horizontalOffset, verticalOffset),
            );
            edges[edges.length] = PuzzleEdge(
              edges.length,
              nodes[nodeId]!,
              nodes[endNodeId]!,
            );
          } else if (nodeChar == '^') {
            endNodes.add(endNodeId);
            nodes[endNodeId] = PuzzleNode(
              endNodeId,
              position + Offset(0, -offsetSize),
            );
            edges[edges.length] = PuzzleEdge(
              edges.length,
              nodes[nodeId]!,
              nodes[endNodeId]!,
            );
          } else if (nodeChar == 'v') {
            endNodes.add(endNodeId);
            nodes[endNodeId] = PuzzleNode(
              endNodeId,
              position + Offset(0, offsetSize),
            );
            edges[edges.length] = PuzzleEdge(
              edges.length,
              nodes[nodeId]!,
              nodes[endNodeId]!,
            );
          } else if (nodeChar == '>') {
            endNodes.add(endNodeId);
            nodes[endNodeId] = PuzzleNode(
              endNodeId,
              position + Offset(offsetSize, 0),
            );
            edges[edges.length] = PuzzleEdge(
              edges.length,
              nodes[nodeId]!,
              nodes[endNodeId]!,
            );
          } else if (nodeChar == '<') {
            endNodes.add(endNodeId);
            nodes[endNodeId] = PuzzleNode(
              endNodeId,
              position + Offset(-offsetSize, 0),
            );
            edges[edges.length] = PuzzleEdge(
              edges.length,
              nodes[nodeId]!,
              nodes[endNodeId]!,
            );
          } else if (nodeChar == '♢') {
            endNodes.add(endNodeId);
          }
        }
      }
    }

    for (int y = 0; y < rowSize; y++) {
      for (int x = 0; x < columnSize; x++) {
        PuzzleNode? startNode = nodePositions[(x, y)];
        if (startNode == null) continue;
        // 横のエッジをチェック
        final horizontalEdge = getHorizontalEdge(x, y);
        if (horizontalEdge != null && edgeCharSet.contains(horizontalEdge)) {
          PuzzleNode? endNode;
          for (int i = x + 1; i < columnSize; i++) {
            if (nodePositions.containsKey((i, y))) {
              endNode = nodePositions[(i, y)]!;
              break;
            }
          }
          if (endNode == null) {
            throw ArgumentError(
              'No end node found for horizontal edge at ($x, $y)',
            );
          }
          final edgeId = edges.length;
          edges[edgeId] = PuzzleEdge(edgeId, startNode, endNode);
        }

        // 縦のエッジをチェック
        final verticalEdge = getVerticalEdge(x, y);
        if (verticalEdge != null && edgeCharSet.contains(verticalEdge)) {
          PuzzleNode? endNode;
          for (int i = y + 1; i < rowSize; i++) {
            if (nodePositions.containsKey((x, i))) {
              endNode = nodePositions[(x, i)]!;
              break;
            }
          }
          if (endNode == null) {
            throw ArgumentError(
              'No end node found for vertical edge at ($x, $y)',
            );
          }
          final edgeId = edges.length;
          edges[edgeId] = PuzzleEdge(edgeId, startNode, endNode);
        }
      }
    }

    return Puzzle(
      nodes: nodes,
      edges: edges,
      startNodes: startNodes,
      endNodes: endNodes,
    );
  }
}
