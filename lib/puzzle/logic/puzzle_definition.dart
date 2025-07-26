import 'package:flutter/material.dart';

/// パズルの定義を格納するクラス。
class PuzzleDefinition {
  /// ノードの位置を格納するマップ。
  ///
  /// キーはノードのID、値はノードの位置（0から1の範囲で表現）。
  ///
  /// 例: {0: Offset(0.5, 0.5), 1: Offset(0.75, 0.25)}
  ///
  /// ノードの座標系はボードの左上が原点(0, 0)で、右下が(1, 1)。
  final Map<int, Offset> nodes;
  final Map<int, ({int startNode, int endNode})> edges;
  final Set<int> startNodes;
  final Set<int> endNodes;

  const PuzzleDefinition({
    required this.nodes,
    required this.edges,
    required this.startNodes,
    required this.endNodes,
  });
}

abstract class PuzzleDefinitions {
  static const PuzzleDefinition simple = PuzzleDefinition(
    nodes: {
      0: Offset(0.35, 0.2),
      1: Offset(0.65, 0.2),
      2: Offset(0.35, 0.5),
      3: Offset(0.65, 0.5),
      4: Offset(0.75, 0.5),
      5: Offset(0.35, 0.8),
      6: Offset(0.65, 0.8),
    },
    edges: {
      0: (startNode: 0, endNode: 1),
      1: (startNode: 0, endNode: 2),
      2: (startNode: 1, endNode: 3),
      3: (startNode: 2, endNode: 3),
      4: (startNode: 2, endNode: 5),
      5: (startNode: 3, endNode: 4),
      6: (startNode: 3, endNode: 6),
      7: (startNode: 5, endNode: 6),
    },
    startNodes: {5},
    endNodes: {4},
  );
}
