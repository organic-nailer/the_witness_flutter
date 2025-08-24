import 'package:flutter/material.dart';
import 'package:the_witness_flutter/puzzle/puzzle_data.dart';
import 'package:the_witness_flutter/screens/stage_play_screen.dart';

class StageSelectScreen extends StatelessWidget {
  const StageSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ステージ選択'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16.0,
            mainAxisSpacing: 16.0,
            childAspectRatio: 1.5,
          ),
          itemCount: PuzzleData.stageCount,
          itemBuilder: (context, index) {
            return _StageCard(stageIndex: index);
          },
        ),
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  final int stageIndex;

  const _StageCard({required this.stageIndex});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StagePlayScreen(stageIndex: stageIndex),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: LinearGradient(
              colors: [
                Colors.deepPurple.shade100,
                Colors.deepPurple.shade200,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.extension,
                size: 48,
                color: Colors.deepPurple.shade700,
              ),
              const SizedBox(height: 8),
              Text(
                PuzzleData.getStageName(stageIndex),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple.shade800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${PuzzleData.getPuzzleCount(stageIndex)}個のパズル',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.deepPurple.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}