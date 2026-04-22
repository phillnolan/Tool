import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workflow_canvas_models.dart';
import '../data/workflow_canvas_repository_provider.dart';
import '../data/workflow_node_templates.dart';
import 'workflow_canvas_layout.dart';
import 'workflow_canvas_state.dart';

const Duration _autosaveDelay = Duration(milliseconds: 450);
const Duration _nodeExecutionDelay = Duration(milliseconds: 90);
const int _maxUndoEntriesPerWorkflow = 80;

final class WorkflowCanvasNotifier extends Notifier<WorkflowCanvasState> {
  Offset? _selectionStartCanvas;
  Set<String> _selectionBaseNodeIds = const {};
  final Map<String, List<_WorkflowUndoEntry>> _undoStacksByWorkflow = {};
  bool _didFitInitialViewport = false;
  bool _didLoadStorage = false;
  bool _isDisposed = false;
  Size? _lastViewportSize;
  _WorkflowUndoEntry? _nodeDragUndoEntry;
  bool _didMoveNodesDuringDrag = false;
  int _createdNodeSerial = 0;
  int _createdConnectionSerial = 0;
  Timer? _autosaveTimer;

  @override
  WorkflowCanvasState build() {
    _undoStacksByWorkflow.clear();
    _nodeDragUndoEntry = null;
    _didMoveNodesDuringDrag = false;
    final repository = ref.watch(workflowCanvasRepositoryProvider);
    final workflows = repository.buildDefaultWorkflows();
    final activeWorkflow = workflows.first;

    ref.onDispose(() {
      _isDisposed = true;
      _autosaveTimer?.cancel();
    });

    final fittedNodes = _fitNodes(activeWorkflow.graph.nodes);
    return WorkflowCanvasState(
      workflows: workflows,
      activeWorkflowId: activeWorkflow.id,
      nodes: fittedNodes,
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
      _undoStacksByWorkflow.clear();
      _nodeDragUndoEntry = null;
      _didMoveNodesDuringDrag = false;
      state = state.copyWith(
        workflows: workflows,
        activeWorkflowId: activeWorkflow.id,
        nodes: _fitNodes(activeWorkflow.graph.nodes),
        connections: activeWorkflow.graph.connections,
        selectedNodeIds: const {},
        nodeRunStatuses: const {},
        canUndo: false,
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
        nodes: [...state.nodes, _fitNode(node)],
        selectedNodeIds: Set.unmodifiable({node.id}),
        interaction: WorkflowCanvasInteraction.idle,
        selectionRect: null,
        nodeRunStatuses: const {},
      ),
    );
  }

  void createWorkflow() {
    final id = _nextWorkflowId();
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
      nodes: _fitNodes(workflow.graph.nodes),
      connections: workflow.graph.connections,
      selectedNodeIds: const {},
      nodeRunStatuses: const {},
      canUndo: _canUndoWorkflow(id),
      lastPersistenceMessage: 'Created ${workflow.name}',
    );
    _scheduleAutosave();
  }

  void duplicateWorkflow(String workflowId) {
    final snappedState = _withActiveWorkflowSnapshot(state);
    final sourceWorkflow = _workflowById(snappedState.workflows, workflowId);
    if (sourceWorkflow == null) {
      return;
    }

    final workflow = sourceWorkflow.copyWith(
      id: _nextWorkflowId(),
      name: _copyWorkflowName(sourceWorkflow.name, snappedState.workflows),
      updatedAt: DateTime.now(),
    );
    state = snappedState.copyWith(
      workflows: [...snappedState.workflows, workflow],
      activeWorkflowId: workflow.id,
      nodes: _fitNodes(workflow.graph.nodes),
      connections: workflow.graph.connections,
      selectedNodeIds: const {},
      nodeRunStatuses: const {},
      interaction: WorkflowCanvasInteraction.idle,
      selectionRect: null,
      connectionDragStart: null,
      connectionDragEnd: null,
      hoveredNodeId: null,
      hoveredPortRef: null,
      canUndo: _canUndoWorkflow(workflow.id),
      lastPersistenceMessage: 'Duplicated ${sourceWorkflow.name}',
    );
    _syncSerialsFromState();
    _scheduleAutosave();
  }

  void deleteWorkflow(String workflowId) {
    final snappedState = _withActiveWorkflowSnapshot(state);
    final workflowIndex = snappedState.workflows.indexWhere(
      (workflow) => workflow.id == workflowId,
    );
    if (workflowIndex < 0) {
      return;
    }

    if (snappedState.workflows.length == 1) {
      final workflow = WorkflowDocument(
        id: _nextWorkflowId(),
        name: 'Workflow 1',
        graph: const WorkflowGraph(nodes: [], connections: []),
        updatedAt: DateTime.now(),
      );
      state = snappedState.copyWith(
        workflows: [workflow],
        activeWorkflowId: workflow.id,
        nodes: const [],
        connections: const [],
        selectedNodeIds: const {},
        nodeRunStatuses: const {},
        interaction: WorkflowCanvasInteraction.idle,
        selectionRect: null,
        connectionDragStart: null,
        connectionDragEnd: null,
        hoveredNodeId: null,
        hoveredPortRef: null,
        canUndo: false,
        lastPersistenceMessage: 'Deleted workflow',
      );
      _undoStacksByWorkflow.remove(workflowId);
      _syncSerialsFromState();
      _scheduleAutosave();
      return;
    }

    final remainingWorkflows = [
      for (final workflow in snappedState.workflows)
        if (workflow.id != workflowId) workflow,
    ];
    final nextActiveWorkflowId = workflowId == snappedState.activeWorkflowId
        ? remainingWorkflows[math.min(
                workflowIndex,
                remainingWorkflows.length - 1,
              )]
              .id
        : snappedState.activeWorkflowId;
    final activeWorkflow = _workflowById(
      remainingWorkflows,
      nextActiveWorkflowId,
    );
    if (activeWorkflow == null) {
      return;
    }

    state = snappedState.copyWith(
      workflows: remainingWorkflows,
      activeWorkflowId: activeWorkflow.id,
      nodes: _fitNodes(activeWorkflow.graph.nodes),
      connections: activeWorkflow.graph.connections,
      selectedNodeIds: const {},
      nodeRunStatuses: const {},
      interaction: WorkflowCanvasInteraction.idle,
      selectionRect: null,
      connectionDragStart: null,
      connectionDragEnd: null,
      hoveredNodeId: null,
      hoveredPortRef: null,
      canUndo: _canUndoWorkflow(activeWorkflow.id),
      lastPersistenceMessage: 'Deleted workflow',
    );
    _undoStacksByWorkflow.remove(workflowId);
    _syncSerialsFromState();
    _scheduleAutosave();
  }

  void undo() {
    final workflowId = state.activeWorkflowId;
    final undoStack = _undoStacksByWorkflow[workflowId];
    if (undoStack == null || undoStack.isEmpty) {
      return;
    }

    final entry = undoStack.removeLast();
    final restoredNodes = _fitNodes(entry.nodes);
    final restoredSelection = entry.selectedNodeIds
        .where((nodeId) => restoredNodes.any((node) => node.id == nodeId))
        .toSet();
    final nextState = state.copyWith(
      nodes: restoredNodes,
      connections: entry.connections,
      selectedNodeIds: Set.unmodifiable(restoredSelection),
      interaction: WorkflowCanvasInteraction.idle,
      selectionRect: null,
      connectionDragStart: null,
      connectionDragEnd: null,
      hoveredNodeId: null,
      hoveredPortRef: null,
      nodeRunStatuses: const {},
      canUndo: undoStack.isNotEmpty,
      lastPersistenceMessage: 'Undo',
    );

    _nodeDragUndoEntry = null;
    _didMoveNodesDuringDrag = false;
    state = _withActiveWorkflowSnapshot(nextState);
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
      nodes: _fitNodes(workflow.graph.nodes),
      connections: workflow.graph.connections,
      selectedNodeIds: const {},
      nodeRunStatuses: const {},
      interaction: WorkflowCanvasInteraction.idle,
      selectionRect: null,
      connectionDragStart: null,
      connectionDragEnd: null,
      hoveredPortRef: null,
      canUndo: _canUndoWorkflow(workflow.id),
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
        nodes: _fitNodes(workflow.graph.nodes),
        connections: workflow.graph.connections,
        selectedNodeIds: const {},
        nodeRunStatuses: const {},
        canUndo: _canUndoWorkflow(workflow.id),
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

  void updatePromptText(String nodeId, String text) {
    _updateNode(
      nodeId,
      (node) => _nodeWithData(node, node.data.copyWith(text: text)),
    );
  }

  void toggleNodeCollapsed(String nodeId) {
    _updateNode(nodeId, (node) {
      if (!_canCollapseNode(node.kind)) {
        return node;
      }
      return _nodeWithData(
        node,
        node.data.copyWith(isCollapsed: !node.data.isCollapsed),
      );
    });
  }

  void updateNodeSettings(String nodeId, WorkflowNodeData data) {
    _updateNode(nodeId, (node) => _nodeWithData(node, data));
  }

  void updateDelaySeconds(String nodeId, int seconds) {
    if (seconds < 0) {
      return;
    }
    _updateNode(
      nodeId,
      (node) => _nodeWithData(node, node.data.copyWith(delaySeconds: seconds)),
    );
  }

  void updateDownloadPath(String nodeId, String path) {
    _updateNode(
      nodeId,
      (node) => _nodeWithData(node, node.data.copyWith(downloadPath: path)),
    );
  }

  Future<void> pickMediaForNode(String nodeId) async {
    final node = state.nodeById(nodeId);
    if (node == null || node.kind != WorkflowNodeKind.uploadMedia) {
      return;
    }

    try {
      final media = await ref
          .read(workflowCanvasRepositoryProvider)
          .pickMediaAsset();
      if (_isDisposed || media == null) {
        return;
      }
      setUploadMediaAsset(nodeId, media);
    } on Object catch (error) {
      if (_isDisposed) {
        return;
      }
      state = state.copyWith(
        lastPersistenceMessage: 'Media pick failed: $error',
      );
    }
  }

  void setUploadMediaAsset(String nodeId, WorkflowMediaAsset media) {
    _updateNode(
      nodeId,
      (node) => _nodeWithData(node, node.data.copyWith(mediaAsset: media)),
      removeOutgoingConnections: true,
    );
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

    final nextNodes = _nodesWithNodeOnTop(state.nodes, nodeId);
    final nextState = state.copyWith(
      nodes: nextNodes,
      selectedNodeIds: Set.unmodifiable(nextSelection),
      selectionRect: null,
    );
    if (identical(nextNodes, state.nodes)) {
      state = nextState;
    } else {
      _commitGraphState(nextState, recordUndo: false);
    }
  }

  void bringNodeToFront(String nodeId) {
    final nextNodes = _nodesWithNodeOnTop(state.nodes, nodeId);
    if (identical(nextNodes, state.nodes)) {
      return;
    }

    _commitGraphState(state.copyWith(nodes: nextNodes), recordUndo: false);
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

  void deleteSelectedNodes() {
    if (state.selectedNodeIds.isEmpty) {
      return;
    }

    final deletedNodeIds = state.selectedNodeIds;
    _commitGraphState(
      state.copyWith(
        nodes: [
          for (final node in state.nodes)
            if (!deletedNodeIds.contains(node.id)) node,
        ],
        connections: [
          for (final connection in state.connections)
            if (!deletedNodeIds.contains(connection.fromNodeId) &&
                !deletedNodeIds.contains(connection.toNodeId))
              connection,
        ],
        selectedNodeIds: const {},
        interaction: WorkflowCanvasInteraction.idle,
        selectionRect: null,
        connectionDragStart: null,
        connectionDragEnd: null,
        hoveredNodeId: null,
        hoveredPortRef: null,
        nodeRunStatuses: const {},
      ),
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
    _nodeDragUndoEntry ??= _undoEntryFromState(state);
    _didMoveNodesDuringDrag = false;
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

    _didMoveNodesDuringDrag = true;
    _commitGraphState(
      state.copyWith(nodes: movedNodes),
      autosaveNow: false,
      recordUndo: false,
    );
    _scheduleAutosave();
  }

  void endNodeDrag() {
    if (state.interaction != WorkflowCanvasInteraction.draggingNodes) {
      return;
    }
    final undoEntry = _nodeDragUndoEntry;
    if (_didMoveNodesDuringDrag && undoEntry != null) {
      _pushUndoEntry(undoEntry);
    }
    _nodeDragUndoEntry = null;
    _didMoveNodesDuringDrag = false;
    _commitGraphState(
      state.copyWith(interaction: WorkflowCanvasInteraction.idle),
      recordUndo: false,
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
    final nextConnections = [
      for (final existingConnection in state.connections)
        if (existingConnection.toNodeId != input.nodeId ||
            existingConnection.toPortId != input.portId)
          existingConnection,
      connection,
    ];
    final nextNodes = _nodesAfterConnection(
      nodes: state.nodes,
      connections: nextConnections,
      connection: connection,
    );

    _commitGraphState(
      state.copyWith(
        nodes: nextNodes,
        connections: nextConnections,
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

  void _updateNode(
    String nodeId,
    WorkflowNode Function(WorkflowNode node) transform, {
    bool removeOutgoingConnections = false,
  }) {
    var didUpdate = false;
    final nextNodes = [
      for (final node in state.nodes)
        if (node.id == nodeId)
          () {
            didUpdate = true;
            return _fitNode(transform(node));
          }()
        else
          node,
    ];
    if (!didUpdate) {
      return;
    }

    final nextConnections = removeOutgoingConnections
        ? [
            for (final connection in state.connections)
              if (connection.fromNodeId != nodeId) connection,
          ]
        : state.connections;
    _commitGraphState(
      state.copyWith(
        nodes: nextNodes,
        connections: nextConnections,
        nodeRunStatuses: const {},
      ),
    );
  }

  List<WorkflowNode> _nodesWithNodeOnTop(
    List<WorkflowNode> nodes,
    String nodeId,
  ) {
    final index = nodes.indexWhere((node) => node.id == nodeId);
    if (index < 0 || index == nodes.length - 1) {
      return nodes;
    }

    final activeNode = nodes[index];
    return [
      for (var nodeIndex = 0; nodeIndex < nodes.length; nodeIndex++)
        if (nodeIndex != index) nodes[nodeIndex],
      activeNode,
    ];
  }

  WorkflowNode _nodeWithData(WorkflowNode node, WorkflowNodeData data) {
    final draft = node.copyWith(data: data);
    return switch (node.kind) {
      WorkflowNodeKind.prompt => draft.copyWith(
        bodyLines: data.isCollapsed
            ? _collapsedTextPreviewLines(data.text)
            : _textPreviewLines(data.text),
        footer: null,
      ),
      WorkflowNodeKind.uploadMedia => _uploadMediaNodeWithData(draft, data),
      WorkflowNodeKind.geminiPrompt => draft.copyWith(
        bodyLines: const [],
        chips: [_nonEmpty(data.model, fallback: 'Gemini')],
        footer: 'Double click de cau hinh',
      ),
      WorkflowNodeKind.generateImage => draft.copyWith(
        chips: _generationChips(data, includeDuration: false),
      ),
      WorkflowNodeKind.generateVideo => draft.copyWith(
        chips: _generationChips(data, includeDuration: true),
      ),
      WorkflowNodeKind.delay => draft.copyWith(
        chips: ['${data.delaySeconds}s'],
        footer: 'Cho truoc buoc tiep theo',
      ),
      WorkflowNodeKind.download => draft.copyWith(
        chips: const [],
        bodyLines: [
          data.downloadPath.trim().isEmpty
              ? 'Double click de nhap duong dan.'
              : data.downloadPath.trim(),
        ],
        footer: null,
      ),
      WorkflowNodeKind.mergeVideo => draft.copyWith(footer: null),
      WorkflowNodeKind.waitForAll => draft.copyWith(
        chips: const [],
        footer: null,
      ),
      WorkflowNodeKind.promptList ||
      WorkflowNodeKind.postFacebook ||
      WorkflowNodeKind.postYoutube ||
      WorkflowNodeKind.postTiktok ||
      WorkflowNodeKind.postInstagram => draft,
    };
  }

  WorkflowNode _uploadMediaNodeWithData(
    WorkflowNode node,
    WorkflowNodeData data,
  ) {
    final media = data.mediaAsset;
    if (media == null) {
      return node.copyWith(
        outputPorts: const [
          WorkflowPort(
            id: 'media',
            label: 'media',
            direction: WorkflowPortDirection.output,
            dataType: WorkflowDataType.media,
          ),
        ],
        bodyLines: data.isCollapsed
            ? const []
            : const ['Double click de chon anh hoac video.'],
        chips: const [],
        footer: null,
      );
    }

    final label = switch (media.kind) {
      WorkflowMediaKind.image => 'image',
      WorkflowMediaKind.video => 'video',
    };
    return node.copyWith(
      outputPorts: [
        WorkflowPort(
          id: 'media',
          label: label,
          direction: WorkflowPortDirection.output,
          dataType: media.dataType,
        ),
      ],
      bodyLines: [media.name],
      chips: data.isCollapsed ? const [] : [label.toUpperCase()],
      footer: null,
    );
  }

  List<WorkflowNode> _nodesAfterConnection({
    required List<WorkflowNode> nodes,
    required List<WorkflowConnection> connections,
    required WorkflowConnection connection,
  }) {
    return [
      for (final node in nodes)
        if (node.id == connection.toNodeId)
          _fitNode(
            _expandDynamicPorts(
              _bindInputPortDataType(node, connection),
              connections,
            ),
          )
        else
          node,
    ];
  }

  WorkflowNode _bindInputPortDataType(
    WorkflowNode node,
    WorkflowConnection connection,
  ) {
    if (node.kind == WorkflowNodeKind.delay ||
        node.kind == WorkflowNodeKind.waitForAll) {
      final outputPortId = connection.toPortId.replaceFirst(
        'input-',
        'output-',
      );
      return node.copyWith(
        inputPorts: [
          for (final port in node.inputPorts)
            if (port.id == connection.toPortId)
              _portWithDataType(port, connection.dataType)
            else
              port,
        ],
        outputPorts: [
          for (final port in node.outputPorts)
            if (port.id == outputPortId)
              _portWithDataType(port, connection.dataType)
            else
              port,
        ],
      );
    }

    if (node.kind == WorkflowNodeKind.download) {
      return node.copyWith(
        inputPorts: [
          for (final port in node.inputPorts)
            if (port.id == connection.toPortId)
              _portWithDataType(port, connection.dataType)
            else
              port,
        ],
      );
    }

    return node;
  }

  WorkflowNode _expandDynamicPorts(
    WorkflowNode node,
    List<WorkflowConnection> connections,
  ) {
    return switch (node.kind) {
      WorkflowNodeKind.geminiPrompt ||
      WorkflowNodeKind.generateImage => _ensureTrailingNumberedInputPort(
        node: node,
        connections: connections,
        idPrefix: 'image',
        labelPrefix: 'image',
        dataType: WorkflowDataType.image,
      ),
      WorkflowNodeKind.mergeVideo => _ensureTrailingNumberedInputPort(
        node: node,
        connections: connections,
        idPrefix: 'video',
        labelPrefix: 'video',
        dataType: WorkflowDataType.video,
      ),
      WorkflowNodeKind.delay || WorkflowNodeKind.waitForAll =>
        _ensureTrailingPassThroughPorts(node, connections),
      _ => node,
    };
  }

  WorkflowNode _ensureTrailingNumberedInputPort({
    required WorkflowNode node,
    required List<WorkflowConnection> connections,
    required String idPrefix,
    required String labelPrefix,
    required WorkflowDataType dataType,
  }) {
    final ports = node.inputPorts
        .where((port) => port.id.startsWith('$idPrefix-'))
        .toList(growable: false);
    if (ports.isEmpty ||
        ports.any(
          (port) => !_hasConnectionToPort(connections, node.id, port.id),
        )) {
      return node;
    }

    final nextIndex = _nextNumberedPortIndex(ports, '$idPrefix-');
    return node.copyWith(
      inputPorts: [
        ...node.inputPorts,
        WorkflowPort(
          id: '$idPrefix-$nextIndex',
          label: '$labelPrefix $nextIndex',
          direction: WorkflowPortDirection.input,
          dataType: dataType,
          isOptional: true,
        ),
      ],
    );
  }

  WorkflowNode _ensureTrailingPassThroughPorts(
    WorkflowNode node,
    List<WorkflowConnection> connections,
  ) {
    final ports = node.inputPorts
        .where((port) => port.id.startsWith('input-'))
        .toList(growable: false);
    if (ports.isEmpty ||
        ports.any(
          (port) => !_hasConnectionToPort(connections, node.id, port.id),
        )) {
      return node;
    }

    final nextIndex = _nextNumberedPortIndex(ports, 'input-');
    return node.copyWith(
      inputPorts: [
        ...node.inputPorts,
        WorkflowPort(
          id: 'input-$nextIndex',
          label: 'input $nextIndex',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.stream,
          isOptional: true,
        ),
      ],
      outputPorts: [
        ...node.outputPorts,
        WorkflowPort(
          id: 'output-$nextIndex',
          label: 'output $nextIndex',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.stream,
        ),
      ],
    );
  }

  WorkflowPort _portWithDataType(WorkflowPort port, WorkflowDataType dataType) {
    return WorkflowPort(
      id: port.id,
      label: port.label,
      direction: port.direction,
      dataType: dataType,
      isOptional: port.isOptional,
    );
  }

  bool _hasConnectionToPort(
    List<WorkflowConnection> connections,
    String nodeId,
    String portId,
  ) {
    return connections.any(
      (connection) =>
          connection.toNodeId == nodeId && connection.toPortId == portId,
    );
  }

  int _nextNumberedPortIndex(List<WorkflowPort> ports, String idPrefix) {
    var maxIndex = 0;
    for (final port in ports) {
      final index = int.tryParse(port.id.replaceFirst(idPrefix, ''));
      if (index != null && index > maxIndex) {
        maxIndex = index;
      }
    }
    return maxIndex + 1;
  }

  List<String> _textPreviewLines(String text) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    return lines;
  }

  List<String> _collapsedTextPreviewLines(String text) {
    final lines = _textPreviewLines(text);
    if (lines.isEmpty) {
      return const [];
    }
    return [_trimCollapsedPreview(lines.first)];
  }

  String _trimCollapsedPreview(String value) {
    const maxLength = 88;
    if (value.length <= maxLength) {
      return value;
    }
    return '${value.substring(0, maxLength - 1).trimRight()}...';
  }

  List<String> _generationChips(
    WorkflowNodeData data, {
    required bool includeDuration,
  }) {
    return [
      _nonEmpty(data.aspectRatio, fallback: '16:9'),
      'x${math.max(1, data.count)}',
      _nonEmpty(data.quality, fallback: '1080p'),
      _nonEmpty(data.model, fallback: includeDuration ? 'Veo' : 'Imagen 4'),
      if (includeDuration) '${math.max(1, data.durationSeconds)}s',
    ];
  }

  String _nonEmpty(String value, {required String fallback}) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  List<WorkflowNode> _fitNodes(List<WorkflowNode> nodes) {
    return [for (final node in nodes) _fitNode(node)];
  }

  WorkflowNode _fitNode(WorkflowNode node) {
    final normalizedNode = _normalizedNode(node);
    final templateSize = workflowNodeTemplate(normalizedNode.kind).size;
    final minimumSize = workflowNodeMinimumSize(
      normalizedNode,
      templateSize: templateSize,
    );
    final fittedSize = workflowFittedNodeSize(
      normalizedNode,
      minimumSize: minimumSize,
    );
    if (fittedSize == normalizedNode.size) {
      return normalizedNode;
    }
    return normalizedNode.copyWith(size: fittedSize);
  }

  WorkflowNode _normalizedNode(WorkflowNode node) {
    return switch (node.kind) {
      WorkflowNodeKind.prompt ||
      WorkflowNodeKind.uploadMedia ||
      WorkflowNodeKind.geminiPrompt ||
      WorkflowNodeKind.generateImage ||
      WorkflowNodeKind.generateVideo ||
      WorkflowNodeKind.mergeVideo ||
      WorkflowNodeKind.delay ||
      WorkflowNodeKind.download ||
      WorkflowNodeKind.waitForAll => _nodeWithData(node, node.data),
      WorkflowNodeKind.promptList ||
      WorkflowNodeKind.postFacebook ||
      WorkflowNodeKind.postYoutube ||
      WorkflowNodeKind.postTiktok ||
      WorkflowNodeKind.postInstagram => node,
    };
  }

  bool _canCollapseNode(WorkflowNodeKind kind) {
    return kind == WorkflowNodeKind.prompt ||
        kind == WorkflowNodeKind.uploadMedia;
  }

  void _commitGraphState(
    WorkflowCanvasState nextState, {
    bool autosaveNow = true,
    bool recordUndo = true,
  }) {
    if (recordUndo) {
      _pushUndoEntry(_undoEntryFromState(state));
    }
    state = _withActiveWorkflowSnapshot(
      nextState.copyWith(canUndo: _canUndoWorkflow(nextState.activeWorkflowId)),
    );
    if (autosaveNow) {
      _scheduleAutosave();
    }
  }

  _WorkflowUndoEntry _undoEntryFromState(WorkflowCanvasState source) {
    return _WorkflowUndoEntry(
      nodes: List.unmodifiable(source.nodes),
      connections: List.unmodifiable(source.connections),
      selectedNodeIds: Set.unmodifiable(source.selectedNodeIds),
    );
  }

  void _pushUndoEntry(_WorkflowUndoEntry entry) {
    final undoStack = _undoStacksByWorkflow.putIfAbsent(
      state.activeWorkflowId,
      () => <_WorkflowUndoEntry>[],
    );
    undoStack.add(entry);
    if (undoStack.length > _maxUndoEntriesPerWorkflow) {
      undoStack.removeAt(0);
    }
    if (!state.canUndo) {
      state = state.copyWith(canUndo: true);
    }
  }

  bool _canUndoWorkflow(String workflowId) {
    return _undoStacksByWorkflow[workflowId]?.isNotEmpty ?? false;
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

  String _nextWorkflowId() {
    final existingIds = {for (final workflow in state.workflows) workflow.id};
    String candidate;
    do {
      candidate = 'workflow-${DateTime.now().microsecondsSinceEpoch}';
    } while (existingIds.contains(candidate));
    return candidate;
  }

  String _copyWorkflowName(
    String sourceName,
    List<WorkflowDocument> workflows,
  ) {
    final names = {for (final workflow in workflows) workflow.name};
    final baseName = '$sourceName Copy';
    if (!names.contains(baseName)) {
      return baseName;
    }

    var serial = 2;
    var candidate = '$baseName $serial';
    while (names.contains(candidate)) {
      serial++;
      candidate = '$baseName $serial';
    }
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

final class _WorkflowUndoEntry {
  const _WorkflowUndoEntry({
    required this.nodes,
    required this.connections,
    required this.selectedNodeIds,
  });

  final List<WorkflowNode> nodes;
  final List<WorkflowConnection> connections;
  final Set<String> selectedNodeIds;
}
