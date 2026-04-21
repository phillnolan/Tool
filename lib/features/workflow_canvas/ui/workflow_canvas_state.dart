import 'dart:math' as math;
import 'dart:ui';

import '../data/workflow_canvas_models.dart';

enum WorkflowCanvasInteraction { idle, panning, selecting, draggingNodes }

final class WorkflowCanvasState {
  const WorkflowCanvasState({
    required this.nodes,
    required this.connections,
    required this.scale,
    required this.viewportOffset,
    required this.selectedNodeIds,
    required this.interaction,
    this.selectionRect,
    this.isSpacePressed = false,
    this.hoveredNodeId,
  });

  static const double minScale = 0.16;
  static const double maxScale = 2.6;
  static const Object _unchanged = Object();

  final List<WorkflowNode> nodes;
  final List<WorkflowConnection> connections;
  final double scale;
  final Offset viewportOffset;
  final Set<String> selectedNodeIds;
  final WorkflowCanvasInteraction interaction;
  final Rect? selectionRect;
  final bool isSpacePressed;
  final String? hoveredNodeId;

  bool get isPanning => interaction == WorkflowCanvasInteraction.panning;

  Rect get workflowBounds {
    if (nodes.isEmpty) {
      return Rect.zero;
    }

    var bounds = nodes.first.rect;
    for (final node in nodes.skip(1)) {
      bounds = bounds.expandToInclude(node.rect);
    }
    return bounds;
  }

  Offset screenToCanvas(Offset localPoint) {
    return (localPoint - viewportOffset) / scale;
  }

  Offset canvasToScreen(Offset canvasPoint) {
    return viewportOffset + canvasPoint * scale;
  }

  WorkflowNode? nodeById(String id) {
    for (final node in nodes) {
      if (node.id == id) {
        return node;
      }
    }
    return null;
  }

  WorkflowNode? nodeAtCanvasPosition(Offset canvasPoint) {
    for (final node in nodes.reversed) {
      if (node.rect.contains(canvasPoint)) {
        return node;
      }
    }
    return null;
  }

  WorkflowCanvasState copyWith({
    List<WorkflowNode>? nodes,
    List<WorkflowConnection>? connections,
    double? scale,
    Offset? viewportOffset,
    Set<String>? selectedNodeIds,
    WorkflowCanvasInteraction? interaction,
    Object? selectionRect = _unchanged,
    bool? isSpacePressed,
    Object? hoveredNodeId = _unchanged,
  }) {
    return WorkflowCanvasState(
      nodes: nodes ?? this.nodes,
      connections: connections ?? this.connections,
      scale: scale ?? this.scale,
      viewportOffset: viewportOffset ?? this.viewportOffset,
      selectedNodeIds: selectedNodeIds ?? this.selectedNodeIds,
      interaction: interaction ?? this.interaction,
      selectionRect: identical(selectionRect, _unchanged)
          ? this.selectionRect
          : selectionRect as Rect?,
      isSpacePressed: isSpacePressed ?? this.isSpacePressed,
      hoveredNodeId: identical(hoveredNodeId, _unchanged)
          ? this.hoveredNodeId
          : hoveredNodeId as String?,
    );
  }

  static double clampScale(double value) {
    return math.min(maxScale, math.max(minScale, value));
  }
}
