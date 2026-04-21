import 'dart:ui';

import '../data/workflow_canvas_models.dart';

const Size workflowCanvasExtent = Size(3400, 1500);
const double workflowNodeCornerRadius = 8;
const double workflowNodeHeaderHeight = 48;
const double workflowPortStartY = 82;
const double workflowPortSpacing = 34;
const double workflowPortRadius = 8;

Offset workflowPortAnchor(
  WorkflowNode node,
  WorkflowPortDirection direction,
  String portId,
) {
  final ports = switch (direction) {
    WorkflowPortDirection.input => node.inputPorts,
    WorkflowPortDirection.output => node.outputPorts,
  };
  final index = ports.indexWhere((port) => port.id == portId);
  final resolvedIndex = index < 0 ? 0 : index;
  final x = switch (direction) {
    WorkflowPortDirection.input => 0.0,
    WorkflowPortDirection.output => node.size.width,
  };

  return node.position +
      Offset(x, workflowPortStartY + resolvedIndex * workflowPortSpacing);
}
