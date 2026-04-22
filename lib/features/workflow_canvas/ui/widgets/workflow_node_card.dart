import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/workflow_canvas_models.dart';
import '../workflow_canvas_colors.dart';
import '../workflow_canvas_layout.dart';

typedef WorkflowNodeOptionSelected =
    void Function(WorkflowNode node, String optionId, String value);
typedef WorkflowNodeAction = void Function(WorkflowNode node);

class WorkflowNodeCard extends StatelessWidget {
  const WorkflowNodeCard({
    super.key,
    required this.node,
    required this.isSelected,
    required this.isHovered,
    required this.runStatus,
    this.hoveredPortRef,
    this.connectionStart,
    this.compatiblePortIds = const {},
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
  final WorkflowNodeOptionSelected? onOptionSelected;
  final WorkflowNodeAction? onToggleCollapsed;

  @override
  Widget build(BuildContext context) {
    final palette = workflowNodePalette(node.kind);
    final borderColor = isSelected
        ? palette.stroke
        : isHovered
        ? palette.stroke.withValues(alpha: 0.65)
        : SynthColors.border.withValues(alpha: 0.5);

    return AnimatedScale(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      scale: isSelected ? 1.015 : 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: node.size.width,
            height: node.size.height,
            decoration: BoxDecoration(
              color: const Color(0xFF1C1A30),
              borderRadius: BorderRadius.circular(workflowNodeCornerRadius),
              border: Border.all(color: borderColor),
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
                  _NodeHeader(
                    node: node,
                    palette: palette,
                    runStatus: runStatus,
                    onToggleCollapsed: onToggleCollapsed,
                  ),
                  Expanded(
                    child: _NodeBody(
                      node: node,
                      palette: palette,
                      onOptionSelected: onOptionSelected,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ..._buildPortDots(node.inputPorts, WorkflowPortDirection.input),
          ..._buildPortDots(node.outputPorts, WorkflowPortDirection.output),
        ],
      ),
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
    return compatiblePortIds.contains(port.id);
  }
}

class _NodeHeader extends StatelessWidget {
  const _NodeHeader({
    required this.node,
    required this.palette,
    required this.runStatus,
    this.onToggleCollapsed,
  });

  final WorkflowNode node;
  final WorkflowNodePalette palette;
  final WorkflowNodeRunStatus runStatus;
  final WorkflowNodeAction? onToggleCollapsed;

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
          if (_isCollapsibleNode(node)) ...[
            const SizedBox(width: 6),
            _HeaderIconButton(
              icon: node.data.isCollapsed
                  ? Icons.keyboard_arrow_down_rounded
                  : Icons.keyboard_arrow_up_rounded,
              tooltip: node.data.isCollapsed ? 'Expand' : 'Collapse',
              color: palette.stroke,
              onPressed: () => onToggleCollapsed?.call(node),
            ),
          ],
          const SizedBox(width: 6),
          _RunStatusBadge(status: runStatus),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 28,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        iconSize: 19,
        color: color,
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }
}

class _NodeBody extends StatelessWidget {
  const _NodeBody({
    required this.node,
    required this.palette,
    this.onOptionSelected,
  });

  final WorkflowNode node;
  final WorkflowNodePalette palette;
  final WorkflowNodeOptionSelected? onOptionSelected;

  @override
  Widget build(BuildContext context) {
    final media = _showsMediaPreview(node) ? node.data.mediaAsset : null;
    final options = _nodeOptionGroups(node);
    final hasMainContent =
        media != null || node.bodyLines.isNotEmpty || node.warning != null;
    final hasOptionContent = options.isNotEmpty;
    final hasChipContent = node.chips.isNotEmpty && !hasOptionContent;
    final hasTrailingContent =
        hasOptionContent || hasChipContent || node.footer != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        workflowNodeBodyTopPadding,
        16,
        workflowNodeBodyBottomPadding,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            primary: false,
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (node.inputPorts.isNotEmpty ||
                        node.outputPorts.isNotEmpty)
                      _NodePortRows(node: node),
                    if ((node.inputPorts.isNotEmpty ||
                            node.outputPorts.isNotEmpty) &&
                        hasMainContent)
                      const SizedBox(height: workflowNodeSectionGap),
                    Expanded(
                      child: _NodeMainContent(
                        node: node,
                        media: media,
                        palette: palette,
                      ),
                    ),
                    if (hasMainContent && hasTrailingContent)
                      const SizedBox(height: 10),
                    _NodeTrailingContent(
                      node: node,
                      options: options,
                      palette: palette,
                      onOptionSelected: onOptionSelected,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NodeTrailingContent extends StatelessWidget {
  const _NodeTrailingContent({
    required this.node,
    required this.options,
    required this.palette,
    this.onOptionSelected,
  });

  final WorkflowNode node;
  final List<_NodeOptionGroup> options;
  final WorkflowNodePalette palette;
  final WorkflowNodeOptionSelected? onOptionSelected;

  @override
  Widget build(BuildContext context) {
    if (options.isNotEmpty) {
      return _NodeOptionsBar(
        node: node,
        options: options,
        palette: palette,
        onOptionSelected: onOptionSelected,
      );
    }
    if (node.chips.isNotEmpty) {
      return Wrap(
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
      );
    }
    if (node.footer case final footer?) {
      return Text(
        footer,
        softWrap: true,
        style: const TextStyle(color: Colors.white, fontSize: 13),
      );
    }
    return const SizedBox.shrink();
  }
}

class _NodeMainContent extends StatelessWidget {
  const _NodeMainContent({
    required this.node,
    required this.media,
    required this.palette,
  });

  final WorkflowNode node;
  final WorkflowMediaAsset? media;
  final WorkflowNodePalette palette;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: SingleChildScrollView(
        primary: false,
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (media case final asset?) ...[
              _MediaPreview(media: asset, palette: palette),
              const SizedBox(height: workflowNodeMediaPreviewGap),
            ],
            if (node.bodyLines.isNotEmpty)
              for (final line in node.bodyLines)
                Text(
                  line,
                  softWrap: true,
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
                        softWrap: true,
                        style: const TextStyle(
                          color: Color(0xFFFF9E9E),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NodePortRows extends StatelessWidget {
  const _NodePortRows({required this.node});

  final WorkflowNode node;

  @override
  Widget build(BuildContext context) {
    final rowCount = node.inputPorts.length > node.outputPorts.length
        ? node.inputPorts.length
        : node.outputPorts.length;
    return Column(
      children: [
        for (var index = 0; index < rowCount; index++)
          SizedBox(
            height: workflowPortSpacing,
            child: Row(
              children: [
                Expanded(
                  child: _PortRowLabel(
                    port: index < node.inputPorts.length
                        ? node.inputPorts[index]
                        : null,
                    alignment: Alignment.centerLeft,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: _PortRowLabel(
                    port: index < node.outputPorts.length
                        ? node.outputPorts[index]
                        : null,
                    alignment: Alignment.centerRight,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PortRowLabel extends StatelessWidget {
  const _PortRowLabel({required this.port, required this.alignment});

  final WorkflowPort? port;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final port = this.port;
    if (port == null) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: alignment,
      child: Text(
        _formatPortLabel(port),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: alignment == Alignment.centerRight
            ? TextAlign.right
            : TextAlign.left,
        style: const TextStyle(
          color: SynthColors.mutedText,
          fontSize: 13,
          height: 1,
        ),
      ),
    );
  }
}

class _MediaPreview extends StatelessWidget {
  const _MediaPreview({required this.media, required this.palette});

  final WorkflowMediaAsset media;
  final WorkflowNodePalette palette;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.stroke.withValues(alpha: 0.08),
          border: Border.all(color: palette.stroke.withValues(alpha: 0.38)),
        ),
        child: SizedBox(
          height: workflowNodeMediaPreviewHeight,
          width: double.infinity,
          child: switch (media.kind) {
            WorkflowMediaKind.image => Image.file(
              File(media.path),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return _MediaFallback(media: media);
              },
            ),
            WorkflowMediaKind.video => _MediaFallback(media: media),
          },
        ),
      ),
    );
  }
}

class _NodeOptionsBar extends StatelessWidget {
  const _NodeOptionsBar({
    required this.node,
    required this.options,
    required this.palette,
    this.onOptionSelected,
  });

  final WorkflowNode node;
  final List<_NodeOptionGroup> options;
  final WorkflowNodePalette palette;
  final WorkflowNodeOptionSelected? onOptionSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final option in options)
          _NodeOptionMenuButton(
            node: node,
            option: option,
            palette: palette,
            onOptionSelected: onOptionSelected,
          ),
      ],
    );
  }
}

class _NodeOptionMenuButton extends StatelessWidget {
  const _NodeOptionMenuButton({
    required this.node,
    required this.option,
    required this.palette,
    this.onOptionSelected,
  });

  final WorkflowNode node;
  final _NodeOptionGroup option;
  final WorkflowNodePalette palette;
  final WorkflowNodeOptionSelected? onOptionSelected;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      consumeOutsideTap: false,
      crossAxisUnconstrained: false,
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomStart,
        backgroundColor: const WidgetStatePropertyAll(SynthColors.surface),
        elevation: const WidgetStatePropertyAll(8),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: 4),
        ),
        side: WidgetStatePropertyAll(
          BorderSide(color: palette.stroke.withValues(alpha: 0.5)),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      menuChildren: [
        for (final value in option.menuValues)
          MenuItemButton(
            requestFocusOnHover: false,
            closeOnActivate: true,
            style: MenuItemButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.transparent,
              overlayColor: palette.stroke.withValues(alpha: 0.12),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 28),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              alignment: Alignment.centerLeft,
            ),
            onPressed: () {
              onOptionSelected?.call(node, option.id, value);
            },
            child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
      builder: (context, controller, child) {
        return _NodeOptionChip(
          option: option,
          palette: palette,
          isOpen: controller.isOpen,
          onTap: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
        );
      },
    );
  }
}

class _NodeOptionChip extends StatelessWidget {
  const _NodeOptionChip({
    required this.option,
    required this.palette,
    required this.isOpen,
    required this.onTap,
  });

  final _NodeOptionGroup option;
  final WorkflowNodePalette palette;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: option.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          decoration: BoxDecoration(
            color: palette.stroke.withValues(alpha: isOpen ? 0.16 : 0.1),
            border: Border.all(
              color: palette.stroke.withValues(alpha: isOpen ? 0.75 : 0.55),
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                option.value,
                style: TextStyle(
                  color: palette.stroke,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isOpen ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                size: 13,
                color: palette.stroke,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _NodeOptionGroup {
  const _NodeOptionGroup({
    required this.id,
    required this.label,
    required this.value,
    required this.values,
  });

  final String id;
  final String label;
  final String value;
  final List<String> values;

  List<String> get menuValues {
    if (values.contains(value)) {
      return values;
    }
    return [value, ...values];
  }
}

List<_NodeOptionGroup> _nodeOptionGroups(WorkflowNode node) {
  final data = node.data;
  return switch (node.kind) {
    WorkflowNodeKind.geminiPrompt => [
      _NodeOptionGroup(
        id: 'model',
        label: 'Model',
        value: _nonEmpty(data.model, fallback: 'Gemini'),
        values: const ['Gemini', 'Gemini Flash', 'Gemini Pro'],
      ),
    ],
    WorkflowNodeKind.generateImage => [
      _NodeOptionGroup(
        id: 'aspectRatio',
        label: 'Ratio',
        value: _nonEmpty(data.aspectRatio, fallback: '16:9'),
        values: const ['1:1', '4:3', '16:9', '9:16'],
      ),
      _NodeOptionGroup(
        id: 'count',
        label: 'Count',
        value: 'x${data.count < 1 ? 1 : data.count}',
        values: const ['x1', 'x2', 'x4'],
      ),
      _NodeOptionGroup(
        id: 'quality',
        label: 'Quality',
        value: _nonEmpty(data.quality, fallback: '1080p'),
        values: const ['720p', '1080p', '4K'],
      ),
      _NodeOptionGroup(
        id: 'model',
        label: 'Model',
        value: _nonEmpty(data.model, fallback: 'Imagen 4'),
        values: const ['Imagen 4', 'Imagen 4 Ultra'],
      ),
    ],
    WorkflowNodeKind.generateVideo => [
      _NodeOptionGroup(
        id: 'aspectRatio',
        label: 'Ratio',
        value: _nonEmpty(data.aspectRatio, fallback: '16:9'),
        values: const ['1:1', '4:3', '16:9', '9:16'],
      ),
      _NodeOptionGroup(
        id: 'count',
        label: 'Count',
        value: 'x${data.count < 1 ? 1 : data.count}',
        values: const ['x1', 'x2', 'x4'],
      ),
      _NodeOptionGroup(
        id: 'quality',
        label: 'Quality',
        value: _nonEmpty(data.quality, fallback: '1080p'),
        values: const ['720p', '1080p', '4K'],
      ),
      _NodeOptionGroup(
        id: 'model',
        label: 'Model',
        value: _nonEmpty(data.model, fallback: 'Veo'),
        values: const ['Veo', 'Veo Fast'],
      ),
      _NodeOptionGroup(
        id: 'durationSeconds',
        label: 'Duration',
        value: '${data.durationSeconds < 1 ? 1 : data.durationSeconds}s',
        values: const ['5s', '8s', '10s'],
      ),
    ],
    WorkflowNodeKind.delay => [
      _NodeOptionGroup(
        id: 'delaySeconds',
        label: 'Delay',
        value: '${data.delaySeconds < 0 ? 0 : data.delaySeconds}s',
        values: const ['1s', '3s', '5s', '10s', '30s', '60s'],
      ),
    ],
    WorkflowNodeKind.prompt ||
    WorkflowNodeKind.promptList ||
    WorkflowNodeKind.uploadMedia ||
    WorkflowNodeKind.mergeVideo ||
    WorkflowNodeKind.download ||
    WorkflowNodeKind.waitForAll ||
    WorkflowNodeKind.postFacebook ||
    WorkflowNodeKind.postYoutube ||
    WorkflowNodeKind.postTiktok ||
    WorkflowNodeKind.postInstagram ||
    WorkflowNodeKind.frame => const [],
  };
}

String _nonEmpty(String value, {required String fallback}) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? fallback : trimmed;
}

bool _isCollapsibleNode(WorkflowNode node) {
  return node.kind == WorkflowNodeKind.prompt ||
      node.kind == WorkflowNodeKind.uploadMedia;
}

bool _showsMediaPreview(WorkflowNode node) {
  return node.data.mediaAsset != null &&
      !(node.kind == WorkflowNodeKind.uploadMedia && node.data.isCollapsed);
}

String _formatPortLabel(WorkflowPort port) {
  if (!port.isOptional) {
    return port.label;
  }
  return '${port.label} (opt)';
}

class _MediaFallback extends StatelessWidget {
  const _MediaFallback({required this.media});

  final WorkflowMediaAsset media;

  @override
  Widget build(BuildContext context) {
    final icon = switch (media.kind) {
      WorkflowMediaKind.image => Icons.image_outlined,
      WorkflowMediaKind.video => Icons.movie_outlined,
    };
    return Row(
      children: [
        const SizedBox(width: 12),
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            media.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
      ],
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
