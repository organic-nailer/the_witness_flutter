import 'package:the_witness_flutter/puzzle/logic/definitions/puzzle_generator.dart';
import 'package:the_witness_flutter/puzzle/logic/definitions/stage1/stage1.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';

// パズル生成タイプの定義
enum PuzzleGeneratorType { stringParser, directInstance }

// パズル生成設定
class PuzzleConfig {
  final PuzzleGeneratorType type;
  final String? puzzleString;
  final Puzzle Function()? puzzleGenerator;

  const PuzzleConfig.fromString(this.puzzleString)
    : type = PuzzleGeneratorType.stringParser,
      puzzleGenerator = null;

  const PuzzleConfig.fromGenerator(this.puzzleGenerator)
    : type = PuzzleGeneratorType.directInstance,
      puzzleString = null;
}

class PuzzleData {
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

  // 各ステージのパズル設定配列
  static final List<List<PuzzleGenerator>> stagesPuzzleConfigs = [
    // ステージ 1 - 文字列パズル (3個)
    Stage1Definitions.puzzles,
    // ステージ 2 - 混合パズル (5個)
    [
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
    ],
    // ステージ 3 - カスタム生成中心 (4個)
    [
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
    ],
    // ステージ 4 - 全て文字列パズル (6個)
    [
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
    ],
    // ステージ 5 - 全てカスタム生成 (7個)
    [
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
      StringParserGenerator(basePuzzleString),
    ],
  ];

  // ステージ数を取得する
  static int get stageCount => stagesPuzzleConfigs.length;

  // 指定ステージのパズル数を取得する
  static int getPuzzleCount(int stageIndex) {
    if (stageIndex < 0 || stageIndex >= stageCount) {
      throw ArgumentError('Invalid stage index: $stageIndex');
    }
    return stagesPuzzleConfigs[stageIndex].length;
  }

  // パズルを取得する
  static Puzzle getPuzzle(int stageIndex, int puzzleIndex) {
    if (stageIndex < 0 || stageIndex >= stageCount) {
      throw ArgumentError('Invalid stage index: $stageIndex');
    }
    final puzzleCount = getPuzzleCount(stageIndex);
    if (puzzleIndex < 0 || puzzleIndex >= puzzleCount) {
      throw ArgumentError(
        'Invalid puzzle index: $puzzleIndex for stage $stageIndex (max: ${puzzleCount - 1})',
      );
    }

    final config = stagesPuzzleConfigs[stageIndex][puzzleIndex];

    return config.generate();
  }

  // ステージ名を取得する
  static String getStageName(int stageIndex) {
    return 'ステージ ${stageIndex + 1}';
  }
}
