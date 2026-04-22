import '../data/workflow_canvas_models.dart';

final class WorkflowNodeOptionGroup {
  const WorkflowNodeOptionGroup({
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

List<WorkflowNodeOptionGroup> workflowNodeOptionGroups(WorkflowNode node) {
  final data = node.data;
  return switch (node.kind) {
    WorkflowNodeKind.geminiPrompt => [
      WorkflowNodeOptionGroup(
        id: 'model',
        label: 'Model',
        value: _nonEmpty(data.model, fallback: 'Gemini'),
        values: const ['Gemini', 'Gemini Flash', 'Gemini Pro'],
      ),
    ],
    WorkflowNodeKind.generateImage => [
      WorkflowNodeOptionGroup(
        id: 'aspectRatio',
        label: 'Ratio',
        value: _nonEmpty(data.aspectRatio, fallback: '16:9'),
        values: const ['1:1', '4:3', '16:9', '9:16'],
      ),
      WorkflowNodeOptionGroup(
        id: 'count',
        label: 'Count',
        value: 'x${data.count < 1 ? 1 : data.count}',
        values: const ['x1', 'x2', 'x4'],
      ),
      WorkflowNodeOptionGroup(
        id: 'quality',
        label: 'Quality',
        value: _nonEmpty(data.quality, fallback: '1080p'),
        values: const ['720p', '1080p', '4K'],
      ),
      WorkflowNodeOptionGroup(
        id: 'model',
        label: 'Model',
        value: _nonEmpty(data.model, fallback: 'Imagen 4'),
        values: const ['Imagen 4', 'Imagen 4 Ultra'],
      ),
    ],
    WorkflowNodeKind.generateVideo => [
      WorkflowNodeOptionGroup(
        id: 'aspectRatio',
        label: 'Ratio',
        value: _nonEmpty(data.aspectRatio, fallback: '16:9'),
        values: const ['1:1', '4:3', '16:9', '9:16'],
      ),
      WorkflowNodeOptionGroup(
        id: 'count',
        label: 'Count',
        value: 'x${data.count < 1 ? 1 : data.count}',
        values: const ['x1', 'x2', 'x4'],
      ),
      WorkflowNodeOptionGroup(
        id: 'quality',
        label: 'Quality',
        value: _nonEmpty(data.quality, fallback: '1080p'),
        values: const ['720p', '1080p', '4K'],
      ),
      WorkflowNodeOptionGroup(
        id: 'model',
        label: 'Model',
        value: _nonEmpty(data.model, fallback: 'Veo'),
        values: const ['Veo', 'Veo Fast'],
      ),
      WorkflowNodeOptionGroup(
        id: 'durationSeconds',
        label: 'Duration',
        value: '${data.durationSeconds < 1 ? 1 : data.durationSeconds}s',
        values: const ['5s', '8s', '10s'],
      ),
    ],
    WorkflowNodeKind.delay => [
      WorkflowNodeOptionGroup(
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
