import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/definitions/def_string_parser.dart';
import 'package:the_witness_flutter/puzzle/puzzle_board_view.dart';
import 'package:the_witness_flutter/puzzle/puzzle_field.dart';

class PlaygroundView extends StatefulWidget {
  const PlaygroundView({super.key});

  @override
  State<PlaygroundView> createState() => _PlaygroundViewState();
}

class _PlaygroundViewState extends State<PlaygroundView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Playground')),
      body: PuzzleField(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800, maxHeight: 600),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: PuzzleBoardView(
                puzzle: DefStringParser.parse(puzzleString),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
