import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/definitions/def_string_parser.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle_definition.dart';
import 'package:the_witness_flutter/puzzle/puzzle_board_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('The Witness Flutter')),
        body: PuzzleBoardView(
          // puzzle: Puzzle.fromDefinition(PuzzleDefinitions.entry3),
          puzzle: DefStringParser.parse(puzzleString),
        ),
      ),
    );
  }
}
