import 'dart:math' as math;
import 'dart:ui';

import '../data/workflow_canvas_models.dart';
import '../data/workflow_spatial_index.dart';
import 'workflow_canvas_layout.dart';

enum WorkflowCanvasInteraction {
  idle,
  panning,
  selecting,
  draggingNodes,
  connecting,
}

final class WorkflowCanvasState {
  WorkflowCanvasState({
    required this.workflows,
    required this.activeWorkflowId,
    required this.nodes,
    required this.connections,
    required this.scale,
    required this.viewportOffset,
    required this.selectedNodeIds,
    required this.interaction,
    WorkflowSpatialIndex? spatialIndex,
    this.nodeRunStatuses = const {},
    this.selectionRect,
    this.isSpacePressed = false,
    this.isRunning = false,
    this.isSaving = false,
    this.canUndo = false,
    this.hoveredNodeId,
    this.hoveredPortRef,
    this.connectionDragStart,
    this.connectionDragEnd,
    this.lastPersistenceMessage,
  }) : spatialIndex = spatialIndex ?? WorkflowSpatialIndex(nodes);

  static const double minScale = 0.01;
  static const double maxScale = 1.5;
  static const Object _unchanged = _WorkflowCanvasUnchanged();

  final List<WorkflowDocument> workflows;
  final String activeWorkflowId;
  final List<WorkflowNode> nodes;
  final List<WorkflowConnection> connections;
  final WorkflowSpatialIndex spatialIndex;
  final double scale;
  final Offset viewportOffset;
  final Set<String> selectedNodeIds;
  final WorkflowCanvasInteraction interaction;
  final Map<String, WorkflowNodeRunStatus> nodeRunStatuses;
  final Rect? selectionRect;
  final bool isSpacePressed;
  final bool isRunning;
  final bool isSaving;
  final bool canUndo;
  final String? hoveredNodeId;
  final WorkflowPortRef? hoveredPortRef;
  final WorkflowPortRef? connectionDragStart;
  final Offset? connectionDragEnd;
  final String? lastPersistenceMessage;

  bool get isPanning => interaction == WorkflowCanvasInteraction.panning;

  bool get isConnecting =>
      interaction == WorkflowCanvasInteraction.connecting &&
      connectionDragStart != null;

  WorkflowDocument? get activeWorkflow {
    for (final workflow in workflows) {
      if (workflow.id == activeWorkflowId) {
        return workflow;
      }
    }
    return null;
  }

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

  Rect visibleWorldRect(Size viewportSize, {double margin = 160}) {
    if (viewportSize.isEmpty) {
      return Rect.zero;
    }
    return Rect.fromPoints(
      screenToCanvas(Offset.zero),
      screenToCanvas(Offset(viewportSize.width, viewportSize.height)),
    ).inflate(margin / scale);
  }

  List<WorkflowNode> queryVisibleNodes(Rect worldRect) {
    return spatialIndex.query(worldRect);
  }

  bool isNodeFullyVisible(WorkflowNode node, Rect worldRect) {
    return worldRect.left <= node.rect.left &&
        worldRect.top <= node.rect.top &&
        worldRect.right >= node.rect.right &&
        worldRect.bottom >= node.rect.bottom;
  }

  List<WorkflowConnection> queryVisibleConnections(
    Rect worldRect, {
    Iterable<WorkflowNode>? visibleNodes,
  }) {
    final visibleNodeIds = (visibleNodes ?? queryVisibleNodes(worldRect))
        .map((node) => node.id)
        .toSet();
    return [
      for (final connection in connections)
        if (_isConnectionVisible(connection, worldRect, visibleNodeIds))
          connection,
    ];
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
    return spatialIndex.hitTest(canvasPoint);
  }

  WorkflowPortRef? portAtCanvasPosition(Offset canvasPoint) {
    final hitRadius = (workflowPortRadius + 8) / scale;
    final candidates = spatialIndex
        .query(Rect.fromCircle(center: canvasPoint, radius: hitRadius + 260))
        .reversed;
    for (final node in candidates) {
      for (final port in node.inputPorts) {
        final anchor = workflowPortAnchor(
          node,
          WorkflowPortDirection.input,
          port.id,
        );
        if ((canvasPoint - anchor).distance <= hitRadius) {
          return WorkflowPortRef(
            nodeId: node.id,
            portId: port.id,
            direction: WorkflowPortDirection.input,
            dataType: port.dataType,
          );
        }
      }
      for (final port in node.outputPorts) {
        final anchor = workflowPortAnchor(
          node,
          WorkflowPortDirection.output,
          port.id,
        );
        if ((canvasPoint - anchor).distance <= hitRadius) {
          return WorkflowPortRef(
            nodeId: node.id,
            portId: port.id,
            direction: WorkflowPortDirection.output,
            dataType: port.dataType,
          );
        }
      }
    }
    return null;
  }

  bool canConnectPorts(WorkflowPortRef from, WorkflowPortRef to) {
    final endpoints = _connectionEndpoints(from, to);
    if (endpoints == null) {
      return false;
    }
    final (:output, :input) = endpoints;
    return _canConnectEndpoint(output, input);
  }

  ({WorkflowPortRef output, WorkflowPortRef input})? _connectionEndpoints(
    WorkflowPortRef first,
    WorkflowPortRef second,
  ) {
    if (first.nodeId == second.nodeId || first.direction == second.direction) {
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

  bool _canConnectEndpoint(WorkflowPortRef output, WorkflowPortRef input) {
    final sourceNode = nodeById(output.nodeId);
    final targetNode = nodeById(input.nodeId);
    if (sourceNode == null ||
        targetNode == null ||
        !_nodeHasPort(sourceNode, output) ||
        !_nodeHasPort(targetNode, input)) {
      return false;
    }

    return switch (targetNode.kind) {
      WorkflowNodeKind.prompt => _canConnectToPrompt(sourceNode, output, input),
      WorkflowNodeKind.geminiPrompt || WorkflowNodeKind.generateImage =>
        _canConnectToGeneratedStillNode(sourceNode, output, input),
      WorkflowNodeKind.generateVideo => _canConnectToGeneratedVideo(
        sourceNode,
        output,
        input,
      ),
      WorkflowNodeKind.mergeVideo => _canConnectToMergeVideo(
        sourceNode,
        output,
      ),
      WorkflowNodeKind.delay ||
      WorkflowNodeKind.waitForAll => _canConnectToPassThrough(input),
      WorkflowNodeKind.download => _canConnectToDownload(sourceNode),
      WorkflowNodeKind.postFacebook ||
      WorkflowNodeKind.postYoutube ||
      WorkflowNodeKind.postTiktok ||
      WorkflowNodeKind.postInstagram => output.dataType == input.dataType,
      WorkflowNodeKind.promptList || WorkflowNodeKind.uploadMedia => false,
    };
  }

  bool _canConnectToPrompt(
    WorkflowNode sourceNode,
    WorkflowPortRef output,
    WorkflowPortRef input,
  ) {
    return _outputsPrompt(sourceNode, output) &&
        (input.portId == 'top' || input.portId == 'bottom');
  }

  bool _canConnectToGeneratedStillNode(
    WorkflowNode sourceNode,
    WorkflowPortRef output,
    WorkflowPortRef input,
  ) {
    if (input.portId == 'prompt') {
      return _outputsPrompt(sourceNode, output);
    }
    return input.portId.startsWith('image-') &&
        _outputsImage(sourceNode, output);
  }

  bool _canConnectToGeneratedVideo(
    WorkflowNode sourceNode,
    WorkflowPortRef output,
    WorkflowPortRef input,
  ) {
    if (input.portId == 'prompt') {
      return _outputsPrompt(sourceNode, output);
    }
    return (input.portId == 'start-frame' || input.portId == 'end-frame') &&
        _outputsImage(sourceNode, output);
  }

  bool _canConnectToMergeVideo(
    WorkflowNode sourceNode,
    WorkflowPortRef output,
  ) {
    return _outputsVideo(sourceNode, output);
  }

  bool _outputsPrompt(WorkflowNode sourceNode, WorkflowPortRef output) {
    return output.dataType == WorkflowDataType.text &&
        (sourceNode.kind == WorkflowNodeKind.prompt ||
            sourceNode.kind == WorkflowNodeKind.geminiPrompt ||
            _isPassThroughNode(sourceNode));
  }

  bool _outputsImage(WorkflowNode sourceNode, WorkflowPortRef output) {
    return output.dataType == WorkflowDataType.image &&
        (sourceNode.kind == WorkflowNodeKind.uploadMedia ||
            sourceNode.kind == WorkflowNodeKind.generateImage ||
            _isPassThroughNode(sourceNode));
  }

  bool _outputsVideo(WorkflowNode sourceNode, WorkflowPortRef output) {
    return output.dataType == WorkflowDataType.video &&
        (sourceNode.kind == WorkflowNodeKind.uploadMedia ||
            sourceNode.kind == WorkflowNodeKind.generateVideo ||
            sourceNode.kind == WorkflowNodeKind.mergeVideo ||
            _isPassThroughNode(sourceNode));
  }

  bool _isPassThroughNode(WorkflowNode node) {
    return node.kind == WorkflowNodeKind.delay ||
        node.kind == WorkflowNodeKind.waitForAll;
  }

  bool _canConnectToPassThrough(WorkflowPortRef input) {
    return input.portId.startsWith('input-');
  }

  bool _canConnectToDownload(WorkflowNode sourceNode) {
    return switch (sourceNode.kind) {
      WorkflowNodeKind.prompt ||
      WorkflowNodeKind.uploadMedia ||
      WorkflowNodeKind.geminiPrompt ||
      WorkflowNodeKind.generateImage ||
      WorkflowNodeKind.generateVideo ||
      WorkflowNodeKind.mergeVideo ||
      WorkflowNodeKind.delay ||
      WorkflowNodeKind.waitForAll => true,
      WorkflowNodeKind.promptList ||
      WorkflowNodeKind.download ||
      WorkflowNodeKind.postFacebook ||
      WorkflowNodeKind.postYoutube ||
      WorkflowNodeKind.postTiktok ||
      WorkflowNodeKind.postInstagram => false,
    };
  }

  bool _nodeHasPort(WorkflowNode node, WorkflowPortRef portRef) {
    final ports = portRef.isInput ? node.inputPorts : node.outputPorts;
    return ports.any((port) => port.id == portRef.portId);
  }

  bool _isConnectionVisible(
    WorkflowConnection connection,
    Rect worldRect,
    Set<String> visibleNodeIds,
  ) {
    if (visibleNodeIds.contains(connection.fromNodeId) ||
        visibleNodeIds.contains(connection.toNodeId)) {
      return true;
    }

    final fromNode = nodeById(connection.fromNodeId);
    final toNode = nodeById(connection.toNodeId);
    if (fromNode == null || toNode == null) {
      return false;
    }

    final from = workflowPortAnchor(
      fromNode,
      WorkflowPortDirection.output,
      connection.fromPortId,
    );
    final to = workflowPortAnchor(
      toNode,
      WorkflowPortDirection.input,
      connection.toPortId,
    );
    return Rect.fromPoints(from, to).inflate(180).overlaps(worldRect);
  }

  WorkflowCanvasState copyWith({
    List<WorkflowDocument>? workflows,
    String? activeWorkflowId,
    List<WorkflowNode>? nodes,
    List<WorkflowConnection>? connections,
    WorkflowSpatialIndex? spatialIndex,
    double? scale,
    Offset? viewportOffset,
    Set<String>? selectedNodeIds,
    WorkflowCanvasInteraction? interaction,
    Map<String, WorkflowNodeRunStatus>? nodeRunStatuses,
    Object? selectionRect = _unchanged,
    bool? isSpacePressed,
    bool? isRunning,
    bool? isSaving,
    bool? canUndo,
    Object? hoveredNodeId = _unchanged,
    Object? hoveredPortRef = _unchanged,
    Object? connectionDragStart = _unchanged,
    Object? connectionDragEnd = _unchanged,
    Object? lastPersistenceMessage = _unchanged,
  }) {
    return WorkflowCanvasState(
      workflows: workflows ?? this.workflows,
      activeWorkflowId: activeWorkflowId ?? this.activeWorkflowId,
      nodes: nodes ?? this.nodes,
      connections: connections ?? this.connections,
      spatialIndex:
          spatialIndex ??
          (nodes == null ? this.spatialIndex : WorkflowSpatialIndex(nodes)),
      scale: scale ?? this.scale,
      viewportOffset: viewportOffset ?? this.viewportOffset,
      selectedNodeIds: selectedNodeIds ?? this.selectedNodeIds,
      interaction: interaction ?? this.interaction,
      nodeRunStatuses: nodeRunStatuses ?? this.nodeRunStatuses,
      selectionRect: identical(selectionRect, _unchanged)
          ? this.selectionRect
          : selectionRect as Rect?,
      isSpacePressed: isSpacePressed ?? this.isSpacePressed,
      isRunning: isRunning ?? this.isRunning,
      isSaving: isSaving ?? this.isSaving,
      canUndo: canUndo ?? this.canUndo,
      hoveredNodeId: identical(hoveredNodeId, _unchanged)
          ? this.hoveredNodeId
          : hoveredNodeId as String?,
      hoveredPortRef: identical(hoveredPortRef, _unchanged)
          ? this.hoveredPortRef
          : hoveredPortRef as WorkflowPortRef?,
      connectionDragStart: identical(connectionDragStart, _unchanged)
          ? this.connectionDragStart
          : connectionDragStart as WorkflowPortRef?,
      connectionDragEnd: identical(connectionDragEnd, _unchanged)
          ? this.connectionDragEnd
          : connectionDragEnd as Offset?,
      lastPersistenceMessage: identical(lastPersistenceMessage, _unchanged)
          ? this.lastPersistenceMessage
          : lastPersistenceMessage as String?,
    );
  }

  static double clampScale(double value) {
    return math.min(maxScale, math.max(minScale, value));
  }
}

final class _WorkflowCanvasUnchanged {
  const _WorkflowCanvasUnchanged();
}
