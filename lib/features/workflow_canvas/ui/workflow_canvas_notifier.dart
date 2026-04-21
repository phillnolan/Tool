import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workflow_canvas_models.dart';
import '../data/workflow_canvas_repository_provider.dart';
import '../data/workflow_node_templates.dart';
import 'workflow_canvas_state.dart';

const Duration _autosaveDelay = Duration(milliseconds: 450);
const Duration _nodeExecutionDelay = Duration(milliseconds: 90);

final class WorkflowCanvasNotifier extends Notifier<WorkflowCanvasState> {
  Offset? _selectionStartCanvas;
  Set<String> _selectionBaseNodeIds = const {};
  bool _didFitInitialViewport = false;
  bool _didLoadStorage = false;
  bool _isDisposed = false;
  Size? _lastViewportSize;
  int _createdNodeSerial = 0;
  int _createdConnectionSerial = 0;
  Timer? _autosaveTimer;

  @override
  WorkflowCanvasState build() {
    final repository = ref.watch(workflowCanvasRepositoryProvider);
    final workflows = repository.buildDefaultWorkflows();
    final activeWorkflow = workflows.first;

    ref.onDispose(() {
      _isDisposed = true;
      _autosaveTimer?.cancel();
    });

    return WorkflowCanvasState(
      workflows: workflows,
      activeWorkflowId: activeWorkflow.id,
      nodes: activeWorkflow.graph.nodes,
      connections: activeWorkflow.graph.connections,
      scale: 0.82,
      viewportOffset: const Offset(120, 90),
      selectedNodeIds: const {},
      interaction: WorkflowCanvasInteraction.idle,
    );
  }

  Future<void> initializeStorage() async {
    if (_didLoadStorage) {
      return;
    }
    _didLoadStorage = true;

    try {
      final workflows = await ref
          .read(workflowCanvasRepositoryProvider)
          .loadWorkflows();
      if (_isDisposed || workflows.isEmpty) {
        return;
      }
      final activeWorkflow = workflows.first;
      state = state.copyWith(
        workflows: workflows,
        activeWorkflowId: activeWorkflow.id,
        nodes: activeWorkflow.graph.nodes,
        connections: activeWorkflow.graph.connections,
        selectedNodeIds: const {},
        nodeRunStatuses: const {},
        lastPersistenceMessage: 'Autosaved workflows loaded',
      );
      _syncSerialsFromState();
    } on Object catch (error) {
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(
        lastPersistenceMessage: 'Autosave unavailable: $error',
      );
    }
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
    addNodeAt(
      kind,
      _nextNodePosition(template.size) + _centerOf(template.size),
    );
  }

  /// Adds a node of [kind] centered on [canvasPosition].
  void addNodeAt(WorkflowNodeKind kind, Offset canvasPosition) {
    final template = workflowNodeTemplate(kind);
    final id = _nextNodeId(template.idPrefix);
    final node = template.createNode(
      id: id,
      position: canvasPosition - _centerOf(template.size),
    );

    _commitGraphState(
      state.copyWith(
        nodes: [...state.nodes, node],
        selectedNodeIds: Set.unmodifiable({node.id}),
        interaction: WorkflowCanvasInteraction.idle,
        selectionRect: null,
        nodeRunStatuses: const {},
      ),
    );
  }

  void createWorkflow() {
    final id = 'workflow-${DateTime.now().microsecondsSinceEpoch}';
    final workflow = WorkflowDocument(
      id: id,
      name: 'Workflow ${state.workflows.length + 1}',
      graph: const WorkflowGraph(nodes: [], connections: []),
      updatedAt: DateTime.now(),
    );
    final snappedState = _withActiveWorkflowSnapshot(state);
    state = snappedState.copyWith(
      workflows: [...snappedState.workflows, workflow],
      activeWorkflowId: id,
      nodes: workflow.graph.nodes,
      connections: workflow.graph.connections,
      selectedNodeIds: const {},
      nodeRunStatuses: const {},
      lastPersistenceMessage: 'Created ${workflow.name}',
    );
    _scheduleAutosave();
  }

  void selectWorkflow(String workflowId) {
    if (workflowId == state.activeWorkflowId) {
      return;
    }

    final snappedState = _withActiveWorkflowSnapshot(state);
    final workflow = _workflowById(snappedState.workflows, workflowId);
    if (workflow == null) {
      return;
    }

    state = snappedState.copyWith(
      activeWorkflowId: workflow.id,
      nodes: workflow.graph.nodes,
      connections: workflow.graph.connections,
      selectedNodeIds: const {},
      nodeRunStatuses: const {},
      interaction: WorkflowCanvasInteraction.idle,
      selectionRect: null,
      connectionDragStart: null,
      connectionDragEnd: null,
      hoveredPortRef: null,
    );
  }

  void renameWorkflow(String workflowId, String name) {
    final nextName = name.trim();
    if (nextName.isEmpty) {
      return;
    }

    final snappedState = _withActiveWorkflowSnapshot(state);
    state = snappedState.copyWith(
      workflows: [
        for (final workflow in snappedState.workflows)
          if (workflow.id == workflowId)
            workflow.copyWith(name: nextName, updatedAt: DateTime.now())
          else
            workflow,
      ],
      lastPersistenceMessage: 'Renamed workflow',
    );
    _scheduleAutosave();
  }

  Future<void> importWorkflow() async {
    try {
      final workflow = await ref
          .read(workflowCanvasRepositoryProvider)
          .importWorkflow();
      if (_isDisposed || workflow == null) {
        return;
      }
      final snappedState = _withActiveWorkflowSnapshot(state);
      state = snappedState.copyWith(
        workflows: [...snappedState.workflows, workflow],
        activeWorkflowId: workflow.id,
        nodes: workflow.graph.nodes,
        connections: workflow.graph.connections,
        selectedNodeIds: const {},
        nodeRunStatuses: const {},
        lastPersistenceMessage: 'Imported ${workflow.name}',
      );
      _scheduleAutosave();
    } on Object catch (error) {
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(lastPersistenceMessage: 'Import failed: $error');
    }
  }

  Future<void> exportActiveWorkflow() async {
    try {
      final snappedState = _withActiveWorkflowSnapshot(state);
      final workflow = _workflowById(
        snappedState.workflows,
        snappedState.activeWorkflowId,
      );
      if (workflow == null) {
        return;
      }
      state = snappedState;
      final path = await ref
          .read(workflowCanvasRepositoryProvider)
          .exportWorkflow(workflow);
      if (_isDisposed || path == null) {
        return;
      }
      state = state.copyWith(lastPersistenceMessage: 'Exported to $path');
    } on Object catch (error) {
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(lastPersistenceMessage: 'Export failed: $error');
    }
  }

  Future<void> runActiveWorkflow() async {
    if (state.isRunning || state.nodes.isEmpty) {
      return;
    }

    final order = _executionOrder();
    final statuses = {
      for (final node in state.nodes) node.id: WorkflowNodeRunStatus.queued,
    };
    state = state.copyWith(
      isRunning: true,
      nodeRunStatuses: statuses,
      lastPersistenceMessage: 'Running workflow',
    );

    for (final node in order) {
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(
        nodeRunStatuses: {
          ...state.nodeRunStatuses,
          node.id: WorkflowNodeRunStatus.running,
        },
      );
      await Future<void>.delayed(_nodeExecutionDelay);
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(
        nodeRunStatuses: {
          ...state.nodeRunStatuses,
          node.id: WorkflowNodeRunStatus.success,
        },
      );
    }

    state = state.copyWith(
      isRunning: false,
      lastPersistenceMessage: 'Workflow run completed',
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
      connectionDragStart: null,
      connectionDragEnd: null,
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
    final hitNodeIds = state
        .queryVisibleNodes(selectionCanvasRect)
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

  void copySelectedNodesForDrag() {
    if (state.selectedNodeIds.isEmpty) {
      return;
    }

    final selectedIds = state.selectedNodeIds;
    final idMap = <String, String>{};
    final copiedNodes = <WorkflowNode>[];
    for (final node in state.nodes) {
      if (!selectedIds.contains(node.id)) {
        continue;
      }
      final copiedId = _nextNodeId('${node.kind.name}-copy');
      idMap[node.id] = copiedId;
      copiedNodes.add(
        node.copyWith(
          id: copiedId,
          position: node.position + const Offset(28, 28),
        ),
      );
    }

    final copiedConnections = <WorkflowConnection>[];
    for (final connection in state.connections) {
      final fromNodeId = idMap[connection.fromNodeId];
      final toNodeId = idMap[connection.toNodeId];
      if (fromNodeId == null || toNodeId == null) {
        continue;
      }
      copiedConnections.add(
        WorkflowConnection(
          id: _nextConnectionId('copy'),
          fromNodeId: fromNodeId,
          fromPortId: connection.fromPortId,
          toNodeId: toNodeId,
          toPortId: connection.toPortId,
          dataType: connection.dataType,
        ),
      );
    }

    _commitGraphState(
      state.copyWith(
        nodes: [...state.nodes, ...copiedNodes],
        connections: [...state.connections, ...copiedConnections],
        selectedNodeIds: Set.unmodifiable(copiedNodes.map((node) => node.id)),
        nodeRunStatuses: const {},
      ),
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

    _commitGraphState(state.copyWith(nodes: movedNodes), autosaveNow: false);
    _scheduleAutosave();
  }

  void endNodeDrag() {
    if (state.interaction != WorkflowCanvasInteraction.draggingNodes) {
      return;
    }
    _commitGraphState(
      state.copyWith(interaction: WorkflowCanvasInteraction.idle),
    );
  }

  void beginConnectionDrag(WorkflowPortRef portRef, Offset screenPoint) {
    state = state.copyWith(
      interaction: WorkflowCanvasInteraction.connecting,
      connectionDragStart: portRef,
      connectionDragEnd: screenPoint,
      hoveredPortRef: portRef,
      selectionRect: null,
    );
  }

  void updateConnectionDrag(Offset screenPoint) {
    if (!state.isConnecting) {
      return;
    }
    state = state.copyWith(connectionDragEnd: screenPoint);
  }

  void endConnectionDrag(WorkflowPortRef? targetPort) {
    final startPort = state.connectionDragStart;
    if (startPort == null) {
      state = state.copyWith(
        interaction: WorkflowCanvasInteraction.idle,
        connectionDragStart: null,
        connectionDragEnd: null,
      );
      return;
    }

    final endpoints = targetPort == null
        ? null
        : _connectionEndpoints(startPort, targetPort);
    if (endpoints == null) {
      state = state.copyWith(
        interaction: WorkflowCanvasInteraction.idle,
        connectionDragStart: null,
        connectionDragEnd: null,
      );
      return;
    }

    final (:output, :input) = endpoints;
    final duplicate = state.connections.any(
      (connection) =>
          connection.fromNodeId == output.nodeId &&
          connection.fromPortId == output.portId &&
          connection.toNodeId == input.nodeId &&
          connection.toPortId == input.portId,
    );
    if (duplicate) {
      state = state.copyWith(
        interaction: WorkflowCanvasInteraction.idle,
        connectionDragStart: null,
        connectionDragEnd: null,
      );
      return;
    }

    final connection = WorkflowConnection(
      id: _nextConnectionId('${output.nodeId}-${input.nodeId}'),
      fromNodeId: output.nodeId,
      fromPortId: output.portId,
      toNodeId: input.nodeId,
      toPortId: input.portId,
      dataType: output.dataType,
    );

    _commitGraphState(
      state.copyWith(
        connections: [...state.connections, connection],
        interaction: WorkflowCanvasInteraction.idle,
        connectionDragStart: null,
        connectionDragEnd: null,
        selectedNodeIds: const {},
        nodeRunStatuses: const {},
      ),
    );
  }

  void setHoveredNode(String? nodeId) {
    if (state.hoveredNodeId == nodeId) {
      return;
    }
    state = state.copyWith(hoveredNodeId: nodeId);
  }

  void setHoveredPort(WorkflowPortRef? portRef) {
    final current = state.hoveredPortRef;
    if (_samePortRef(current, portRef)) {
      return;
    }
    state = state.copyWith(hoveredPortRef: portRef);
  }

  ({WorkflowPortRef output, WorkflowPortRef input})? _connectionEndpoints(
    WorkflowPortRef first,
    WorkflowPortRef second,
  ) {
    if (!state.canConnectPorts(first, second)) {
      return null;
    }
    if (first.isOutput && second.isInput) {
      return (output: first, input: second);
    }
    if (second.isOutput && first.isInput) {
      return (output: second, input: first);
    }
    return null;
  }

  List<WorkflowNode> _executionOrder() {
    final nodeById = {for (final node in state.nodes) node.id: node};
    final incomingCounts = {for (final node in state.nodes) node.id: 0};
    final outgoing = {for (final node in state.nodes) node.id: <String>[]};

    for (final connection in state.connections) {
      if (!nodeById.containsKey(connection.fromNodeId) ||
          !nodeById.containsKey(connection.toNodeId)) {
        continue;
      }
      incomingCounts[connection.toNodeId] =
          (incomingCounts[connection.toNodeId] ?? 0) + 1;
      outgoing[connection.fromNodeId]?.add(connection.toNodeId);
    }

    final queue = [
      for (final node in state.nodes)
        if (incomingCounts[node.id] == 0) node.id,
    ];
    final orderedIds = <String>[];
    var cursor = 0;
    while (cursor < queue.length) {
      final nodeId = queue[cursor];
      cursor++;
      orderedIds.add(nodeId);

      for (final nextNodeId in outgoing[nodeId] ?? const <String>[]) {
        final nextCount = (incomingCounts[nextNodeId] ?? 0) - 1;
        incomingCounts[nextNodeId] = nextCount;
        if (nextCount == 0) {
          queue.add(nextNodeId);
        }
      }
    }

    final orderedSet = orderedIds.toSet();
    return [
      for (final id in orderedIds) ?nodeById[id],
      for (final node in state.nodes)
        if (!orderedSet.contains(node.id)) node,
    ];
  }

  void _commitGraphState(
    WorkflowCanvasState nextState, {
    bool autosaveNow = true,
  }) {
    state = _withActiveWorkflowSnapshot(nextState);
    if (autosaveNow) {
      _scheduleAutosave();
    }
  }

  WorkflowCanvasState _withActiveWorkflowSnapshot(WorkflowCanvasState draft) {
    final graph = WorkflowGraph(
      nodes: draft.nodes,
      connections: draft.connections,
    );
    return draft.copyWith(
      workflows: [
        for (final workflow in draft.workflows)
          if (workflow.id == draft.activeWorkflowId)
            workflow.copyWith(graph: graph, updatedAt: DateTime.now())
          else
            workflow,
      ],
    );
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(_autosaveDelay, () {
      unawaited(_saveWorkflows());
    });
  }

  Future<void> _saveWorkflows() async {
    if (_isDisposed) {
      return;
    }

    final snappedState = _withActiveWorkflowSnapshot(state);
    state = snappedState.copyWith(isSaving: true);
    try {
      await ref
          .read(workflowCanvasRepositoryProvider)
          .saveWorkflows(snappedState.workflows);
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(
        isSaving: false,
        lastPersistenceMessage: 'Autosaved',
      );
    } on Object catch (error) {
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(
        isSaving: false,
        lastPersistenceMessage: 'Autosave failed: $error',
      );
    }
  }

  WorkflowDocument? _workflowById(
    List<WorkflowDocument> workflows,
    String workflowId,
  ) {
    for (final workflow in workflows) {
      if (workflow.id == workflowId) {
        return workflow;
      }
    }
    return null;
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

  String _nextConnectionId(String idPrefix) {
    final existingIds = {
      for (final connection in state.connections) connection.id,
    };
    var serial = _createdConnectionSerial + 1;
    var candidate = '$idPrefix-$serial';
    while (existingIds.contains(candidate)) {
      serial++;
      candidate = '$idPrefix-$serial';
    }
    _createdConnectionSerial = serial;
    return candidate;
  }

  void _syncSerialsFromState() {
    _createdNodeSerial = state.nodes.length;
    _createdConnectionSerial = state.connections.length;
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
        _centerOf(nodeSize) +
        Offset(stagger * 28, stagger * 24);
    return rawPosition;
  }

  Offset _centerOf(Size size) {
    return Offset(size.width / 2, size.height / 2);
  }

  bool _samePortRef(WorkflowPortRef? first, WorkflowPortRef? second) {
    if (first == null || second == null) {
      return first == second;
    }
    return first.nodeId == second.nodeId &&
        first.portId == second.portId &&
        first.direction == second.direction &&
        first.dataType == second.dataType;
  }
}
