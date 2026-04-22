import 'package:flutter/painting.dart';

import '../data/workflow_canvas_models.dart';
import 'workflow_node_options.dart';

const double workflowDetailScaleThreshold = 0.2;
const double workflowNodeCornerRadius = 8;
const double workflowNodeHeaderHeight = 48;
const double workflowPortSpacing = 34;
const double workflowNodeBodyTopPadding = 17;
const double workflowPortStartY =
    workflowNodeHeaderHeight +
    workflowNodeBodyTopPadding +
    workflowPortSpacing / 2;
const double workflowPortRadius = 8;
const double workflowNodeMaxAutoWidth = 520;
const double workflowNodeBodyHorizontalPadding = 32;
const double workflowNodeBodyBottomPadding = 14;
const double workflowNodeSectionGap = 12;
const double workflowNodeMediaPreviewHeight = 150;
const double workflowNodeMediaPreviewGap = 8;
const double workflowNodeBottomSafetyPadding = 22;
const double workflowNodeBodyOverflowGuard = 8;
const double workflowNodeCollapsedPromptHeight = 150;
const double workflowNodeCollapsedUploadHeight = 126;
const double _workflowOptionSpacing = 6;
const double _workflowOptionHeight = 28;
const double _workflowOptionTextChromeWidth = 46;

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

Size workflowFittedNodeSize(WorkflowNode node, {required Size minimumSize}) {
  final desiredWidth = _desiredNodeWidth(node, minimumSize.width);
  final bodyWidth = desiredWidth - workflowNodeBodyHorizontalPadding;
  final contentHeight = _desiredBodyContentHeight(node, bodyWidth);
  final bodyHeight =
      workflowNodeBodyTopPadding +
      contentHeight +
      workflowNodeBodyBottomPadding +
      workflowNodeBodyOverflowGuard;
  final portRows = node.inputPorts.length > node.outputPorts.length
      ? node.inputPorts.length
      : node.outputPorts.length;
  final portHeight = portRows == 0
      ? 0.0
      : workflowPortStartY +
            (portRows - 1) * workflowPortSpacing +
            workflowPortRadius +
            workflowNodeBottomSafetyPadding;

  return Size(
    desiredWidth,
    _maxDouble([
      minimumSize.height,
      workflowNodeHeaderHeight + bodyHeight,
      portHeight,
    ]),
  );
}

Size workflowNodeMinimumSize(WorkflowNode node, {required Size templateSize}) {
  if (!node.data.isCollapsed) {
    return templateSize;
  }
  return switch (node.kind) {
    WorkflowNodeKind.prompt => Size(
      templateSize.width,
      workflowNodeCollapsedPromptHeight,
    ),
    WorkflowNodeKind.uploadMedia => Size(
      templateSize.width,
      workflowNodeCollapsedUploadHeight,
    ),
    _ => templateSize,
  };
}

double _desiredNodeWidth(WorkflowNode node, double minimumWidth) {
  final options = workflowNodeOptionGroups(node);
  final measuredTextWidth = _maxDouble([
    _measureSingleLineWidth(node.title, _headerTextStyle),
    _desiredPortRowsWidth(node),
    for (final line in node.bodyLines)
      _measureSingleLineWidth(line, _bodyStyle),
    if (node.warning case final warning?)
      _measureSingleLineWidth(warning, _warningStyle),
    if (node.footer case final footer?)
      _measureSingleLineWidth(footer, _bodyStyle),
    if (options.isNotEmpty)
      _measureOptionRowWidth(options)
    else
      for (final chip in node.chips) _measureSingleLineWidth(chip, _chipStyle),
    if (_showsMediaPreview(node))
      if (node.data.mediaAsset case final media?)
        _measureSingleLineWidth(media.name, _bodyStyle),
  ]);
  final desiredWidth = measuredTextWidth + workflowNodeBodyHorizontalPadding;
  return desiredWidth.clamp(minimumWidth, workflowNodeMaxAutoWidth).toDouble();
}

double _desiredBodyContentHeight(WorkflowNode node, double maxWidth) {
  var height = 0.0;
  final portRows = _portRowCount(node);
  final options = workflowNodeOptionGroups(node);
  if (portRows > 0) {
    height += portRows * workflowPortSpacing;
  }

  final media = _showsMediaPreview(node) ? node.data.mediaAsset : null;
  final hasMainContent =
      media != null || node.bodyLines.isNotEmpty || node.warning != null;
  if (portRows > 0 && hasMainContent) {
    height += workflowNodeSectionGap;
  }

  if (media != null) {
    height += workflowNodeMediaPreviewHeight + workflowNodeMediaPreviewGap;
  }

  for (final line in node.bodyLines) {
    height += _measureTextHeight(line, _bodyStyle, maxWidth);
  }

  if (node.warning case final warning?) {
    height += 8 + _measureTextHeight(warning, _warningStyle, maxWidth - 22);
  }

  if (options.isNotEmpty) {
    if (height > 0) {
      height += 10;
    }
    height += _measureOptionRowsHeight(options, maxWidth);
  } else if (node.chips.isNotEmpty) {
    if (height > 0) {
      height += 10;
    }
    height += _measureChipRowsHeight(node.chips, maxWidth);
  } else if (node.footer case final footer?) {
    if (height > 0) {
      height += 10;
    }
    height += _measureTextHeight(footer, _bodyStyle, maxWidth);
  }

  return height;
}

bool _showsMediaPreview(WorkflowNode node) {
  return node.data.mediaAsset != null &&
      !(node.kind == WorkflowNodeKind.uploadMedia && node.data.isCollapsed);
}

double _desiredPortRowsWidth(WorkflowNode node) {
  final rows = _portRowCount(node);
  var width = 0.0;
  for (var index = 0; index < rows; index++) {
    final inputWidth = index < node.inputPorts.length
        ? _measureSingleLineWidth(
            _formatPortLabel(node.inputPorts[index]),
            _portLabelStyle,
          )
        : 0.0;
    final outputWidth = index < node.outputPorts.length
        ? _measureSingleLineWidth(
            _formatPortLabel(node.outputPorts[index]),
            _portLabelStyle,
          )
        : 0.0;
    final rowWidth = inputWidth + outputWidth + 24;
    if (rowWidth > width) {
      width = rowWidth;
    }
  }
  return width;
}

int _portRowCount(WorkflowNode node) {
  return node.inputPorts.length > node.outputPorts.length
      ? node.inputPorts.length
      : node.outputPorts.length;
}

String _formatPortLabel(WorkflowPort port) {
  if (!port.isOptional) {
    return port.label;
  }
  return '${port.label} (opt)';
}

double _measureChipRowsHeight(List<String> chips, double maxWidth) {
  var rows = 1;
  var rowWidth = 0.0;
  for (final chip in chips) {
    final chipWidth = _measureSingleLineWidth(chip, _chipStyle) + 34;
    final nextWidth = rowWidth == 0 ? chipWidth : rowWidth + 6 + chipWidth;
    if (nextWidth > maxWidth && rowWidth > 0) {
      rows++;
      rowWidth = chipWidth;
    } else {
      rowWidth = nextWidth;
    }
  }
  return rows * 28 + (rows - 1) * 6;
}

double _measureOptionRowWidth(List<WorkflowNodeOptionGroup> options) {
  if (options.isEmpty) {
    return 0;
  }
  var width = 0.0;
  for (final option in options) {
    if (width > 0) {
      width += _workflowOptionSpacing;
    }
    width += _measureOptionWidth(option);
  }
  return width;
}

double _measureOptionRowsHeight(
  List<WorkflowNodeOptionGroup> options,
  double maxWidth,
) {
  var rows = 1;
  var rowWidth = 0.0;
  for (final option in options) {
    final optionWidth = _measureOptionWidth(option);
    final nextWidth = rowWidth == 0
        ? optionWidth
        : rowWidth + _workflowOptionSpacing + optionWidth;
    if (nextWidth > maxWidth && rowWidth > 0) {
      rows++;
      rowWidth = optionWidth;
    } else {
      rowWidth = nextWidth;
    }
  }
  return rows * _workflowOptionHeight + (rows - 1) * _workflowOptionSpacing;
}

double _measureOptionWidth(WorkflowNodeOptionGroup option) {
  return _measureSingleLineWidth(option.value, _optionStyle) +
      _workflowOptionTextChromeWidth;
}

double _measureSingleLineWidth(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: 1,
    textDirection: TextDirection.ltr,
  )..layout();
  return painter.width;
}

double _measureTextHeight(String text, TextStyle style, double maxWidth) {
  if (text.isEmpty) {
    return 0;
  }
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  return painter.height;
}

double _maxDouble(List<double> values) {
  var result = 0.0;
  for (final value in values) {
    if (value > result) {
      result = value;
    }
  }
  return result;
}

const TextStyle _headerTextStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w800,
);
const TextStyle _bodyStyle = TextStyle(fontSize: 13, height: 1.35);
const TextStyle _portLabelStyle = TextStyle(fontSize: 13, height: 1);
const TextStyle _warningStyle = TextStyle(fontSize: 14);
const TextStyle _chipStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w700,
);
const TextStyle _optionStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w800,
  height: 1,
);
