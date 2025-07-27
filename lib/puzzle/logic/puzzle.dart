import 'dart:math';

import 'package:the_witness_flutter/puzzle/logic/puzzle_definition.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_element.dart';

/// パズルに関する静的なデータを格納するクラス。
class Puzzle {
  final Map<int, PuzzleNode> nodes;
  final Map<int, PuzzleEdge> edges;
  final Set<int> startNodes;
  final Set<int> endNodes;

  late final Map<int, List<({double start, double end, int edgeId})>>
  escapeEdges;
  late final Map<int, Set<PuzzleEdge>> connectedEdges;

  Puzzle({
    required this.nodes,
    required this.edges,
    required this.startNodes,
    required this.endNodes,
  }) {
    // エスケープエッジを計算する
    escapeEdges = {};
    for (var node in nodes.values) {
      escapeEdges[node.id] = [];
      final targetEdges = edges.values
          .where(
            (edge) =>
                edge.startNode.id == node.id || edge.endNode.id == node.id,
          )
          .map((edge) {
            return edge.startNode.id == node.id
                ? (edge, edge.getNVector(true).direction)
                : (edge, edge.getNVector(false).direction);
          })
          .toList();

      if (targetEdges.isEmpty) continue;

      targetEdges.sort((a, b) => a.$2.compareTo(b.$2));

      final firstTarget = targetEdges.first;
      final lastTarget = targetEdges.last;
      if (firstTarget.$2 < -pi / 2) {
        targetEdges.add((firstTarget.$1, firstTarget.$2 + 2 * pi));
      }
      if (lastTarget.$2 > pi / 2) {
        targetEdges.insert(0, (lastTarget.$1, lastTarget.$2 - 2 * pi));
      }

      for (int i = 0; i < targetEdges.length; i++) {
        // startを計算する
        double startAngle;
        if (i == 0) {
          startAngle = targetEdges[i].$2 - pi / 2;
        } else if (targetEdges[i].$2 - targetEdges[i - 1].$2 < pi) {
          startAngle = (targetEdges[i - 1].$2 + targetEdges[i].$2) / 2;
        } else {
          startAngle = targetEdges[i].$2 - pi / 2;
        }
        if (startAngle < -pi) {
          startAngle = -pi;
        }

        // endを計算する
        double endAngle;
        if (i == targetEdges.length - 1) {
          endAngle = targetEdges[i].$2 + pi / 2;
        } else if (targetEdges[i + 1].$2 - targetEdges[i].$2 < pi) {
          endAngle = (targetEdges[i].$2 + targetEdges[i + 1].$2) / 2;
        } else {
          endAngle = targetEdges[i].$2 + pi / 2;
        }
        if (endAngle > pi) {
          endAngle = pi;
        }

        escapeEdges[node.id]!.add((
          start: startAngle,
          end: endAngle,
          edgeId: targetEdges[i].$1.edgeId,
        ));
      }
    }

    // 接続されているエッジを計算する
    connectedEdges = {};
    for (var edge in edges.values) {
      connectedEdges.putIfAbsent(edge.startNode.id, () => {}).add(edge);
      connectedEdges.putIfAbsent(edge.endNode.id, () => {}).add(edge);
    }
  }

  static Puzzle fromDefinition(PuzzleDefinition definition) {
    final nodes = definition.nodes.map(
      (key, value) => MapEntry(key, PuzzleNode(key, value)),
    );
    final edges = definition.edges.map((key, value) {
      final startNode = nodes[value.startNode]!;
      final endNode = nodes[value.endNode]!;
      return MapEntry(key, PuzzleEdge(key, startNode, endNode));
    });
    return Puzzle(
      nodes: nodes,
      edges: edges,
      startNodes: definition.startNodes,
      endNodes: definition.endNodes,
    );
  }
}
