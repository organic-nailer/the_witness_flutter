import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/logic/puzzle.dart';
import 'package:the_witness_flutter/puzzle/puzzle_board_view.dart';
import 'package:the_witness_flutter/puzzle/puzzle_field.dart';
import 'package:the_witness_flutter/puzzle/puzzle_data.dart';

class StagePlayScreen extends StatefulWidget {
  final int stageIndex;

  const StagePlayScreen({super.key, required this.stageIndex});

  @override
  State<StagePlayScreen> createState() => _StagePlayScreenState();
}

class _StagePlayScreenState extends State<StagePlayScreen>
    with TickerProviderStateMixin {
  int currentPuzzleIndex = 0;
  late PageController pageController;
  late List<Puzzle> puzzles;
  late int puzzleCount;

  @override
  void initState() {
    super.initState();
    puzzleCount = PuzzleData.getPuzzleCount(widget.stageIndex);
    pageController = PageController(initialPage: currentPuzzleIndex);
    puzzles = List.generate(
      puzzleCount,
      (index) => PuzzleData.getPuzzle(widget.stageIndex, index),
    );
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  void _previousPuzzle() {
    if (currentPuzzleIndex > 0) {
      pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _nextPuzzle() {
    if (currentPuzzleIndex < puzzleCount - 1) {
      pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${PuzzleData.getStageName(widget.stageIndex)} - パズル ${currentPuzzleIndex + 1}/$puzzleCount',
        ),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          Expanded(
            child: PuzzleField(
              child: PageView.builder(
                controller: pageController,
                onPageChanged: (index) {
                  setState(() {
                    currentPuzzleIndex = index;
                  });
                },
                itemCount: puzzleCount,
                itemBuilder: (context, index) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 800,
                        maxHeight: 600,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: PuzzleBoardView(
                          puzzle: puzzles[index],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          _buildNavigationControls(),
        ],
      ),
    );
  }

  Widget _buildNavigationControls() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 前のパズルボタン
          ElevatedButton.icon(
            onPressed: currentPuzzleIndex > 0 ? _previousPuzzle : null,
            icon: const Icon(Icons.arrow_back_ios),
            label: const Text('前のパズル'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
            ),
          ),
          // パズル進行状況
          Row(
            children: List.generate(puzzleCount, (index) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index == currentPuzzleIndex
                      ? Colors.deepPurple
                      : Colors.grey.shade400,
                ),
              );
            }),
          ),
          // 次のパズルボタン
          ElevatedButton.icon(
            onPressed: currentPuzzleIndex < puzzleCount - 1 ? _nextPuzzle : null,
            icon: const Icon(Icons.arrow_forward_ios),
            label: const Text('次のパズル'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}