import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workflow_canvas_models.dart';
import '../data/workflow_canvas_repository_provider.dart';
import '../data/workflow_node_templates.dart';
import 'workflow_canvas_layout.dart';
import 'workflow_canvas_state.dart';

final class WorkflowCanvasNotifier extends Notifier<WorkflowCanvasState> {
  Offset? _selectionStartCanvas;
  Set<String> _selectionBaseNodeIds = const {};
  bool _didFitInitialViewport = false;
  Size? _lastViewportSize;
  int _createdNodeSerial = 0;

  @override
  WorkflowCanvasState build() {
    final graph = ref
        .watch(workflowCanvasRepositoryProvider)
        .loadInitialGraph();
    return WorkflowCanvasState(
      nodes: graph.nodes,
      connections: graph.connections,
      scale: 0.82,
      viewportOffset: const Offset(120, 90),
      selectedNodeIds: const {},
      interaction: WorkflowCanvasInteraction.idle,
    );
  }

  void applyInitialViewport(Size viewportSize) {
    _lastViewportSize = viewportSize;
    if (_didFitInitialViewport || viewportSize.isEmpty) {
      return;
    }
    _didFitInitialViewport = true;
    fitWorkflow(viewportSize, maxInitialScale: 0.9);
  }

  /// Adds a node of [kind] near the center of the current viewport.
  void addNode(WorkflowNodeKind kind) {
    final template = workflowNodeTemplate(kind);
    final id = _nextNodeId(template.idPrefix);
    final node = template.createNode(
      id: id,
      position: _nextNodePosition(template.size),
    );

    state = state.copyWith(
      nodes: [...state.nodes, node],
      selectedNodeIds: Set.unmodifiable({node.id}),
      interaction: WorkflowCanvasInteraction.idle,
      selectionRect: null,
    );
  }

  void zoomAt(Offset focalPoint, double scaleFactor) {
    if (scaleFactor <= 0) {
      return;
    }

    final previousScale = state.scale;
    final nextScale = WorkflowCanvasState.clampScale(
      previousScale * scaleFactor,
    );
    if ((nextScale - previousScale).abs() < 0.0001) {
      return;
    }

    final focalCanvasPoint = state.screenToCanvas(focalPoint);
    final nextOffset = focalPoint - focalCanvasPoint * nextScale;
    state = state.copyWith(scale: nextScale, viewportOffset: nextOffset);
  }

  void panBy(Offset delta) {
    if (delta == Offset.zero) {
      return;
    }
    state = state.copyWith(viewportOffset: state.viewportOffset + delta);
  }

  void fitWorkflow(Size viewportSize, {double? maxInitialScale}) {
    if (viewportSize.isEmpty || state.nodes.isEmpty) {
      return;
    }

    final bounds = state.workflowBounds.inflate(180);
    final widthScale = viewportSize.width / bounds.width;
    final heightScale = viewportSize.height / bounds.height;
    final targetScale = math.min(widthScale, heightScale);
    final cappedScale = maxInitialScale == null
        ? targetScale
        : math.min(targetScale, maxInitialScale);
    final nextScale = WorkflowCanvasState.clampScale(cappedScale);
    final nextOffset = Offset(
      (viewportSize.width - bounds.width * nextScale) / 2 -
          bounds.left * nextScale,
      (viewportSize.height - bounds.height * nextScale) / 2 -
          bounds.top * nextScale,
    );

    state = state.copyWith(scale: nextScale, viewportOffset: nextOffset);
  }

  void setSpacePressed(bool isPressed) {
    if (state.isSpacePressed == isPressed) {
      return;
    }
    state = state.copyWith(isSpacePressed: isPressed);
  }

  void beginPan() {
    state = state.copyWith(
      interaction: WorkflowCanvasInteraction.panning,
      selectionRect: null,
    );
  }

  void endPan() {
    if (state.interaction != WorkflowCanvasInteraction.panning) {
      return;
    }
    state = state.copyWith(interaction: WorkflowCanvasInteraction.idle);
  }

  void selectNode(String nodeId, {bool additive = false, bool toggle = false}) {
    final nextSelection = <String>{};
    if (additive) {
      nextSelection.addAll(state.selectedNodeIds);
    }

    if (toggle && nextSelection.contains(nodeId)) {
      nextSelection.remove(nodeId);
    } else {
      nextSelection.add(nodeId);
    }

    state = state.copyWith(
      selectedNodeIds: Set.unmodifiable(nextSelection),
      selectionRect: null,
    );
  }

  void clearSelection() {
    state = state.copyWith(
      selectedNodeIds: const {},
      selectionRect: null,
      interaction: WorkflowCanvasInteraction.idle,
    );
  }

  void selectAll() {
    state = state.copyWith(
      selectedNodeIds: Set.unmodifiable(state.nodes.map((node) => node.id)),
      selectionRect: null,
    );
  }

  void beginSelection(Offset startLocalPoint, {bool additive = false}) {
    _selectionStartCanvas = state.screenToCanvas(startLocalPoint);
    _selectionBaseNodeIds = additive ? state.selectedNodeIds : const {};
    state = state.copyWith(
      interaction: WorkflowCanvasInteraction.selecting,
      selectedNodeIds: _selectionBaseNodeIds,
      selectionRect: Rect.fromPoints(startLocalPoint, startLocalPoint),
    );
  }

  void updateSelection(Offset currentLocalPoint) {
    final selectionStart = _selectionStartCanvas;
    if (selectionStart == null) {
      return;
    }

    final currentCanvasPoint = state.screenToCanvas(currentLocalPoint);
    final selectionCanvasRect = Rect.fromPoints(
      selectionStart,
      currentCanvasPoint,
    );
    final hitNodeIds = state.nodes
        .where((node) => selectionCanvasRect.overlaps(node.rect))
        .map((node) => node.id);

    state = state.copyWith(
      selectedNodeIds: Set.unmodifiable({
        ..._selectionBaseNodeIds,
        ...hitNodeIds,
      }),
      selectionRect: Rect.fromPoints(
        state.canvasToScreen(selectionStart),
        currentLocalPoint,
      ),
    );
  }

  void endSelection() {
    if (state.interaction != WorkflowCanvasInteraction.selecting) {
      return;
    }

    _selectionStartCanvas = null;
    _selectionBaseNodeIds = const {};
    state = state.copyWith(
      interaction: WorkflowCanvasInteraction.idle,
      selectionRect: null,
    );
  }

  void beginNodeDrag() {
    state = state.copyWith(
      interaction: WorkflowCanvasInteraction.draggingNodes,
      selectionRect: null,
    );
  }

  void moveSelectedNodes(Offset screenDelta) {
    if (screenDelta == Offset.zero || state.selectedNodeIds.isEmpty) {
      return;
    }

    final canvasDelta = screenDelta / state.scale;
    final selectedIds = state.selectedNodeIds;
    final movedNodes = [
      for (final node in state.nodes)
        if (selectedIds.contains(node.id))
          node.copyWith(position: node.position + canvasDelta)
        else
          node,
    ];

    state = state.copyWith(nodes: movedNodes);
  }

  void endNodeDrag() {
    if (state.interaction != WorkflowCanvasInteraction.draggingNodes) {
      return;
    }
    state = state.copyWith(interaction: WorkflowCanvasInteraction.idle);
  }

  void setHoveredNode(String? nodeId) {
    if (state.hoveredNodeId == nodeId) {
      return;
    }
    state = state.copyWith(hoveredNodeId: nodeId);
  }

  String _nextNodeId(String idPrefix) {
    final existingIds = {for (final node in state.nodes) node.id};
    var serial = _createdNodeSerial + 1;
    var candidate = '$idPrefix-$serial';
    while (existingIds.contains(candidate)) {
      serial++;
      candidate = '$idPrefix-$serial';
    }
    _createdNodeSerial = serial;
    return candidate;
  }

  Offset _nextNodePosition(Size nodeSize) {
    final viewportSize = _lastViewportSize;
    final viewportCenter = viewportSize == null || viewportSize.isEmpty
        ? state.workflowBounds.center
        : state.screenToCanvas(
            Offset(viewportSize.width / 2, viewportSize.height / 2),
          );
    final stagger = (_createdNodeSerial - 1) % 6;
    final rawPosition =
        viewportCenter -
        Offset(nodeSize.width / 2, nodeSize.height / 2) +
        Offset(stagger * 28, stagger * 24);
    final maxX = math.max(0.0, workflowCanvasExtent.width - nodeSize.width);
    final maxY = math.max(0.0, workflowCanvasExtent.height - nodeSize.height);

    return Offset(
      rawPosition.dx.clamp(0.0, maxX).toDouble(),
      rawPosition.dy.clamp(0.0, maxY).toDouble(),
    );
  }
}
