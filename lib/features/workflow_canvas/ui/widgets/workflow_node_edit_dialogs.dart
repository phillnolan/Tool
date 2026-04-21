import 'package:flutter/material.dart';

import '../../data/workflow_canvas_models.dart';
import '../workflow_canvas_colors.dart';

Future<String?> showWorkflowTextDialog({
  required BuildContext context,
  required String title,
  required String label,
  required String initialValue,
  int maxLines = 5,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) {
      return _WorkflowTextDialog(
        title: title,
        label: label,
        initialValue: initialValue,
        maxLines: maxLines,
      );
    },
  );
}

Future<int?> showWorkflowIntegerDialog({
  required BuildContext context,
  required String title,
  required String label,
  required int initialValue,
}) async {
  final value = await showWorkflowTextDialog(
    context: context,
    title: title,
    label: label,
    initialValue: '$initialValue',
    maxLines: 1,
  );
  if (value == null) {
    return null;
  }
  final parsed = int.tryParse(value.trim());
  if (parsed == null || parsed < 0) {
    return initialValue;
  }
  return parsed;
}

Future<WorkflowNodeData?> showWorkflowGenerationDialog({
  required BuildContext context,
  required String title,
  required WorkflowNodeData initialData,
  required bool includeDuration,
}) {
  return showDialog<WorkflowNodeData>(
    context: context,
    builder: (context) {
      return _WorkflowGenerationDialog(
        title: title,
        initialData: initialData,
        includeDuration: includeDuration,
      );
    },
  );
}

final class _WorkflowTextDialog extends StatefulWidget {
  const _WorkflowTextDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.maxLines,
  });

  final String title;
  final String label;
  final String initialValue;
  final int maxLines;

  @override
  State<_WorkflowTextDialog> createState() => _WorkflowTextDialogState();
}

final class _WorkflowTextDialogState extends State<_WorkflowTextDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SynthColors.surface,
      title: Text(widget.title),
      content: SizedBox(
        width: 520,
        child: TextField(
          controller: _controller,
          autofocus: true,
          maxLines: widget.maxLines,
          decoration: InputDecoration(labelText: widget.label),
          onSubmitted: widget.maxLines == 1
              ? (value) => Navigator.of(context).pop(value)
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

final class _WorkflowGenerationDialog extends StatefulWidget {
  const _WorkflowGenerationDialog({
    required this.title,
    required this.initialData,
    required this.includeDuration,
  });

  final String title;
  final WorkflowNodeData initialData;
  final bool includeDuration;

  @override
  State<_WorkflowGenerationDialog> createState() =>
      _WorkflowGenerationDialogState();
}

final class _WorkflowGenerationDialogState
    extends State<_WorkflowGenerationDialog> {
  static const List<String> _ratios = ['1:1', '4:3', '16:9', '9:16'];
  static const List<String> _qualities = ['720p', '1080p', '4K'];

  late final TextEditingController _modelController;
  late final TextEditingController _countController;
  late final TextEditingController _durationController;
  late String _aspectRatio;
  late String _quality;

  @override
  void initState() {
    super.initState();
    final initialData = widget.initialData;
    _modelController = TextEditingController(text: initialData.model);
    _countController = TextEditingController(text: '${initialData.count}');
    _durationController = TextEditingController(
      text: '${initialData.durationSeconds}',
    );
    _aspectRatio = _ratios.contains(initialData.aspectRatio)
        ? initialData.aspectRatio
        : _ratios[2];
    _quality = _qualities.contains(initialData.quality)
        ? initialData.quality
        : _qualities[1];
  }

  @override
  void dispose() {
    _modelController.dispose();
    _countController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SynthColors.surface,
      title: Text(widget.title),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _modelController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Model'),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _aspectRatio,
                    decoration: const InputDecoration(labelText: 'Ratio'),
                    items: [
                      for (final ratio in _ratios)
                        DropdownMenuItem(value: ratio, child: Text(ratio)),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() => _aspectRatio = value);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _quality,
                    decoration: const InputDecoration(labelText: 'Quality'),
                    items: [
                      for (final item in _qualities)
                        DropdownMenuItem(value: item, child: Text(item)),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() => _quality = value);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _countController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'So luong'),
                  ),
                ),
                if (widget.includeDuration) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Thoi luong (s)',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_dialogData()),
          child: const Text('Save'),
        ),
      ],
    );
  }

  WorkflowNodeData _dialogData() {
    final initialData = widget.initialData;
    return initialData.copyWith(
      model: _modelController.text.trim(),
      aspectRatio: _aspectRatio,
      quality: _quality,
      count: _positiveInt(_countController.text, fallback: initialData.count),
      durationSeconds: _positiveInt(
        _durationController.text,
        fallback: initialData.durationSeconds,
      ),
    );
  }
}

int _positiveInt(String value, {required int fallback}) {
  final parsed = int.tryParse(value.trim());
  if (parsed == null || parsed < 1) {
    return fallback;
  }
  return parsed;
}
