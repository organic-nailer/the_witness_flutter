import 'dart:ui';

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

  PuzzleNode getInNode(bool fromStart) {
    return fromStart ? startNode : endNode;
  }

  PuzzleNode getOutNode(bool fromStart) {
    return fromStart ? endNode : startNode;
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
