import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pointer_lock/pointer_lock.dart';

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
      home: const MyHomePage(title: 'The Witness Puzzle'),
    );
  }
}

enum PuzzleState { none, free, inPuzzle, cleared }

sealed class PuzzleElement {
  const PuzzleElement();
}

class PuzzleNode extends PuzzleElement {
  final int id;
  final Offset position;

  const PuzzleNode(this.id, this.position);

  bool operator <(PuzzleNode other) {
    return id < other.id;
  }

  @override
  String toString() => 'PuzzleNode(id: $id, position: $position)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PuzzleNode && other.id == id && other.position == position;
  }

  @override
  int get hashCode => id.hashCode ^ position.hashCode;
}

class PuzzleEdge extends PuzzleElement {
  final int edgeId;
  final PuzzleNode startNode;
  final PuzzleNode endNode;

  const PuzzleEdge(this.edgeId, PuzzleNode node1, PuzzleNode node2)
    : startNode = node1 < node2 ? node1 : node2,
      endNode = node1 < node2 ? node2 : node1;

  Offset getNVector(bool fromStart) {
    return fromStart
        ? (endNode.position - startNode.position) / length
        : (startNode.position - endNode.position) / length;
  }

  double get length {
    return (endNode.position - startNode.position).distance;
  }

  @override
  String toString() =>
      'PuzzleEdge(startNodeId: ${startNode.id}, endNodeId: ${endNode.id})';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PuzzleEdge &&
        other.startNode.id == startNode.id &&
        other.endNode.id == endNode.id;
  }

  @override
  int get hashCode => startNode.id.hashCode ^ endNode.id.hashCode;
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  Offset? cursorPosition;

  static const Map<int, PuzzleNode> nodes = {
    0: PuzzleNode(0, Offset(0.35, 0.2)),
    1: PuzzleNode(1, Offset(0.65, 0.2)),
    2: PuzzleNode(2, Offset(0.35, 0.5)),
    3: PuzzleNode(3, Offset(0.65, 0.5)),
    4: PuzzleNode(4, Offset(0.75, 0.5)),
    5: PuzzleNode(5, Offset(0.35, 0.8)),
    6: PuzzleNode(6, Offset(0.65, 0.8)),
  };

  final Map<int, PuzzleEdge> edges = {
    0: PuzzleEdge(0, nodes[0]!, nodes[1]!),
    1: PuzzleEdge(1, nodes[0]!, nodes[2]!),
    2: PuzzleEdge(2, nodes[1]!, nodes[3]!),
    3: PuzzleEdge(3, nodes[2]!, nodes[3]!),
    4: PuzzleEdge(4, nodes[2]!, nodes[5]!),
    5: PuzzleEdge(5, nodes[3]!, nodes[4]!),
    6: PuzzleEdge(6, nodes[3]!, nodes[6]!),
    7: PuzzleEdge(7, nodes[5]!, nodes[6]!),
  };

  final Set<int> startNodes = {5};
  final Set<int> endNodes = {4};

  List<PuzzleElement> trajectoryStack = [];
  ({bool fromStart, double progress}) currentTrajectoryState = (
    fromStart: true,
    progress: 0.0,
  );

  PuzzleState puzzleState = PuzzleState.none;

  late final Map<int, List<({double start, double end, int edgeId})>>
  escapeEdges;
  FocusNode? _focusNode;

  StreamSubscription<PointerLockMoveEvent>? _pointerLockSubscription;
  double puzzleSize = 0.0;

  @override
  void initState() {
    super.initState();

    // Initialize escape edges for each node
    escapeEdges = {};
    for (var node in nodes.values) {
      escapeEdges[node.id] = [];
      final targetEdges = edges.values
          .where(
            (edge) =>
                edge.startNode.id == node.id || edge.endNode.id == node.id,
          )
          .map((edge) {
            return edge.startNode.id == node.id
                ? (edge, edge.getNVector(true).direction)
                : (edge, edge.getNVector(false).direction);
          })
          .toList();

      if (targetEdges.isEmpty) continue;

      targetEdges.sort((a, b) => a.$2.compareTo(b.$2));

      final firstTarget = targetEdges.first;
      final lastTarget = targetEdges.last;
      if (firstTarget.$2 < -pi / 2) {
        targetEdges.add((firstTarget.$1, firstTarget.$2 + 2 * pi));
      }
      if (lastTarget.$2 > pi / 2) {
        targetEdges.insert(0, (lastTarget.$1, lastTarget.$2 - 2 * pi));
      }

      for (int i = 0; i < targetEdges.length; i++) {
        // startを計算する
        double startAngle;
        if (i == 0) {
          startAngle = targetEdges[i].$2 - pi / 2;
        } else if (targetEdges[i].$2 - targetEdges[i - 1].$2 < pi) {
          startAngle = (targetEdges[i - 1].$2 + targetEdges[i].$2) / 2;
        } else {
          startAngle = targetEdges[i].$2 - pi / 2;
        }
        if (startAngle < -pi) {
          startAngle = -pi;
        }

        // endを計算する
        double endAngle;
        if (i == targetEdges.length - 1) {
          endAngle = targetEdges[i].$2 + pi / 2;
        } else if (targetEdges[i + 1].$2 - targetEdges[i].$2 < pi) {
          endAngle = (targetEdges[i].$2 + targetEdges[i + 1].$2) / 2;
        } else {
          endAngle = targetEdges[i].$2 + pi / 2;
        }
        if (endAngle > pi) {
          endAngle = pi;
        }

        escapeEdges[node.id]!.add((
          start: startAngle,
          end: endAngle,
          edgeId: targetEdges[i].$1.edgeId,
        ));
      }
    }

    // Initialize the focus node for keyboard events
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _focusNode?.dispose();
    _pointerLockSubscription?.cancel();
    super.dispose();
  }

  void _startPointerLock() {
    if (_pointerLockSubscription != null) return;

    final subscription = pointerLock
        .createSession(
          windowsMode: PointerLockWindowsMode.capture,
          cursor: PointerLockCursor.hidden,
        )
        .listen(
          (event) {
            if (puzzleState == PuzzleState.none) return;
            if (puzzleState == PuzzleState.free ||
                puzzleState == PuzzleState.cleared) {
              // Update cursor position in free state
              if (cursorPosition != null) {
                cursorPosition = cursorPosition! + event.delta;
              }
              setState(() {});
            }
            if (puzzleState == PuzzleState.inPuzzle) {
              final movement = event.delta / puzzleSize;
              final lastElement = trajectoryStack.lastOrNull;
              if (lastElement is PuzzleEdge) {
                // Update the progress of the last edge in the trajectory
                final nVector = lastElement.getNVector(
                  currentTrajectoryState.fromStart,
                );
                final movementAlongNVector = movement.dot(nVector);
                currentTrajectoryState = (
                  fromStart: currentTrajectoryState.fromStart,
                  progress:
                      (currentTrajectoryState.progress +
                              movementAlongNVector / lastElement.length)
                          .clamp(0.0, 1.0),
                );
                cursorPosition = Offset.lerp(
                  nodes[currentTrajectoryState.fromStart
                              ? lastElement.startNode.id
                              : lastElement.endNode.id]!
                          .position *
                      puzzleSize,
                  nodes[currentTrajectoryState.fromStart
                              ? lastElement.endNode.id
                              : lastElement.startNode.id]!
                          .position *
                      puzzleSize,
                  currentTrajectoryState.progress,
                );
                if (currentTrajectoryState.progress >= 1.0) {
                  // If the progress reaches the end, pop the edge from the stack
                  trajectoryStack.add(
                    currentTrajectoryState.fromStart
                        ? lastElement.endNode
                        : lastElement.startNode,
                  );
                  currentTrajectoryState = (fromStart: true, progress: 0.0);
                  cursorPosition =
                      (trajectoryStack.last as PuzzleNode).position *
                      puzzleSize;
                } else if (currentTrajectoryState.progress <= 0.0) {
                  // If the progress goes below 0, pop the edge from the stack
                  trajectoryStack.removeLast();
                  currentTrajectoryState = (fromStart: true, progress: 0.0);
                }
                setState(() {});
              } else if (lastElement is PuzzleNode) {
                // If the last element is a node, we can start a new edge
                final escapeEdge = escapeEdges[lastElement.id];
                if (escapeEdge != null && escapeEdge.isNotEmpty) {
                  // Find the edge that matches the current direction
                  final angle = movement.direction;
                  for (var edge in escapeEdge) {
                    if (angle >= edge.start && angle < edge.end) {
                      // Create a new edge and add it to the trajectory
                      if (trajectoryStack.length >= 2 &&
                          (trajectoryStack[trajectoryStack.length - 2]
                                      as PuzzleEdge?)
                                  ?.edgeId ==
                              edge.edgeId) {
                        trajectoryStack.removeLast();
                        currentTrajectoryState = (
                          fromStart:
                              lastElement.id == edges[edge.edgeId]!.endNode.id,
                          progress: 1.0,
                        );
                      } else {
                        trajectoryStack.add(edges[edge.edgeId]!);
                        currentTrajectoryState = (
                          fromStart:
                              lastElement.id ==
                              edges[edge.edgeId]!.startNode.id,
                          progress: 0.0,
                        );
                      }
                      break;
                    }
                  }
                }
              }
            }
          },
          onError: (error) {
            print('Pointer lock error: $error');
          },
          onDone: () {
            print('Pointer lock session ended');
            _pointerLockSubscription = null;
          },
        );

    setState(() {
      _pointerLockSubscription = subscription;
    });
  }

  void _stopPointerLock() {
    _pointerLockSubscription?.cancel();
    setState(() {
      _pointerLockSubscription = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    puzzleSize = screenSize.width < screenSize.height
        ? screenSize.width - 32
        : screenSize.height - 32;

    final cursorDiameter = puzzleSize / 25;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: KeyboardListener(
            focusNode: _focusNode!,
            autofocus: true,
            onKeyEvent: (event) {
              if (event is KeyDownEvent) {
                if (event.logicalKey == LogicalKeyboardKey.space) {
                  // Handle space key to exit puzzle mode
                  if (puzzleState == PuzzleState.none) {
                    setState(() {
                      puzzleState = PuzzleState.free;
                      trajectoryStack.clear();
                      currentTrajectoryState = (fromStart: true, progress: 0.0);
                      // cursorPosition = null; // Reset cursor position
                    });
                    _startPointerLock();
                  } else {
                    setState(() {
                      puzzleState = PuzzleState.none;
                      trajectoryStack.clear();
                      currentTrajectoryState = (fromStart: true, progress: 0.0);
                      cursorPosition = null; // Reset cursor position
                    });
                    _stopPointerLock();
                  }
                }
              }
            },
            child: Container(
              width: puzzleSize,
              height: puzzleSize,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                border: Border.all(color: Colors.black, width: 2),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: PuzzleCustomPainter(
                        edges: edges,
                        nodes: nodes,
                        startNodes: startNodes,
                        endNodes: endNodes,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: TrajectoryPainter(
                        trajectoryStack: trajectoryStack,
                        currentTrajectoryState: currentTrajectoryState,
                        nodes: nodes,
                        edges: edges,
                        startNodes: startNodes,
                        endNodes: endNodes,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Listener(
                      onPointerHover: (event) {
                        if (puzzleState == PuzzleState.none) {
                          // Only update cursor position if in none state
                          setState(() {
                            cursorPosition = event.localPosition;
                          });
                        }
                      },
                      onPointerDown: (event) {
                        print('Pointer down at: ${event.localPosition}');
                        if (puzzleState == PuzzleState.free ||
                            puzzleState == PuzzleState.cleared) {
                          final pointerPosition =
                              cursorPosition!; // = event.localPosition;

                          for (var startNodeId in startNodes) {
                            final startNode = nodes[startNodeId]!;
                            final distance =
                                (pointerPosition -
                                startNode.position * puzzleSize);
                            if (distance.distance < puzzleSize * 9 / 80 / 2) {
                              // Start a new trajectory from this node
                              trajectoryStack.clear();
                              trajectoryStack.add(startNode);
                              currentTrajectoryState = (
                                fromStart: true,
                                progress: 0.0,
                              );
                              puzzleState = PuzzleState.inPuzzle;
                              cursorPosition = startNode.position * puzzleSize;
                              print('Started puzzle at node $startNodeId');
                              setState(() {});
                              return;
                            }
                          }
                        } else if (puzzleState == PuzzleState.inPuzzle) {
                          if (trajectoryStack.lastOrNull is PuzzleNode) {
                            final lastNode = trajectoryStack.last as PuzzleNode;
                            if (endNodes.contains(lastNode.id)) {
                              // If the last node is an end node, clear the puzzle
                              setState(() {
                                puzzleState = PuzzleState.cleared;
                              });
                              print('Puzzle cleared at node ${lastNode.id}');
                              return;
                            }
                          }
                          setState(() {
                            trajectoryStack.clear();
                            currentTrajectoryState = (
                              fromStart: true,
                              progress: 0.0,
                            );
                            puzzleState = PuzzleState.free;
                          });
                        }
                      },
                      onPointerUp: (event) {},
                      onPointerCancel: (event) {},
                      onPointerMove: (event) {
                        // if (puzzleState == PuzzleState.free) {
                        //   // Only update cursor position if in free state
                        //   setState(() {
                        //     cursorPosition = event.localPosition;
                        //   });
                        // }
                      },
                      child: Container(
                        color: Colors
                            .transparent, // Make the container transparent
                        child: Stack(
                          children: [
                            if (cursorPosition != null &&
                                puzzleState != PuzzleState.none)
                              Positioned(
                                left: cursorPosition!.dx - cursorDiameter / 2,
                                top: cursorPosition!.dy - cursorDiameter / 2,
                                child: Container(
                                  width: cursorDiameter,
                                  height: cursorDiameter,
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: cursorDiameter * 0.8,
                                      height: cursorDiameter * 0.8,
                                      decoration: BoxDecoration(
                                        color: Colors.white38,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (puzzleState != PuzzleState.none)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            // 背景色は指定しない（またはColors.transparent）
                            // これにより下のウィジェットが透けて見える
                            border: Border.all(
                              color: Colors.white.withOpacity(0.5),
                              width: 48.0,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      "Puzzle State: $puzzleState\n"
                              "Trajectory Stack Length: ${trajectoryStack.length}\n"
                              "Current Trajectory State: ${currentTrajectoryState.fromStart ? 'From Start' : 'From End'}, "
                              "Progress: ${currentTrajectoryState.progress.toStringAsFixed(2)}\n"
                              "Cursor Position: ${cursorPosition}\n"
                          .trim(),
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 16,
                        backgroundColor: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PuzzleCustomPainter extends CustomPainter {
  final Map<int, PuzzleNode> nodes;
  final Map<int, PuzzleEdge> edges;
  final Set<int> startNodes;
  final Set<int> endNodes;
  const PuzzleCustomPainter({
    required this.edges,
    required this.nodes,
    required this.startNodes,
    required this.endNodes,
  });

  static final backgroundColor = Colors.yellow.shade600;
  static final foregroundColor = Color.alphaBlend(
    Colors.black.withValues(alpha: 0.5),
    backgroundColor,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;

    final startDiameter = width * 9 / 80;
    final lineWidth = width / 20;

    // 背景
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = backgroundColor,
    );

    // nodeを描画
    final nodePaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill;
    for (final entry in nodes.entries) {
      final node = entry.value;
      canvas.drawCircle(
        Offset(node.position.dx * width, node.position.dy * width),
        startNodes.contains(entry.key) ? startDiameter / 2 : lineWidth / 2,
        nodePaint,
      );
    }

    // edgeを描画
    final edgePaint = Paint()
      ..color = foregroundColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke;
    for (final edge in edges.values) {
      final start = edge.startNode;
      final end = edge.endNode;
      canvas.drawLine(
        Offset(start.position.dx * width, start.position.dy * width),
        Offset(end.position.dx * width, end.position.dy * width),
        edgePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TrajectoryPainter extends CustomPainter {
  final List<PuzzleElement> trajectoryStack;
  final ({bool fromStart, double progress}) currentTrajectoryState;
  final Map<int, PuzzleNode> nodes;
  final Map<int, PuzzleEdge> edges;
  final Set<int> startNodes;
  final Set<int> endNodes;
  const TrajectoryPainter({
    required this.trajectoryStack,
    required this.currentTrajectoryState,
    required this.nodes,
    required this.edges,
    required this.startNodes,
    required this.endNodes,
  });

  static final trajectoryColor = Colors.yellow.shade100;

  @override
  void paint(Canvas canvas, Size size) {
    if (trajectoryStack.isEmpty) return;
    final width = size.width;

    // 大きさが背景と同じだと、若干はみ出すのでこちらを少し大きくしておく
    final startDiameter = width * 9 / 80 + 2;
    final lineWidth = width / 20 + 2;
    // nodeを描画
    final nodePaint = Paint()
      ..color = trajectoryColor
      ..style = PaintingStyle.fill;
    // edgeを描画
    final edgePaint = Paint()
      ..color = trajectoryColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke;
    int length = trajectoryStack.length;
    if (trajectoryStack.last is PuzzleEdge) {
      length--;
      final lastEdge = trajectoryStack.last as PuzzleEdge;
      final inNodePosition =
          nodes[currentTrajectoryState.fromStart
                  ? lastEdge.startNode.id
                  : lastEdge.endNode.id]!
              .position;
      final outNodePosition =
          nodes[currentTrajectoryState.fromStart
                  ? lastEdge.endNode.id
                  : lastEdge.startNode.id]!
              .position;
      final progress = currentTrajectoryState.progress;
      final inOffset = Offset(
        inNodePosition.dx * width,
        inNodePosition.dy * width,
      );
      final outOffset = Offset(
        outNodePosition.dx * width,
        outNodePosition.dy * width,
      );
      final currentOffset = Offset.lerp(inOffset, outOffset, progress)!;

      canvas.drawCircle(currentOffset, lineWidth / 2, nodePaint);
      canvas.drawLine(inOffset, currentOffset, edgePaint);
    }

    for (int i = 0; i < length; i++) {
      final element = trajectoryStack[i];
      if (element is PuzzleNode) {
        canvas.drawCircle(
          Offset(element.position.dx * width, element.position.dy * width),
          i == 0 && startNodes.contains(element.id)
              ? startDiameter / 2
              : lineWidth / 2,
          nodePaint,
        );
      } else if (element is PuzzleEdge) {
        canvas.drawLine(
          Offset(
            nodes[element.startNode.id]!.position.dx * width,
            nodes[element.startNode.id]!.position.dy * width,
          ),
          Offset(
            nodes[element.endNode.id]!.position.dx * width,
            nodes[element.endNode.id]!.position.dy * width,
          ),
          edgePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

extension OffsetExtension on Offset {
  Offset operator *(double factor) => Offset(dx * factor, dy * factor);

  Offset operator /(double divisor) => Offset(dx / divisor, dy / divisor);

  double dot(Offset other) => dx * other.dx + dy * other.dy;

  Offset withValues({double? dx, double? dy}) =>
      Offset(dx ?? this.dx, dy ?? this.dy);
}
