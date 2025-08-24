import 'package:the_witness_flutter/puzzle/logic/definitions/def_string_parser.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_definition.dart';

sealed class PuzzleGenerator {
  Puzzle generate();
}

class StringParserGenerator implements PuzzleGenerator {
  final String puzzleString;

  StringParserGenerator(this.puzzleString);

  @override
  Puzzle generate() {
    return DefStringParser.parse(puzzleString);
  }
}

class DirectInstanceGenerator implements PuzzleGenerator {
  final Puzzle Function() puzzleGenerator;

  DirectInstanceGenerator(this.puzzleGenerator);

  @override
  Puzzle generate() {
    return puzzleGenerator();
  }
}

class FromDefinitionGenerator implements PuzzleGenerator {
  final PuzzleDefinition definition;

  FromDefinitionGenerator(this.definition);

  @override
  Puzzle generate() {
    return Puzzle.fromDefinition(definition);
  }
}
