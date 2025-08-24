import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/definitions/puzzle_generator.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_definition.dart';

class Stage1Definitions {
  const Stage1Definitions._();

  static List<PuzzleGenerator> get puzzles => [
    FromDefinitionGenerator(_puzzle1),
    FromDefinitionGenerator(_puzzle2),
    StringParserGenerator(_puzzle3),
  ];

  static PuzzleDefinition get _puzzle1 => PuzzleDefinition(
    nodes: {0: Offset(0.2, 0.5), 1: Offset(0.8, 0.5)},
    edges: {0: (startNode: 0, endNode: 1)},
    startNodes: {0},
    endNodes: {1},
  );

  static PuzzleDefinition get _puzzle2 => PuzzleDefinition(
    nodes: {0: Offset(0.2, 0.2), 1: Offset(0.8, 0.2), 2: Offset(0.8, 0.8)},
    edges: {0: (startNode: 0, endNode: 1), 1: (startNode: 1, endNode: 2)},
    startNodes: {0},
    endNodes: {2},
  );

  static const _puzzle3 = """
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
}
