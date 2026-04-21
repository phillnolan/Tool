import 'package:flutter/material.dart';

import '../../data/workflow_canvas_models.dart';
import '../workflow_canvas_colors.dart';
import '../workflow_canvas_layout.dart';

class WorkflowNodeCard extends StatelessWidget {
  const WorkflowNodeCard({
    super.key,
    required this.node,
    required this.isSelected,
    required this.isHovered,
    required this.runStatus,
    this.hoveredPortRef,
    this.connectionStart,
  });

  final WorkflowNode node;
  final bool isSelected;
  final bool isHovered;
  final WorkflowNodeRunStatus runStatus;
  final WorkflowPortRef? hoveredPortRef;
  final WorkflowPortRef? connectionStart;

  @override
  Widget build(BuildContext context) {
    final palette = workflowNodePalette(node.kind);
    final borderColor = isSelected
        ? palette.stroke
        : isHovered
        ? palette.stroke.withValues(alpha: 0.65)
        : SynthColors.border.withValues(alpha: 0.5);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: node.size.width,
          height: node.size.height,
          decoration: BoxDecoration(
            color: const Color(0xFF1C1A30),
            borderRadius: BorderRadius.circular(workflowNodeCornerRadius),
            border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
            boxShadow: [
              BoxShadow(
                color: palette.stroke.withValues(
                  alpha: isSelected ? 0.2 : 0.08,
                ),
                blurRadius: isSelected ? 28 : 16,
                spreadRadius: isSelected ? 1 : 0,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(workflowNodeCornerRadius - 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _NodeHeader(node: node, palette: palette, runStatus: runStatus),
                Expanded(
                  child: _NodeBody(node: node, palette: palette),
                ),
              ],
            ),
          ),
        ),
        ..._buildPortDots(node.inputPorts, WorkflowPortDirection.input),
        ..._buildPortDots(node.outputPorts, WorkflowPortDirection.output),
        ..._buildPortLabels(node.inputPorts, WorkflowPortDirection.input),
        ..._buildPortLabels(node.outputPorts, WorkflowPortDirection.output),
      ],
    );
  }

  List<Widget> _buildPortDots(
    List<WorkflowPort> ports,
    WorkflowPortDirection direction,
  ) {
    return [
      for (var index = 0; index < ports.length; index++)
        Positioned(
          left: direction == WorkflowPortDirection.input
              ? -workflowPortRadius
              : null,
          right: direction == WorkflowPortDirection.output
              ? -workflowPortRadius
              : null,
          top:
              workflowPortStartY +
              index * workflowPortSpacing -
              workflowPortRadius,
          child: DecoratedBox(
            key: ValueKey('${node.id}-${ports[index].id}'),
            decoration: BoxDecoration(
              color: workflowDataTypeColor(ports[index].dataType),
              shape: BoxShape.circle,
              border: Border.all(
                color: _portBorderColor(ports[index], direction),
                width: _isPortActive(ports[index], direction) ? 3 : 2,
              ),
              boxShadow: _isCompatibleTarget(ports[index], direction)
                  ? [
                      BoxShadow(
                        color: workflowDataTypeColor(
                          ports[index].dataType,
                        ).withValues(alpha: 0.5),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
            child: const SizedBox.square(dimension: workflowPortRadius * 2),
          ),
        ),
    ];
  }

  List<Widget> _buildPortLabels(
    List<WorkflowPort> ports,
    WorkflowPortDirection direction,
  ) {
    return [
      for (var index = 0; index < ports.length; index++)
        Positioned(
          left: direction == WorkflowPortDirection.input ? 18 : null,
          right: direction == WorkflowPortDirection.output ? 18 : null,
          top: workflowPortStartY + index * workflowPortSpacing - 10,
          child: Text(
            _formatPortLabel(ports[index]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: SynthColors.mutedText,
              fontSize: 13,
              height: 1,
            ),
          ),
        ),
    ];
  }

  String _formatPortLabel(WorkflowPort port) {
    if (!port.isOptional) {
      return port.label;
    }
    return '${port.label} (opt)';
  }

  Color _portBorderColor(WorkflowPort port, WorkflowPortDirection direction) {
    if (_isPortHovered(port, direction)) {
      return Colors.white;
    }
    if (_isCompatibleTarget(port, direction)) {
      return workflowDataTypeColor(port.dataType);
    }
    return const Color(0xFF12111E);
  }

  bool _isPortActive(WorkflowPort port, WorkflowPortDirection direction) {
    return _isPortHovered(port, direction) ||
        _isCompatibleTarget(port, direction);
  }

  bool _isPortHovered(WorkflowPort port, WorkflowPortDirection direction) {
    final hovered = hoveredPortRef;
    return hovered != null &&
        hovered.nodeId == node.id &&
        hovered.portId == port.id &&
        hovered.direction == direction;
  }

  bool _isCompatibleTarget(WorkflowPort port, WorkflowPortDirection direction) {
    final start = connectionStart;
    if (start == null) {
      return false;
    }
    return start.nodeId != node.id &&
        start.direction != direction &&
        start.dataType == port.dataType;
  }
}

class _NodeHeader extends StatelessWidget {
  const _NodeHeader({
    required this.node,
    required this.palette,
    required this.runStatus,
  });

  final WorkflowNode node;
  final WorkflowNodePalette palette;
  final WorkflowNodeRunStatus runStatus;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: workflowNodeHeaderHeight,
      color: palette.header,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(palette.icon, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              node.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
          _RunStatusBadge(status: runStatus),
        ],
      ),
    );
  }
}

class _NodeBody extends StatelessWidget {
  const _NodeBody({required this.node, required this.palette});

  final WorkflowNode node;
  final WorkflowNodePalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 50, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (node.bodyLines.isNotEmpty)
            for (final line in node.bodyLines.take(3))
              Text(
                line,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
          if (node.warning case final warning?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: SynthColors.yellow,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      warning,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFF9E9E),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Spacer(),
          if (node.chips.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final chip in node.chips)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.stroke.withValues(alpha: 0.1),
                      border: Border.all(
                        color: palette.stroke.withValues(alpha: 0.55),
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      child: Text(
                        chip,
                        style: TextStyle(
                          color: palette.stroke,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            )
          else if (node.footer case final footer?)
            Text(
              footer,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
        ],
      ),
    );
  }
}

class _RunStatusBadge extends StatelessWidget {
  const _RunStatusBadge({required this.status});

  final WorkflowNodeRunStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      WorkflowNodeRunStatus.idle => (
        Colors.white.withValues(alpha: 0.45),
        Icons.info_outline_rounded,
      ),
      WorkflowNodeRunStatus.queued => (
        SynthColors.lavender,
        Icons.hourglass_empty_rounded,
      ),
      WorkflowNodeRunStatus.running => (SynthColors.cyan, Icons.bolt_rounded),
      WorkflowNodeRunStatus.success => (
        SynthColors.mint,
        Icons.check_circle_outline_rounded,
      ),
      WorkflowNodeRunStatus.error => (
        SynthColors.red,
        Icons.error_outline_rounded,
      ),
    };
    return Icon(icon, color: color, size: 18);
  }
}
