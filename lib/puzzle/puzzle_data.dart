import 'package:the_witness_flutter/puzzle/logic/definitions/def_string_parser.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';

// パズル生成タイプの定義
enum PuzzleGeneratorType {
  stringParser,
  directInstance,
}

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
  static final List<List<PuzzleConfig>> stagesPuzzleConfigs = [
    // ステージ 1 - 文字列パズル (3個)
    [
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
    ],
    // ステージ 2 - 混合パズル (5個)
    [
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle1()),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle2()),
    ],
    // ステージ 3 - カスタム生成中心 (4個)
    [
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle1()),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle2()),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle1()),
    ],
    // ステージ 4 - 全て文字列パズル (6個)
    [
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
      PuzzleConfig.fromString(basePuzzleString),
    ],
    // ステージ 5 - 全てカスタム生成 (7個)
    [
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle1()),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle2()),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle1()),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle2()),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle1()),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle2()),
      PuzzleConfig.fromGenerator(() => _generateCustomPuzzle1()),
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
      throw ArgumentError('Invalid puzzle index: $puzzleIndex for stage $stageIndex (max: ${puzzleCount - 1})');
    }
    
    final config = stagesPuzzleConfigs[stageIndex][puzzleIndex];
    
    switch (config.type) {
      case PuzzleGeneratorType.stringParser:
        return DefStringParser.parse(config.puzzleString!);
      case PuzzleGeneratorType.directInstance:
        return config.puzzleGenerator!();
    }
  }

  // ステージ名を取得する
  static String getStageName(int stageIndex) {
    return 'ステージ ${stageIndex + 1}';
  }

  // カスタムパズル生成関数の例
  static Puzzle _generateCustomPuzzle1() {
    // 直接Puzzleインスタンスを作成する例
    return DefStringParser.parse(basePuzzleString); // 一旦基本パズルで代用
  }

  static Puzzle _generateCustomPuzzle2() {
    // 別のカスタムパズル生成例
    return DefStringParser.parse(basePuzzleString); // 一旦基本パズルで代用
  }
}