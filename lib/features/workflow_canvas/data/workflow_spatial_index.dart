import 'dart:math' as math;
import 'dart:ui';

import 'workflow_canvas_models.dart';

const double _defaultCellSize = 512;

/// Grid-based spatial index for viewport culling and pointer hit-testing.
final class WorkflowSpatialIndex {
  WorkflowSpatialIndex(
    List<WorkflowNode> nodes, {
    double cellSize = _defaultCellSize,
  }) : _cellSize = cellSize,
       _nodeById = {for (final node in nodes) node.id: node},
       _nodeOrder = {
         for (var index = 0; index < nodes.length; index++)
           nodes[index].id: index,
       } {
    for (final node in nodes) {
      for (final key in _cellKeysFor(node.rect)) {
        (_cells[key] ??= <String>[]).add(node.id);
      }
    }
  }

  final double _cellSize;
  final Map<String, WorkflowNode> _nodeById;
  final Map<String, int> _nodeOrder;
  final Map<_CellKey, List<String>> _cells = {};

  List<WorkflowNode> query(Rect worldRect) {
    if (worldRect.isEmpty) {
      return const [];
    }

    final ids = <String>{};
    for (final key in _cellKeysFor(worldRect)) {
      final cellNodeIds = _cells[key];
      if (cellNodeIds == null) {
        continue;
      }
      ids.addAll(cellNodeIds);
    }

    final nodes = <WorkflowNode>[];
    for (final id in ids) {
      final node = _nodeById[id];
      if (node == null || !node.rect.overlaps(worldRect)) {
        continue;
      }
      nodes.add(node);
    }
    nodes.sort(
      (a, b) => (_nodeOrder[a.id] ?? 0).compareTo(_nodeOrder[b.id] ?? 0),
    );
    return nodes;
  }

  WorkflowNode? hitTest(Offset worldPoint) {
    final candidates = query(Rect.fromCircle(center: worldPoint, radius: 1));
    for (final node in candidates.reversed) {
      if (node.rect.contains(worldPoint)) {
        return node;
      }
    }
    return null;
  }

  Iterable<_CellKey> _cellKeysFor(Rect rect) sync* {
    final left = (rect.left / _cellSize).floor();
    final right = (math.max(rect.left, rect.right - 0.01) / _cellSize).floor();
    final top = (rect.top / _cellSize).floor();
    final bottom = (math.max(rect.top, rect.bottom - 0.01) / _cellSize).floor();

    for (var x = left; x <= right; x++) {
      for (var y = top; y <= bottom; y++) {
        yield _CellKey(x, y);
      }
    }
  }
}

final class _CellKey {
  const _CellKey(this.x, this.y);

  final int x;
  final int y;

  @override
  bool operator ==(Object other) {
    return other is _CellKey && other.x == x && other.y == y;
  }

  @override
  int get hashCode => Object.hash(x, y);
}
