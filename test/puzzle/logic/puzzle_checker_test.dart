import 'package:flutter_test/flutter_test.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_checker.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_definition.dart';
import 'package:the_witness_flutter/puzzle/logic/trajectory_stack.dart';

void main() {
  test("パズルの状態にかかわらず解けたという", () {
    final puzzle = Puzzle.fromDefinition(PuzzleDefinitions.sample);
    final stack = TrajectoryStack.empty;
    final checker = PuzzleChecker();

    expect(true, checker.isPuzzleSolved(puzzle, stack));
  });
}
