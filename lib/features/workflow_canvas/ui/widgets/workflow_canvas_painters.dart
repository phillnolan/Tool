import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/workflow_canvas_models.dart';
import '../workflow_canvas_colors.dart';
import '../workflow_canvas_layout.dart';
import '../workflow_canvas_state.dart';

class WorkflowGridPainter extends CustomPainter {
  const WorkflowGridPainter({required this.scale, required this.offset});

  final double scale;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = SynthColors.canvas);

    final step = _visibleGridStep(scale);
    final minorPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    final majorPaint = Paint()
      ..color = SynthColors.border.withValues(alpha: 0.18)
      ..strokeWidth = 1;

    final startX = _firstLine(offset.dx, step);
    final startY = _firstLine(offset.dy, step);
    var column = 0;
    for (var x = startX; x <= size.width; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        column % 5 == 0 ? majorPaint : minorPaint,
      );
      column++;
    }

    var row = 0;
    for (var y = startY; y <= size.height; y += step) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        row % 5 == 0 ? majorPaint : minorPaint,
      );
      row++;
    }
  }

  double _visibleGridStep(double scale) {
    var step = 32 * scale;
    while (step < 18) {
      step *= 2;
    }
    while (step > 72) {
      step /= 2;
    }
    return step;
  }

  double _firstLine(double translatedOrigin, double step) {
    final remainder = translatedOrigin % step;
    return remainder < 0 ? remainder + step : remainder;
  }

  @override
  bool shouldRepaint(covariant WorkflowGridPainter oldDelegate) {
    return oldDelegate.scale != scale || oldDelegate.offset != offset;
  }
}

class WorkflowScenePainter extends CustomPainter {
  const WorkflowScenePainter({
    required this.state,
    required this.visibleNodes,
    required this.visibleConnections,
    this.lodNodeIds = const {},
    this.effectNodeIds = const {},
  });

  final WorkflowCanvasState state;
  final List<WorkflowNode> visibleNodes;
  final List<WorkflowConnection> visibleConnections;
  final Set<String> lodNodeIds;
  final Set<String> effectNodeIds;

  @override
  void paint(Canvas canvas, Size size) {
    for (final connection in visibleConnections) {
      _paintConnection(canvas, connection);
    }

    for (final node in visibleNodes) {
      _paintNode(
        canvas,
        node,
        forceLod: lodNodeIds.contains(node.id),
        showEffect: effectNodeIds.contains(node.id),
      );
    }

    _paintConnectionDraft(canvas);
  }

  void _paintConnection(Canvas canvas, WorkflowConnection connection) {
    final fromNode = state.nodeById(connection.fromNodeId);
    final toNode = state.nodeById(connection.toNodeId);
    if (fromNode == null || toNode == null) {
      return;
    }

    final from = state.canvasToScreen(
      workflowPortAnchor(
        fromNode,
        WorkflowPortDirection.output,
        connection.fromPortId,
      ),
    );
    final to = state.canvasToScreen(
      workflowPortAnchor(
        toNode,
        WorkflowPortDirection.input,
        connection.toPortId,
      ),
    );
    final color = workflowDataTypeColor(connection.dataType);
    final linePaint = Paint()
      ..color = color.withValues(
        alpha: state.scale < workflowDetailScaleThreshold ? 0.62 : 0.9,
      )
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.2, 2.4 * state.scale);

    if (state.scale < workflowDetailScaleThreshold) {
      canvas.drawLine(from, to, linePaint);
      return;
    }

    final path = _connectionPath(from, to);
    if (state.scale >= workflowDetailScaleThreshold) {
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(4, 6 * state.scale);
      canvas.drawPath(path, glowPaint);
    }
    canvas.drawPath(path, linePaint);
  }

  void _paintNode(
    Canvas canvas,
    WorkflowNode node, {
    required bool forceLod,
    required bool showEffect,
  }) {
    final palette = workflowNodePalette(node.kind);
    final topLeft = state.canvasToScreen(node.position);
    final size = Size(
      node.size.width * state.scale,
      node.size.height * state.scale,
    );
    final rect = topLeft & size;
    if (rect.width <= 1 || rect.height <= 1) {
      return;
    }

    final isSelected = state.selectedNodeIds.contains(node.id);
    final isHovered = state.hoveredNodeId == node.id;
    if (showEffect) {
      _paintOccludedNode(
        canvas,
        node,
        palette,
        rect,
        isSelected: isSelected,
        isHovered: isHovered,
      );
      return;
    }

    final showDetails =
        !forceLod && state.scale >= workflowDetailScaleThreshold;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(workflowNodeCornerRadius * state.scale),
    );

    if ((isSelected || isHovered) && showDetails) {
      canvas.drawRRect(
        rrect.inflate(isSelected ? 3 : 1.5),
        Paint()
          ..color = palette.stroke.withValues(alpha: isSelected ? 0.18 : 0.1)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1C1A30));

    final headerHeight = math.max(5.0, workflowNodeHeaderHeight * state.scale);
    final headerRect = Rect.fromLTWH(
      rect.left,
      rect.top,
      rect.width,
      math.min(headerHeight, rect.height),
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        headerRect,
        topLeft: Radius.circular(workflowNodeCornerRadius * state.scale),
        topRight: Radius.circular(workflowNodeCornerRadius * state.scale),
      ),
      Paint()..color = palette.header,
    );

    final borderColor = isSelected
        ? palette.stroke
        : isHovered
        ? palette.stroke.withValues(alpha: 0.72)
        : SynthColors.border.withValues(alpha: 0.46);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? math.max(1.6, 2 * state.scale) : 1,
    );

    _paintRunStatus(canvas, node, rect, showDetails: showDetails);

    if (state.scale < workflowDetailScaleThreshold) {
      return;
    }

    if (!showDetails) {
      _paintPorts(canvas, node, showLabels: false);
      return;
    }

    _paintNodeHeader(canvas, node, palette, rect);
    _paintPorts(canvas, node, showLabels: true);
    _paintNodeBody(canvas, node, palette, rect);
  }

  void _paintOccludedNode(
    Canvas canvas,
    WorkflowNode node,
    WorkflowNodePalette palette,
    Rect rect, {
    required bool isSelected,
    required bool isHovered,
  }) {
    final radius = Radius.circular(workflowNodeCornerRadius * state.scale);
    final rrect = RRect.fromRectAndRadius(rect, radius);
    if (isSelected || isHovered) {
      canvas.drawRRect(
        rrect.inflate(isSelected ? 3 : 1.5),
        Paint()
          ..color = palette.stroke.withValues(alpha: isSelected ? 0.16 : 0.08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    canvas.drawRRect(
      rrect,
      Paint()..color = const Color(0xFF1C1A30).withValues(alpha: 0.34),
    );

    final headerHeight = math.max(5.0, workflowNodeHeaderHeight * state.scale);
    final headerRect = Rect.fromLTWH(
      rect.left,
      rect.top,
      rect.width,
      math.min(headerHeight, rect.height),
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(headerRect, topLeft: radius, topRight: radius),
      Paint()..color = palette.header.withValues(alpha: 0.9),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = (isSelected
            ? palette.stroke
            : SynthColors.border.withValues(alpha: 0.54))
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? math.max(1.6, 2 * state.scale) : 1,
    );

    if (rect.width >= 72 && rect.height >= 42) {
      _paintNodeHeader(canvas, node, palette, rect);
    }
    if (state.scale >= workflowDetailScaleThreshold) {
      _paintRunStatus(canvas, node, rect, showDetails: true);
    }
    _paintPorts(canvas, node, showLabels: false);
  }

  void _paintNodeHeader(
    Canvas canvas,
    WorkflowNode node,
    WorkflowNodePalette palette,
    Rect rect,
  ) {
    final iconSize = (18 * state.scale).clamp(8, 18).toDouble();
    final iconOffset = Offset(
      rect.left + 16 * state.scale,
      rect.top + 15 * state.scale,
    );
    _paintIcon(canvas, palette.icon, iconOffset, iconSize, Colors.white);

    final titleLeft = iconOffset.dx + iconSize + 10 * state.scale;
    _paintText(
      canvas,
      node.title,
      Offset(titleLeft, rect.top + 13 * state.scale),
      maxWidth: math.max(0, rect.right - titleLeft - 36 * state.scale),
      style: TextStyle(
        color: Colors.white,
        fontSize: (16 * state.scale).clamp(8, 16).toDouble(),
        fontWeight: FontWeight.w800,
      ),
    );
  }

  void _paintNodeBody(
    Canvas canvas,
    WorkflowNode node,
    WorkflowNodePalette palette,
    Rect rect,
  ) {
    var y = rect.top + workflowPortStartY * state.scale + 16 * state.scale;
    for (final line in node.bodyLines.take(3)) {
      _paintText(
        canvas,
        line,
        Offset(rect.left + 16 * state.scale, y),
        maxWidth: rect.width - 32 * state.scale,
        style: TextStyle(
          color: Colors.white,
          fontSize: (13 * state.scale).clamp(8, 13).toDouble(),
          height: 1.2,
        ),
      );
      y += 18 * state.scale;
    }

    if (node.warning case final warning?) {
      _paintText(
        canvas,
        warning,
        Offset(rect.left + 16 * state.scale, y + 8 * state.scale),
        maxWidth: rect.width - 32 * state.scale,
        style: TextStyle(
          color: const Color(0xFFFF9E9E),
          fontSize: (13 * state.scale).clamp(8, 13).toDouble(),
        ),
      );
    }

    if (node.chips.isEmpty || state.scale < workflowDetailScaleThreshold) {
      return;
    }

    var chipX = rect.left + 16 * state.scale;
    final chipY = rect.bottom - 30 * state.scale;
    for (final chip in node.chips.take(5)) {
      final chipWidth = (chip.length * 7.0 + 18) * state.scale;
      final chipRect = Rect.fromLTWH(chipX, chipY, chipWidth, 22 * state.scale);
      if (chipRect.right > rect.right - 12 * state.scale) {
        break;
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(chipRect, Radius.circular(6 * state.scale)),
        Paint()..color = palette.stroke.withValues(alpha: 0.1),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(chipRect, Radius.circular(6 * state.scale)),
        Paint()
          ..color = palette.stroke.withValues(alpha: 0.48)
          ..style = PaintingStyle.stroke,
      );
      _paintText(
        canvas,
        chip,
        Offset(chipRect.left + 9 * state.scale, chipRect.top + 5 * state.scale),
        maxWidth: chipWidth - 12 * state.scale,
        style: TextStyle(
          color: palette.stroke,
          fontSize: (12 * state.scale).clamp(8, 12).toDouble(),
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      );
      chipX += chipWidth + 6 * state.scale;
    }
  }

  void _paintPorts(
    Canvas canvas,
    WorkflowNode node, {
    required bool showLabels,
  }) {
    for (final port in node.inputPorts) {
      _paintPort(
        canvas,
        node,
        port,
        WorkflowPortDirection.input,
        showLabel: showLabels,
      );
    }
    for (final port in node.outputPorts) {
      _paintPort(
        canvas,
        node,
        port,
        WorkflowPortDirection.output,
        showLabel: showLabels,
      );
    }
  }

  void _paintPort(
    Canvas canvas,
    WorkflowNode node,
    WorkflowPort port,
    WorkflowPortDirection direction, {
    required bool showLabel,
  }) {
    final anchor = state.canvasToScreen(
      workflowPortAnchor(node, direction, port.id),
    );
    final radius = (workflowPortRadius * state.scale)
        .clamp(3, workflowPortRadius)
        .toDouble();
    final color = workflowDataTypeColor(port.dataType);
    final isHovered = _isHoveredPort(node, port, direction);
    final isCompatible = _isCompatibleTarget(node, port, direction);
    canvas.drawCircle(anchor, radius, Paint()..color = color);
    canvas.drawCircle(
      anchor,
      radius,
      Paint()
        ..color = isHovered || isCompatible
            ? Colors.white
            : const Color(0xFF12111E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHovered || isCompatible ? 2.4 : 1.6,
    );

    if (!showLabel || state.scale < workflowDetailScaleThreshold) {
      return;
    }

    final label = port.isOptional ? '${port.label} (opt)' : port.label;
    final textX = direction == WorkflowPortDirection.input
        ? anchor.dx + 18 * state.scale
        : anchor.dx - 18 * state.scale - 96 * state.scale;
    _paintText(
      canvas,
      label,
      Offset(textX, anchor.dy - 7 * state.scale),
      maxWidth: 96 * state.scale,
      textAlign: direction == WorkflowPortDirection.input
          ? TextAlign.left
          : TextAlign.right,
      style: TextStyle(
        color: SynthColors.mutedText,
        fontSize: (13 * state.scale).clamp(8, 13).toDouble(),
        height: 1,
      ),
    );
  }

  void _paintRunStatus(
    Canvas canvas,
    WorkflowNode node,
    Rect rect, {
    required bool showDetails,
  }) {
    final status = state.nodeRunStatuses[node.id] ?? WorkflowNodeRunStatus.idle;
    if (status == WorkflowNodeRunStatus.idle ||
        state.scale < workflowDetailScaleThreshold ||
        !showDetails) {
      return;
    }
    final color = switch (status) {
      WorkflowNodeRunStatus.idle => Colors.transparent,
      WorkflowNodeRunStatus.queued => SynthColors.lavender,
      WorkflowNodeRunStatus.running => SynthColors.cyan,
      WorkflowNodeRunStatus.success => SynthColors.mint,
      WorkflowNodeRunStatus.error => SynthColors.red,
    };
    canvas.drawCircle(
      Offset(rect.right - 18 * state.scale, rect.top + 24 * state.scale),
      (5 * state.scale).clamp(3, 5).toDouble(),
      Paint()..color = color,
    );
  }

  void _paintConnectionDraft(Canvas canvas) {
    final startPort = state.connectionDragStart;
    final end = state.connectionDragEnd;
    if (startPort == null || end == null) {
      return;
    }

    final startNode = state.nodeById(startPort.nodeId);
    if (startNode == null) {
      return;
    }

    final start = state.canvasToScreen(
      workflowPortAnchor(startNode, startPort.direction, startPort.portId),
    );
    final color = workflowDataTypeColor(startPort.dataType);
    final path = _connectionPath(
      start,
      end,
      direction: startPort.isOutput ? 1 : -1,
    );
    final draftPaint = Paint()
      ..color = color.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.6, 2.6 * state.scale);
    canvas.drawPath(path, draftPaint);
  }

  bool _isHoveredPort(
    WorkflowNode node,
    WorkflowPort port,
    WorkflowPortDirection direction,
  ) {
    final hovered = state.hoveredPortRef;
    return hovered != null &&
        hovered.nodeId == node.id &&
        hovered.portId == port.id &&
        hovered.direction == direction;
  }

  bool _isCompatibleTarget(
    WorkflowNode node,
    WorkflowPort port,
    WorkflowPortDirection direction,
  ) {
    final start = state.connectionDragStart;
    if (start == null) {
      return false;
    }
    return state.canConnectPorts(
      start,
      WorkflowPortRef(
        nodeId: node.id,
        portId: port.id,
        direction: direction,
        dataType: port.dataType,
      ),
    );
  }

  Path _connectionPath(Offset from, Offset to, {int direction = 1}) {
    final path = Path()..moveTo(from.dx, from.dy);
    final distance = math.max(120.0, (to.dx - from.dx).abs() * 0.48);
    path.cubicTo(
      from.dx + distance * direction,
      from.dy,
      to.dx - distance * direction,
      to.dy,
      to.dx,
      to.dy,
    );
    return path;
  }

  void _paintIcon(
    Canvas canvas,
    IconData icon,
    Offset offset,
    double size,
    Color color,
  ) {
    _paintText(
      canvas,
      String.fromCharCode(icon.codePoint),
      offset,
      maxWidth: size + 2,
      style: TextStyle(
        color: color,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: size,
      ),
    );
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset, {
    required TextStyle style,
    required double maxWidth,
    TextAlign textAlign = TextAlign.left,
  }) {
    if (maxWidth <= 1) {
      return;
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      ellipsis: '...',
      textAlign: textAlign,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant WorkflowScenePainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.visibleNodes != visibleNodes ||
        oldDelegate.visibleConnections != visibleConnections ||
        oldDelegate.lodNodeIds != lodNodeIds ||
        oldDelegate.effectNodeIds != effectNodeIds;
  }
}

class WorkflowConnectionPainter extends CustomPainter {
  const WorkflowConnectionPainter({required this.state});

  final WorkflowCanvasState state;

  @override
  void paint(Canvas canvas, Size size) {
    for (final connection in state.connections) {
      final fromNode = state.nodeById(connection.fromNodeId);
      final toNode = state.nodeById(connection.toNodeId);
      if (fromNode == null || toNode == null) {
        continue;
      }

      final from = state.canvasToScreen(
        workflowPortAnchor(
          fromNode,
          WorkflowPortDirection.output,
          connection.fromPortId,
        ),
      );
      final to = state.canvasToScreen(
        workflowPortAnchor(
          toNode,
          WorkflowPortDirection.input,
          connection.toPortId,
        ),
      );
      final color = workflowDataTypeColor(connection.dataType);
      final path = Path()..moveTo(from.dx, from.dy);
      final distance = math.max(120.0, (to.dx - from.dx).abs() * 0.48);
      path.cubicTo(
        from.dx + distance,
        from.dy,
        to.dx - distance,
        to.dy,
        to.dx,
        to.dy,
      );

      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(5, 7 * state.scale);
      final linePaint = Paint()
        ..color = color.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1.6, 2.8 * state.scale);

      canvas
        ..drawPath(path, glowPaint)
        ..drawPath(path, linePaint);
    }

    _paintConnectionDraft(canvas);
  }

  void _paintConnectionDraft(Canvas canvas) {
    final startPort = state.connectionDragStart;
    final end = state.connectionDragEnd;
    if (startPort == null || end == null) {
      return;
    }

    final startNode = state.nodeById(startPort.nodeId);
    if (startNode == null) {
      return;
    }

    final start = state.canvasToScreen(
      workflowPortAnchor(startNode, startPort.direction, startPort.portId),
    );
    final color = workflowDataTypeColor(startPort.dataType);
    final path = Path()..moveTo(start.dx, start.dy);
    final direction = startPort.isOutput ? 1 : -1;
    final distance = math.max(90.0, (end.dx - start.dx).abs() * 0.42);
    path.cubicTo(
      start.dx + distance * direction,
      start.dy,
      end.dx - distance * direction,
      end.dy,
      end.dx,
      end.dy,
    );

    final draftPaint = Paint()
      ..color = color.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.6, 2.6 * state.scale);
    canvas.drawPath(path, draftPaint);
  }

  @override
  bool shouldRepaint(covariant WorkflowConnectionPainter oldDelegate) {
    return oldDelegate.state != state;
  }
}
