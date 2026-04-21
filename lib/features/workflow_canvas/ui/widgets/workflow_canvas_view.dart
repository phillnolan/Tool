import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../workflow_canvas_colors.dart';
import '../workflow_canvas_layout.dart';
import '../workflow_canvas_provider.dart';
import '../workflow_canvas_state.dart';
import 'workflow_canvas_painters.dart';
import 'workflow_node_card.dart';

enum _CanvasDragMode { none, pan, selection, nodes }

class WorkflowCanvasView extends ConsumerStatefulWidget {
  const WorkflowCanvasView({super.key});

  @override
  ConsumerState<WorkflowCanvasView> createState() => _WorkflowCanvasViewState();
}

class _WorkflowCanvasViewState extends ConsumerState<WorkflowCanvasView> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'Workflow canvas');
  _CanvasDragMode _dragMode = _CanvasDragMode.none;
  Offset? _lastPointerLocal;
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
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          ref
              .read(workflowCanvasProvider.notifier)
              .applyInitialViewport(_viewportSize);
        });

        return KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: MouseRegion(
            cursor: _cursorFor(state),
            onHover: _handleHover,
            onExit: (_) =>
                ref.read(workflowCanvasProvider.notifier).setHoveredNode(null),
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
                      child: CustomPaint(
                        painter: WorkflowGridPainter(
                          scale: state.scale,
                          offset: state.viewportOffset,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: WorkflowConnectionPainter(state: state),
                      ),
                    ),
                    Transform(
                      transform: Matrix4.identity()
                        ..translateByDouble(
                          state.viewportOffset.dx,
                          state.viewportOffset.dy,
                          0,
                          1,
                        )
                        ..scaleByDouble(state.scale, state.scale, 1, 1),
                      child: SizedBox(
                        width: workflowCanvasExtent.width,
                        height: workflowCanvasExtent.height,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final node in state.nodes)
                              Positioned(
                                left: node.position.dx,
                                top: node.position.dy,
                                width: node.size.width,
                                height: node.size.height,
                                child: WorkflowNodeCard(
                                  node: node,
                                  isSelected: state.selectedNodeIds.contains(
                                    node.id,
                                  ),
                                  isHovered: state.hoveredNodeId == node.id,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (state.selectionRect case final selectionRect?)
                      Positioned.fromRect(
                        rect: _normalizeRect(selectionRect),
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: SynthColors.cyan.withValues(alpha: 0.09),
                              border: Border.all(
                                color: SynthColors.cyan.withValues(alpha: 0.78),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 18,
                      top: 18,
                      child: _CanvasControls(
                        scale: state.scale,
                        onFit: () => ref
                            .read(workflowCanvasProvider.notifier)
                            .fitWorkflow(_viewportSize),
                        onZoomIn: () => _zoomAroundViewportCenter(1.16),
                        onZoomOut: () => _zoomAroundViewportCenter(1 / 1.16),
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
  }

  MouseCursor _cursorFor(WorkflowCanvasState state) {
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
    if (isModifierPressed && event.logicalKey == LogicalKeyboardKey.keyA) {
      notifier.selectAll();
    } else if (event.logicalKey == LogicalKeyboardKey.escape) {
      notifier.clearSelection();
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

    final node = state.nodeAtCanvasPosition(
      state.screenToCanvas(event.localPosition),
    );
    final additive = _isSelectionModifierPressed();
    if (node != null) {
      final wasSelected = state.selectedNodeIds.contains(node.id);
      notifier.selectNode(node.id, additive: additive, toggle: additive);
      if (additive && wasSelected) {
        _dragMode = _CanvasDragMode.none;
        return;
      }
      _dragMode = _CanvasDragMode.nodes;
      notifier.beginNodeDrag();
      return;
    }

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
      case _CanvasDragMode.none:
        _handleHover(event);
    }

    _lastPointerLocal = event.localPosition;
  }

  void _handlePointerUp(PointerUpEvent event) {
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
      case _CanvasDragMode.none:
        break;
    }
    _dragMode = _CanvasDragMode.none;
    _lastPointerLocal = null;
  }

  void _handleHover(PointerEvent event) {
    if (_dragMode != _CanvasDragMode.none) {
      return;
    }

    final state = ref.read(workflowCanvasProvider);
    final node = state.nodeAtCanvasPosition(
      state.screenToCanvas(event.localPosition),
    );
    ref.read(workflowCanvasProvider.notifier).setHoveredNode(node?.id);
  }

  bool _hasButton(int buttons, int button) {
    return buttons & button != 0;
  }

  bool _isSelectionModifierPressed() {
    final keyboard = HardwareKeyboard.instance;
    return keyboard.isShiftPressed ||
        keyboard.isControlPressed ||
        keyboard.isMetaPressed;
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

  Rect _normalizeRect(Rect rect) {
    return Rect.fromLTRB(
      math.min(rect.left, rect.right),
      math.min(rect.top, rect.bottom),
      math.max(rect.left, rect.right),
      math.max(rect.top, rect.bottom),
    );
  }
}

class _CanvasControls extends StatelessWidget {
  const _CanvasControls({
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
