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
  static const PuzzleDefinition sample = PuzzleDefinition(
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

  static const PuzzleDefinition entry1 = PuzzleDefinition(
    nodes: {0: Offset(0.2, 0.5), 1: Offset(0.8, 0.5)},
    edges: {0: (startNode: 0, endNode: 1)},
    startNodes: {0},
    endNodes: {1},
  );

  static const PuzzleDefinition entry2 = PuzzleDefinition(
    nodes: {0: Offset(0.2, 0.2), 1: Offset(0.8, 0.2), 2: Offset(0.8, 0.8)},
    edges: {0: (startNode: 0, endNode: 1), 1: (startNode: 1, endNode: 2)},
    startNodes: {0},
    endNodes: {2},
  );

  static const PuzzleDefinition entry3 = PuzzleDefinition(
    nodes: {
      0: Offset(0.9, 0.05),
      1: Offset(0.1, 0.1),
      2: Offset(0.9, 0.1),
      3: Offset(0.1, 0.3),
      4: Offset(0.3, 0.3),
      5: Offset(0.5, 0.3),
      6: Offset(0.7, 0.3),
      7: Offset(0.9, 0.3),
      8: Offset(0.1, 0.5),
      9: Offset(0.3, 0.5),
      10: Offset(0.5, 0.5),
      11: Offset(0.7, 0.5),
      12: Offset(0.1, 0.7),
      13: Offset(0.3, 0.7),
      14: Offset(0.5, 0.7),
      15: Offset(0.7, 0.7),
      16: Offset(0.9, 0.7),
      17: Offset(0.1, 0.9),
      18: Offset(0.3, 0.9),
      19: Offset(0.5, 0.9),
      20: Offset(0.7, 0.9),
      21: Offset(0.9, 0.9),
    },
    edges: {
      0: (startNode: 0, endNode: 2),
      1: (startNode: 1, endNode: 2),
      2: (startNode: 1, endNode: 3),
      3: (startNode: 3, endNode: 4),
      4: (startNode: 4, endNode: 9),
      5: (startNode: 5, endNode: 6),
      6: (startNode: 5, endNode: 10),
      7: (startNode: 6, endNode: 11),
      8: (startNode: 7, endNode: 16),
      9: (startNode: 8, endNode: 9),
      10: (startNode: 8, endNode: 12),
      11: (startNode: 9, endNode: 10),
      12: (startNode: 10, endNode: 11),
      13: (startNode: 10, endNode: 14),
      14: (startNode: 13, endNode: 14),
      15: (startNode: 13, endNode: 18),
      16: (startNode: 14, endNode: 15),
      17: (startNode: 14, endNode: 19),
      18: (startNode: 15, endNode: 16),
      19: (startNode: 15, endNode: 20),
      20: (startNode: 17, endNode: 18),
      21: (startNode: 19, endNode: 20),
      22: (startNode: 20, endNode: 21),
    },
    startNodes: {17},
    endNodes: {0},
  );
}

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
