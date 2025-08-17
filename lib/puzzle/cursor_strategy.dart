import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/puzzle_board_view.dart';
import 'package:the_witness_flutter/puzzle/puzzle_field.dart';
import 'package:the_witness_flutter/util.dart';

abstract class CursorStrategy {
  Offset handleCursorMove(
    Offset prevPosition,
    Offset newPosition,
    Offset delta,
  );
}

class InactiveCursorStrategy implements CursorStrategy {
  @override
  Offset handleCursorMove(
    Offset prevPosition,
    Offset newPosition,
    Offset delta,
  ) {
    return newPosition;
  }
}

class FreeCursorStrategy implements CursorStrategy {
  @override
  Offset handleCursorMove(
    Offset prevPosition,
    Offset newPosition,
    Offset delta,
  ) {
    return prevPosition + delta; // Move freely based on delta
  }
}

class PuzzleMoveCursorStrategy implements CursorStrategy {
  final PuzzleBoardInterface targetBoard;
  final PuzzleFieldState puzzleFieldState;

  PuzzleMoveCursorStrategy(this.targetBoard, this.puzzleFieldState);

  @override
  Offset handleCursorMove(
    Offset prevPosition,
    Offset newPosition,
    Offset delta,
  ) {
    print(
      "Handling cursor move in PuzzleMoveCursorStrategy with delta: $delta",
    );
    final result = targetBoard.handlePointerMoved(delta, true);
    if (result != null) {
      final matrix = puzzleFieldState.renderObject?.getTransformTo(
        targetBoard.renderObject,
      );
      if (matrix != null) {
        return Matrix4.inverted(matrix).transformOffset(result);
      }
    }
    return prevPosition + delta; // Default behavior if no result
  }
}
