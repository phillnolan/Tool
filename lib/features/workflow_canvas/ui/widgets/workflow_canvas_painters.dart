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
  }

  @override
  bool shouldRepaint(covariant WorkflowConnectionPainter oldDelegate) {
    return oldDelegate.state != state;
  }
}
