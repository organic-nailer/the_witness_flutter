import 'package:the_witness_flutter/puzzle/logic/definitions/def_string_parser.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';

class PuzzleData {
  static const int stageCount = 5;
  static const int puzzlesPerStage = 5;

  // 基本パズル文字列（DefStringParser.dartから複製）
  static const String basePuzzleString = """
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

  // 各ステージのパズル文字列配列
  static final List<List<String>> stagesPuzzleStrings = [
    // ステージ 1
    [
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
    ],
    // ステージ 2
    [
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
    ],
    // ステージ 3
    [
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
    ],
    // ステージ 4
    [
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
    ],
    // ステージ 5
    [
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
      basePuzzleString,
    ],
  ];

  // パズルを取得する
  static Puzzle getPuzzle(int stageIndex, int puzzleIndex) {
    if (stageIndex < 0 || stageIndex >= stageCount) {
      throw ArgumentError('Invalid stage index: $stageIndex');
    }
    if (puzzleIndex < 0 || puzzleIndex >= puzzlesPerStage) {
      throw ArgumentError('Invalid puzzle index: $puzzleIndex');
    }
    
    final puzzleString = stagesPuzzleStrings[stageIndex][puzzleIndex];
    return DefStringParser.parse(puzzleString);
  }

  // ステージ名を取得する
  static String getStageName(int stageIndex) {
    return 'ステージ ${stageIndex + 1}';
  }
}