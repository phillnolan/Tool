import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../../data/workflow_canvas_models.dart';
import '../workflow_canvas_colors.dart';
import '../workflow_canvas_layout.dart';
import '../workflow_canvas_provider.dart';
import '../workflow_canvas_state.dart';
import 'workflow_canvas_painters.dart';
import 'workflow_node_card.dart';
import 'workflow_node_edit_dialogs.dart';

enum _CanvasDragMode { none, pan, selection, nodes, connection }

const double _nodeHeaderControlHitWidth = 82;
const double _nodeBottomControlHitHeight = 76;

class WorkflowCanvasView extends ConsumerStatefulWidget {
  const WorkflowCanvasView({super.key});

  @override
  ConsumerState<WorkflowCanvasView> createState() => _WorkflowCanvasViewState();
}

class _WorkflowCanvasViewState extends ConsumerState<WorkflowCanvasView> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'Workflow canvas');
  final GlobalKey _dropTargetKey = GlobalKey(
    debugLabel: 'Workflow drop target',
  );
  final GlobalKey _canvasControlsKey = GlobalKey(
    debugLabel: 'Workflow canvas controls',
  );
  final Map<String, _CachedNodeWidget> _nodeWidgetCache = {};
  _CanvasDragMode _dragMode = _CanvasDragMode.none;
  List<_NodeWidgetSignature> _nodeLayerSignature = const [];
  Widget _nodeLayerChild = const SizedBox.shrink();
  Offset? _lastPointerLocal;
  Offset? _lastClickLocal;
  DateTime? _lastClickAt;
  String? _lastClickNodeId;
  Size _viewportSize = Size.zero;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workflowCanvasProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
        final visibleWorldRect = state.visibleWorldRect(
          _viewportSize,
          margin: 0,
        );
        final visibleNodes = state.queryVisibleNodes(visibleWorldRect);
        final visibleConnections = state.queryVisibleConnections(
          visibleWorldRect,
          visibleNodes: visibleNodes,
        );
        final isLodMode = state.scale < workflowDetailScaleThreshold;
        final (
          :paintedNodes,
          :fullDetailNodes,
          :effectNodeIds,
        ) = _nodeLayersFor(
          state,
          visibleNodes,
          visibleWorldRect,
          isLodMode: isLodMode,
        );
        final lodNodeIds = {for (final node in paintedNodes) node.id};
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          ref
              .read(workflowCanvasProvider.notifier)
              .applyInitialViewport(_viewportSize);
        });

        return DragTarget<WorkflowNodeKind>(
          key: _dropTargetKey,
          onWillAcceptWithDetails: (_) => true,
          onAcceptWithDetails: _handleNodeDropped,
          builder: (context, candidateData, rejectedData) {
            return KeyboardListener(
              focusNode: _focusNode,
              autofocus: true,
              onKeyEvent: _handleKeyEvent,
              child: MouseRegion(
                cursor: _cursorFor(state),
                onHover: _handleHover,
                onExit: (_) {
                  final notifier = ref.read(workflowCanvasProvider.notifier);
                  notifier
                    ..setHoveredNode(null)
                    ..setHoveredPort(null);
                },
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerSignal: _handlePointerSignal,
                  onPointerPanZoomUpdate: _handlePointerPanZoomUpdate,
                  onPointerDown: _handlePointerDown,
                  onPointerMove: _handlePointerMove,
                  onPointerUp: _handlePointerUp,
                  onPointerCancel: _handlePointerCancel,
                  child: ClipRect(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              isComplex: true,
                              willChange: true,
                              painter: WorkflowGridPainter(
                                scale: state.scale,
                                offset: state.viewportOffset,
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              isComplex: true,
                              willChange: true,
                              painter: WorkflowScenePainter(
                                state: state,
                                visibleNodes: paintedNodes,
                                visibleConnections: visibleConnections,
                                lodNodeIds: lodNodeIds,
                                effectNodeIds: effectNodeIds,
                              ),
                            ),
                          ),
                        ),
                        if (fullDetailNodes.isNotEmpty)
                          _cachedNodeLayer(state, fullDetailNodes),
                        if (state.selectionRect case final selectionRect?)
                          Positioned.fromRect(
                            rect: _normalizeRect(selectionRect),
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: SynthColors.cyan.withValues(
                                    alpha: 0.09,
                                  ),
                                  border: Border.all(
                                    color: SynthColors.cyan.withValues(
                                      alpha: 0.78,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (candidateData.isNotEmpty)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: SynthColors.cyan.withValues(
                                    alpha: 0.05,
                                  ),
                                  border: Border.all(
                                    color: SynthColors.cyan.withValues(
                                      alpha: 0.36,
                                    ),
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          left: 18,
                          top: 18,
                          child: _CanvasControls(
                            key: _canvasControlsKey,
                            scale: state.scale,
                            onFit: () => ref
                                .read(workflowCanvasProvider.notifier)
                                .fitWorkflow(_viewportSize),
                            onZoomIn: () => _zoomAroundViewportCenter(1.16),
                            onZoomOut: () =>
                                _zoomAroundViewportCenter(1 / 1.16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  MouseCursor _cursorFor(WorkflowCanvasState state) {
    if (state.isConnecting || state.hoveredPortRef != null) {
      return SystemMouseCursors.precise;
    }
    if (state.isPanning) {
      return SystemMouseCursors.grabbing;
    }
    if (state.isSpacePressed) {
      return SystemMouseCursors.grab;
    }
    if (state.interaction == WorkflowCanvasInteraction.draggingNodes) {
      return SystemMouseCursors.move;
    }
    return SystemMouseCursors.basic;
  }

  void _handleKeyEvent(KeyEvent event) {
    final notifier = ref.read(workflowCanvasProvider.notifier);
    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) {
        notifier.setSpacePressed(true);
      } else if (event is KeyUpEvent) {
        notifier.setSpacePressed(false);
        if (_dragMode == _CanvasDragMode.pan) {
          _finishDrag();
        }
      }
      return;
    }

    if (event is! KeyDownEvent) {
      return;
    }

    final keyboard = HardwareKeyboard.instance;
    final isModifierPressed =
        keyboard.isControlPressed || keyboard.isMetaPressed;
    if (isModifierPressed && event.logicalKey == LogicalKeyboardKey.keyZ) {
      notifier.undo();
    } else if (isModifierPressed &&
        event.logicalKey == LogicalKeyboardKey.keyA) {
      notifier.selectAll();
    } else if (event.logicalKey == LogicalKeyboardKey.delete) {
      notifier.deleteSelectedNodes();
    } else if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (keyboard.isShiftPressed) {
        unawaited(windowManager.destroy());
      } else {
        unawaited(windowManager.minimize());
      }
    } else if (isModifierPressed &&
        (event.logicalKey == LogicalKeyboardKey.equal ||
            event.logicalKey == LogicalKeyboardKey.numpadAdd)) {
      _zoomAroundViewportCenter(1.16);
    } else if (isModifierPressed &&
        (event.logicalKey == LogicalKeyboardKey.minus ||
            event.logicalKey == LogicalKeyboardKey.numpadSubtract)) {
      _zoomAroundViewportCenter(1 / 1.16);
    }
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) {
      return;
    }

    _focusNode.requestFocus();
    ref
        .read(workflowCanvasProvider.notifier)
        .zoomAt(
          event.localPosition,
          _scaleFactorForScroll(event.scrollDelta.dy),
        );
  }

  void _handlePointerPanZoomUpdate(PointerPanZoomUpdateEvent event) {
    final notifier = ref.read(workflowCanvasProvider.notifier);
    final state = ref.read(workflowCanvasProvider);

    if ((event.scale - 1).abs() > 0.01) {
      notifier.zoomAt(event.localPosition, event.scale);
      return;
    }

    if (state.isSpacePressed) {
      notifier.panBy(event.panDelta);
      return;
    }

    if (event.panDelta.dy.abs() > 0.1) {
      notifier.zoomAt(
        event.localPosition,
        _scaleFactorForScroll(event.panDelta.dy),
      );
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    _focusNode.requestFocus();
    if (_isCanvasControlPointer(event.position)) {
      _dragMode = _CanvasDragMode.none;
      _lastPointerLocal = null;
      _clearNodeClick();
      return;
    }

    _lastPointerLocal = event.localPosition;
    final state = ref.read(workflowCanvasProvider);
    final notifier = ref.read(workflowCanvasProvider.notifier);
    final isPanButton = _hasButton(event.buttons, kMiddleMouseButton);
    if (state.isSpacePressed || isPanButton) {
      _dragMode = _CanvasDragMode.pan;
      notifier.beginPan();
      return;
    }

    if (!_hasButton(event.buttons, kPrimaryMouseButton)) {
      return;
    }

    final canvasPoint = state.screenToCanvas(event.localPosition);
    final portRef = state.portAtCanvasPosition(canvasPoint);
    if (portRef != null) {
      _dragMode = _CanvasDragMode.connection;
      notifier.beginConnectionDrag(portRef, event.localPosition);
      return;
    }

    final node = state.nodeAtCanvasPosition(canvasPoint);
    final additive = _isSelectionModifierPressed();
    if (node != null) {
      if (_isNodeControlPointer(node, canvasPoint)) {
        _dragMode = _CanvasDragMode.none;
        _lastPointerLocal = null;
        _clearNodeClick();
        return;
      }
      if (_isNodeDoubleClick(node.id, event.localPosition)) {
        _dragMode = _CanvasDragMode.none;
        _lastPointerLocal = null;
        unawaited(_handleNodeDoubleClick(node));
        return;
      }
      _rememberNodeClick(node.id, event.localPosition);

      final wasSelected = state.selectedNodeIds.contains(node.id);
      if (_isCopyModifierPressed() && wasSelected) {
        notifier.copySelectedNodesForDrag();
        _dragMode = _CanvasDragMode.nodes;
        notifier.beginNodeDrag();
        return;
      }

      if (!additive && wasSelected) {
        notifier.bringNodeToFront(node.id);
        _dragMode = _CanvasDragMode.nodes;
        notifier.beginNodeDrag();
        return;
      }

      notifier.selectNode(node.id, additive: additive, toggle: additive);
      if (additive && wasSelected) {
        _dragMode = _CanvasDragMode.none;
        return;
      }
      _dragMode = _CanvasDragMode.nodes;
      notifier.beginNodeDrag();
      return;
    }

    _clearNodeClick();
    _dragMode = _CanvasDragMode.selection;
    notifier.beginSelection(event.localPosition, additive: additive);
  }

  void _handlePointerMove(PointerMoveEvent event) {
    final lastPointer = _lastPointerLocal;
    if (lastPointer == null) {
      _handleHover(event);
      return;
    }

    final notifier = ref.read(workflowCanvasProvider.notifier);
    final delta = event.localPosition - lastPointer;

    switch (_dragMode) {
      case _CanvasDragMode.pan:
        notifier.panBy(delta);
      case _CanvasDragMode.selection:
        notifier.updateSelection(event.localPosition);
      case _CanvasDragMode.nodes:
        notifier.moveSelectedNodes(delta);
      case _CanvasDragMode.connection:
        notifier.updateConnectionDrag(event.localPosition);
        _handleHover(event);
      case _CanvasDragMode.none:
        _handleHover(event);
    }

    _lastPointerLocal = event.localPosition;
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (_dragMode == _CanvasDragMode.connection) {
      final state = ref.read(workflowCanvasProvider);
      final targetPort = state.portAtCanvasPosition(
        state.screenToCanvas(event.localPosition),
      );
      ref.read(workflowCanvasProvider.notifier).endConnectionDrag(targetPort);
      _dragMode = _CanvasDragMode.none;
      _lastPointerLocal = null;
      _handleHover(event);
      return;
    }
    _finishDrag();
    _handleHover(event);
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    _finishDrag();
  }

  void _finishDrag() {
    final notifier = ref.read(workflowCanvasProvider.notifier);
    switch (_dragMode) {
      case _CanvasDragMode.pan:
        notifier.endPan();
      case _CanvasDragMode.selection:
        notifier.endSelection();
      case _CanvasDragMode.nodes:
        notifier.endNodeDrag();
      case _CanvasDragMode.connection:
        notifier.endConnectionDrag(null);
      case _CanvasDragMode.none:
        break;
    }
    _dragMode = _CanvasDragMode.none;
    _lastPointerLocal = null;
  }

  void _handleHover(PointerEvent event) {
    if (_dragMode != _CanvasDragMode.none &&
        _dragMode != _CanvasDragMode.connection) {
      return;
    }

    final state = ref.read(workflowCanvasProvider);
    final canvasPoint = state.screenToCanvas(event.localPosition);
    final port = state.portAtCanvasPosition(canvasPoint);
    final node = state.nodeAtCanvasPosition(canvasPoint);
    final notifier = ref.read(workflowCanvasProvider.notifier);
    notifier
      ..setHoveredPort(port)
      ..setHoveredNode(node?.id);
  }

  bool _hasButton(int buttons, int button) {
    return buttons & button != 0;
  }

  bool _isCanvasControlPointer(Offset globalPosition) {
    final renderObject = _canvasControlsKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) {
      return false;
    }

    final localPosition = renderObject.globalToLocal(globalPosition);
    return (Offset.zero & renderObject.size).contains(localPosition);
  }

  bool _isSelectionModifierPressed() {
    final keyboard = HardwareKeyboard.instance;
    return keyboard.isShiftPressed ||
        keyboard.isControlPressed ||
        keyboard.isMetaPressed;
  }

  bool _isCopyModifierPressed() {
    final keyboard = HardwareKeyboard.instance;
    return keyboard.isControlPressed || keyboard.isMetaPressed;
  }

  bool _isNodeControlPointer(WorkflowNode node, Offset canvasPoint) {
    final localPoint = canvasPoint - node.position;
    if (localPoint.dx < 0 ||
        localPoint.dy < 0 ||
        localPoint.dx > node.size.width ||
        localPoint.dy > node.size.height) {
      return false;
    }

    final isHeaderControl =
        _isCollapsibleNode(node.kind) &&
        localPoint.dy <= workflowNodeHeaderHeight &&
        localPoint.dx >= node.size.width - _nodeHeaderControlHitWidth;
    final isBottomControl =
        _hasNodeOptions(node.kind) &&
        localPoint.dy >= node.size.height - _nodeBottomControlHitHeight;
    return isHeaderControl || isBottomControl;
  }

  bool _isCollapsibleNode(WorkflowNodeKind kind) {
    return kind == WorkflowNodeKind.prompt ||
        kind == WorkflowNodeKind.uploadMedia;
  }

  bool _hasNodeOptions(WorkflowNodeKind kind) {
    return switch (kind) {
      WorkflowNodeKind.geminiPrompt ||
      WorkflowNodeKind.generateImage ||
      WorkflowNodeKind.generateVideo ||
      WorkflowNodeKind.delay => true,
      _ => false,
    };
  }

  bool _isNodeDoubleClick(String nodeId, Offset localPosition) {
    final lastClickAt = _lastClickAt;
    final lastClickLocal = _lastClickLocal;
    final isSameNode = _lastClickNodeId == nodeId;
    if (lastClickAt == null || lastClickLocal == null || !isSameNode) {
      return false;
    }

    final elapsed = DateTime.now().difference(lastClickAt);
    return elapsed <= const Duration(milliseconds: 360) &&
        (localPosition - lastClickLocal).distance <= 8;
  }

  void _rememberNodeClick(String nodeId, Offset localPosition) {
    _lastClickNodeId = nodeId;
    _lastClickAt = DateTime.now();
    _lastClickLocal = localPosition;
  }

  void _clearNodeClick() {
    _lastClickNodeId = null;
    _lastClickAt = null;
    _lastClickLocal = null;
  }

  Future<void> _handleNodeDoubleClick(WorkflowNode node) async {
    _clearNodeClick();
    final notifier = ref.read(workflowCanvasProvider.notifier);
    notifier.bringNodeToFront(node.id);
    switch (node.kind) {
      case WorkflowNodeKind.prompt:
        if (node.data.text.trim().isNotEmpty) {
          return;
        }
        final text = await showWorkflowTextDialog(
          context: context,
          title: 'Edit prompt',
          label: 'Prompt text',
          initialValue: _editableTextFor(node),
        );
        if (!mounted || text == null) {
          return;
        }
        notifier.updatePromptText(node.id, text);
      case WorkflowNodeKind.uploadMedia:
        await notifier.pickMediaForNode(node.id);
      case WorkflowNodeKind.geminiPrompt:
        final data = await showWorkflowGenerationDialog(
          context: context,
          title: 'Generated Prompt',
          initialData: node.data,
          includeDuration: false,
        );
        if (!mounted || data == null) {
          return;
        }
        notifier.updateNodeSettings(node.id, data);
      case WorkflowNodeKind.generateImage:
        final data = await showWorkflowGenerationDialog(
          context: context,
          title: 'Generated Image',
          initialData: node.data,
          includeDuration: false,
        );
        if (!mounted || data == null) {
          return;
        }
        notifier.updateNodeSettings(node.id, data);
      case WorkflowNodeKind.generateVideo:
        final data = await showWorkflowGenerationDialog(
          context: context,
          title: 'Generated Video',
          initialData: node.data,
          includeDuration: true,
        );
        if (!mounted || data == null) {
          return;
        }
        notifier.updateNodeSettings(node.id, data);
      case WorkflowNodeKind.delay:
        final seconds = await showWorkflowIntegerDialog(
          context: context,
          title: 'Delay',
          label: 'Seconds',
          initialValue: node.data.delaySeconds,
        );
        if (!mounted || seconds == null) {
          return;
        }
        notifier.updateDelaySeconds(node.id, seconds);
      case WorkflowNodeKind.download:
        final path = await showWorkflowTextDialog(
          context: context,
          title: 'Download',
          label: 'Local path',
          initialValue: node.data.downloadPath,
          maxLines: 1,
        );
        if (!mounted || path == null) {
          return;
        }
        notifier.updateDownloadPath(node.id, path);
      case WorkflowNodeKind.promptList ||
          WorkflowNodeKind.mergeVideo ||
          WorkflowNodeKind.waitForAll ||
          WorkflowNodeKind.postFacebook ||
          WorkflowNodeKind.postYoutube ||
          WorkflowNodeKind.postTiktok ||
          WorkflowNodeKind.postInstagram:
        break;
    }
  }

  String _editableTextFor(WorkflowNode node) {
    if (node.data.text.trim().isNotEmpty) {
      return node.data.text;
    }
    return node.bodyLines.join('\n');
  }

  void _handleNodeOptionSelected(
    WorkflowNode node,
    String optionId,
    String value,
  ) {
    final notifier = ref.read(workflowCanvasProvider.notifier);
    switch (optionId) {
      case 'model':
        notifier.updateNodeSettings(node.id, node.data.copyWith(model: value));
      case 'aspectRatio':
        notifier.updateNodeSettings(
          node.id,
          node.data.copyWith(aspectRatio: value),
        );
      case 'quality':
        notifier.updateNodeSettings(
          node.id,
          node.data.copyWith(quality: value),
        );
      case 'count':
        final count = _intOptionValue(value);
        if (count != null) {
          notifier.updateNodeSettings(
            node.id,
            node.data.copyWith(count: count),
          );
        }
      case 'durationSeconds':
        final seconds = _intOptionValue(value);
        if (seconds != null) {
          notifier.updateNodeSettings(
            node.id,
            node.data.copyWith(durationSeconds: seconds),
          );
        }
      case 'delaySeconds':
        final seconds = _intOptionValue(value);
        if (seconds != null) {
          notifier.updateDelaySeconds(node.id, seconds);
        }
    }
    notifier.bringNodeToFront(node.id);
    _focusNode.requestFocus();
  }

  void _handleToggleNodeCollapsed(WorkflowNode node) {
    final notifier = ref.read(workflowCanvasProvider.notifier);
    notifier
      ..toggleNodeCollapsed(node.id)
      ..bringNodeToFront(node.id);
    _focusNode.requestFocus();
  }

  Widget _cachedNodeLayer(WorkflowCanvasState state, List<WorkflowNode> nodes) {
    final worldBounds = _nodeLayerBounds(nodes);
    final layerOrigin = worldBounds.topLeft;
    final nextSignature = [
      for (final node in nodes)
        _NodeWidgetSignature.from(state, node, layerOrigin),
    ];
    if (!_listEquals(_nodeLayerSignature, nextSignature)) {
      final activeNodeIds = <String>{};
      final nodeWidgets = <Widget>[];
      for (var index = 0; index < nodes.length; index++) {
        final node = nodes[index];
        final signature = nextSignature[index];
        activeNodeIds.add(node.id);

        final cachedWidget = _nodeWidgetCache[node.id];
        if (cachedWidget == null || cachedWidget.signature != signature) {
          _nodeWidgetCache[node.id] = _CachedNodeWidget(
            signature: signature,
            widget: _WorldNodeOverlay(
              key: ValueKey('node-overlay-${node.id}'),
              node: node,
              isSelected: signature.isSelected,
              isHovered: signature.isHovered,
              runStatus: signature.runStatus,
              hoveredPortRef: signature.hoveredPortRef,
              connectionStart: signature.connectionStart,
              compatiblePortIds: signature.compatiblePortIds,
              relativePosition: signature.relativePosition,
              onOptionSelected: _handleNodeOptionSelected,
              onToggleCollapsed: _handleToggleNodeCollapsed,
            ),
          );
        }
        nodeWidgets.add(_nodeWidgetCache[node.id]!.widget);
      }

      _nodeWidgetCache.removeWhere(
        (nodeId, _) => !activeNodeIds.contains(nodeId),
      );
      _nodeLayerSignature = List.unmodifiable(nextSignature);
      _nodeLayerChild = RepaintBoundary(
        child: Stack(clipBehavior: Clip.none, children: nodeWidgets),
      );
    }

    return _ScaledWorldNodeLayer(
      worldBounds: worldBounds,
      viewportOffset: state.viewportOffset,
      scale: state.scale,
      child: _nodeLayerChild,
    );
  }

  bool _listEquals<T>(List<T> first, List<T> second) {
    if (first.length != second.length) {
      return false;
    }
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) {
        return false;
      }
    }
    return true;
  }

  double _scaleFactorForScroll(double scrollDeltaY) {
    return math.exp(-scrollDeltaY * 0.0015).clamp(0.78, 1.28);
  }

  void _zoomAroundViewportCenter(double scaleFactor) {
    ref
        .read(workflowCanvasProvider.notifier)
        .zoomAt(
          Offset(_viewportSize.width / 2, _viewportSize.height / 2),
          scaleFactor,
        );
  }

  void _handleNodeDropped(DragTargetDetails<WorkflowNodeKind> details) {
    final renderBox =
        _dropTargetKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }
    _focusNode.requestFocus();
    final localPosition = renderBox.globalToLocal(details.offset);
    final canvasPosition = ref
        .read(workflowCanvasProvider)
        .screenToCanvas(localPosition);
    ref
        .read(workflowCanvasProvider.notifier)
        .addNodeAt(details.data, canvasPosition);
  }

  Rect _normalizeRect(Rect rect) {
    return Rect.fromLTRB(
      math.min(rect.left, rect.right),
      math.min(rect.top, rect.bottom),
      math.max(rect.left, rect.right),
      math.max(rect.top, rect.bottom),
    );
  }
}

({
  List<WorkflowNode> paintedNodes,
  List<WorkflowNode> fullDetailNodes,
  Set<String> effectNodeIds,
})
_nodeLayersFor(
  WorkflowCanvasState state,
  List<WorkflowNode> visibleNodes,
  Rect visibleWorldRect, {
  required bool isLodMode,
}) {
  if (isLodMode) {
    return (
      paintedNodes: visibleNodes,
      fullDetailNodes: const [],
      effectNodeIds: {for (final node in visibleNodes) node.id},
    );
  }

  final paintedNodes = <WorkflowNode>[];
  final fullDetailNodes = <WorkflowNode>[];
  final overlapTracker = _NodeOverlapTracker();
  for (final node in visibleNodes.reversed) {
    final isFullyVisible = state.isNodeFullyVisible(node, visibleWorldRect);
    final isOccluded = isFullyVisible && overlapTracker.overlaps(node.rect);
    if (isFullyVisible && !isOccluded) {
      fullDetailNodes.add(node);
    } else {
      paintedNodes.add(node);
    }
    overlapTracker.add(node.rect);
  }
  final orderedPaintedNodes = paintedNodes.reversed.toList(growable: false);
  return (
    paintedNodes: orderedPaintedNodes,
    fullDetailNodes: fullDetailNodes.reversed.toList(growable: false),
    effectNodeIds: {for (final node in orderedPaintedNodes) node.id},
  );
}

Rect _nodeLayerBounds(List<WorkflowNode> nodes) {
  var bounds = nodes.first.rect;
  for (final node in nodes.skip(1)) {
    bounds = bounds.expandToInclude(node.rect);
  }
  return bounds;
}

final class _NodeOverlapTracker {
  final Map<_OverlapCellKey, List<Rect>> _cells = {};

  bool overlaps(Rect rect) {
    final candidates = <Rect>{};
    for (final key in _cellKeysFor(rect)) {
      final cellRects = _cells[key];
      if (cellRects != null) {
        candidates.addAll(cellRects);
      }
    }

    for (final candidate in candidates) {
      if (_hasMeaningfulOverlap(rect, candidate)) {
        return true;
      }
    }
    return false;
  }

  void add(Rect rect) {
    for (final key in _cellKeysFor(rect)) {
      (_cells[key] ??= <Rect>[]).add(rect);
    }
  }

  Iterable<_OverlapCellKey> _cellKeysFor(Rect rect) sync* {
    const cellSize = 360.0;
    final left = (rect.left / cellSize).floor();
    final right = (math.max(rect.left, rect.right - 0.01) / cellSize).floor();
    final top = (rect.top / cellSize).floor();
    final bottom = (math.max(rect.top, rect.bottom - 0.01) / cellSize).floor();

    for (var x = left; x <= right; x++) {
      for (var y = top; y <= bottom; y++) {
        yield _OverlapCellKey(x, y);
      }
    }
  }
}

final class _OverlapCellKey {
  const _OverlapCellKey(this.x, this.y);

  final int x;
  final int y;

  @override
  bool operator ==(Object other) {
    return other is _OverlapCellKey && other.x == x && other.y == y;
  }

  @override
  int get hashCode => Object.hash(x, y);
}

bool _hasMeaningfulOverlap(Rect lowerRect, Rect upperRect) {
  if (!lowerRect.overlaps(upperRect)) {
    return false;
  }

  const minOverlapExtent = 18.0;
  const minCoveredAreaRatio = 0.015;
  final overlap = lowerRect.intersect(upperRect);
  final overlapArea = overlap.width * overlap.height;
  final lowerArea = lowerRect.width * lowerRect.height;
  return overlap.width >= minOverlapExtent &&
      overlap.height >= minOverlapExtent &&
      overlapArea / lowerArea >= minCoveredAreaRatio;
}

final class _CachedNodeWidget {
  const _CachedNodeWidget({required this.signature, required this.widget});

  final _NodeWidgetSignature signature;
  final Widget widget;
}

final class _NodeWidgetSignature {
  const _NodeWidgetSignature({
    required this.node,
    required this.isSelected,
    required this.isHovered,
    required this.runStatus,
    required this.hoveredPortRef,
    required this.connectionStart,
    required this.compatiblePortIds,
    required this.relativePosition,
  });

  factory _NodeWidgetSignature.from(
    WorkflowCanvasState state,
    WorkflowNode node,
    Offset layerOrigin,
  ) {
    return _NodeWidgetSignature(
      node: node,
      isSelected: state.selectedNodeIds.contains(node.id),
      isHovered: state.hoveredNodeId == node.id,
      runStatus: state.nodeRunStatuses[node.id] ?? WorkflowNodeRunStatus.idle,
      hoveredPortRef: _nodeScopedPortRef(state.hoveredPortRef, node.id),
      connectionStart: _nodeRelevantConnectionStart(
        state,
        state.connectionDragStart,
        node,
      ),
      compatiblePortIds: _compatiblePortIds(state, node),
      relativePosition: node.position - layerOrigin,
    );
  }

  final WorkflowNode node;
  final bool isSelected;
  final bool isHovered;
  final WorkflowNodeRunStatus runStatus;
  final WorkflowPortRef? hoveredPortRef;
  final WorkflowPortRef? connectionStart;
  final Set<String> compatiblePortIds;
  final Offset relativePosition;

  @override
  bool operator ==(Object other) {
    return other is _NodeWidgetSignature &&
        other.node == node &&
        other.isSelected == isSelected &&
        other.isHovered == isHovered &&
        other.runStatus == runStatus &&
        _samePortRef(other.hoveredPortRef, hoveredPortRef) &&
        _samePortRef(other.connectionStart, connectionStart) &&
        _setEquals(other.compatiblePortIds, compatiblePortIds) &&
        other.relativePosition == relativePosition;
  }

  @override
  int get hashCode => Object.hash(
    node,
    isSelected,
    isHovered,
    runStatus,
    _portRefHash(hoveredPortRef),
    _portRefHash(connectionStart),
    Object.hashAllUnordered(compatiblePortIds),
    relativePosition,
  );
}

class _ScaledWorldNodeLayer extends StatelessWidget {
  const _ScaledWorldNodeLayer({
    required this.worldBounds,
    required this.viewportOffset,
    required this.scale,
    required this.child,
  });

  final Rect worldBounds;
  final Offset viewportOffset;
  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screenTopLeft = viewportOffset + worldBounds.topLeft * scale;
    return Positioned(
      left: screenTopLeft.dx,
      top: screenTopLeft.dy,
      width: worldBounds.width * scale,
      height: worldBounds.height * scale,
      child: RepaintBoundary(
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: worldBounds.width,
            height: worldBounds.height,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _WorldNodeOverlay extends StatelessWidget {
  const _WorldNodeOverlay({
    super.key,
    required this.node,
    required this.isSelected,
    required this.isHovered,
    required this.runStatus,
    this.hoveredPortRef,
    this.connectionStart,
    required this.compatiblePortIds,
    required this.relativePosition,
    this.onOptionSelected,
    this.onToggleCollapsed,
  });

  final WorkflowNode node;
  final bool isSelected;
  final bool isHovered;
  final WorkflowNodeRunStatus runStatus;
  final WorkflowPortRef? hoveredPortRef;
  final WorkflowPortRef? connectionStart;
  final Set<String> compatiblePortIds;
  final Offset relativePosition;
  final WorkflowNodeOptionSelected? onOptionSelected;
  final WorkflowNodeAction? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: relativePosition.dx,
      top: relativePosition.dy,
      width: node.size.width,
      height: node.size.height,
      child: RepaintBoundary(
        child: WorkflowNodeCard(
          node: node,
          isSelected: isSelected,
          isHovered: isHovered,
          runStatus: runStatus,
          hoveredPortRef: hoveredPortRef,
          connectionStart: connectionStart,
          compatiblePortIds: compatiblePortIds,
          onOptionSelected: onOptionSelected,
          onToggleCollapsed: onToggleCollapsed,
        ),
      ),
    );
  }
}

int? _intOptionValue(String value) {
  final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
  if (digitsOnly.isEmpty) {
    return null;
  }
  return int.tryParse(digitsOnly);
}

WorkflowPortRef? _nodeScopedPortRef(WorkflowPortRef? portRef, String nodeId) {
  if (portRef == null || portRef.nodeId != nodeId) {
    return null;
  }
  return portRef;
}

WorkflowPortRef? _nodeRelevantConnectionStart(
  WorkflowCanvasState state,
  WorkflowPortRef? start,
  WorkflowNode node,
) {
  if (start == null) {
    return null;
  }
  if (start.nodeId == node.id) {
    return start;
  }
  final targetPorts = start.isOutput ? node.inputPorts : node.outputPorts;
  for (final port in targetPorts) {
    final candidate = WorkflowPortRef(
      nodeId: node.id,
      portId: port.id,
      direction: port.direction,
      dataType: port.dataType,
    );
    if (state.canConnectPorts(start, candidate)) {
      return start;
    }
  }
  return null;
}

Set<String> _compatiblePortIds(WorkflowCanvasState state, WorkflowNode node) {
  final start = state.connectionDragStart;
  if (start == null) {
    return const {};
  }

  final targetPorts = start.isOutput ? node.inputPorts : node.outputPorts;
  return {
    for (final port in targetPorts)
      if (state.canConnectPorts(
        start,
        WorkflowPortRef(
          nodeId: node.id,
          portId: port.id,
          direction: port.direction,
          dataType: port.dataType,
        ),
      ))
        port.id,
  };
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

int _portRefHash(WorkflowPortRef? portRef) {
  if (portRef == null) {
    return 0;
  }
  return Object.hash(
    portRef.nodeId,
    portRef.portId,
    portRef.direction,
    portRef.dataType,
  );
}

bool _setEquals<T>(Set<T> first, Set<T> second) {
  if (first.length != second.length) {
    return false;
  }
  return first.containsAll(second);
}

class _CanvasControls extends StatelessWidget {
  const _CanvasControls({
    super.key,
    required this.scale,
    required this.onFit,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final double scale;
  final VoidCallback onFit;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SynthColors.surface.withValues(alpha: 0.9),
        border: Border.all(color: SynthColors.border.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CanvasIconButton(
            icon: Icons.remove_rounded,
            tooltip: 'Zoom out',
            onPressed: onZoomOut,
          ),
          SizedBox(
            width: 58,
            child: Center(
              child: Text(
                '${(scale * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          _CanvasIconButton(
            icon: Icons.add_rounded,
            tooltip: 'Zoom in',
            onPressed: onZoomIn,
          ),
          Container(
            width: 1,
            height: 22,
            color: SynthColors.border.withValues(alpha: 0.45),
          ),
          _CanvasIconButton(
            icon: Icons.center_focus_strong_rounded,
            tooltip: 'Fit workflow',
            onPressed: onFit,
          ),
        ],
      ),
    );
  }
}

class _CanvasIconButton extends StatelessWidget {
  const _CanvasIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      iconSize: 18,
      color: Colors.white.withValues(alpha: 0.82),
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}
