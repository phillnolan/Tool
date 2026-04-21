import 'dart:ui';

import 'workflow_canvas_models.dart';

/// Describes the reusable defaults for creating a workflow node.
final class WorkflowNodeTemplate {
  const WorkflowNodeTemplate({
    required this.kind,
    required this.idPrefix,
    required this.title,
    required this.size,
    required this.inputPorts,
    required this.outputPorts,
    this.bodyLines = const [],
    this.chips = const [],
    this.data = const WorkflowNodeData(),
    this.warning,
    this.footer,
  });

  final WorkflowNodeKind kind;
  final String idPrefix;
  final String title;
  final Size size;
  final List<WorkflowPort> inputPorts;
  final List<WorkflowPort> outputPorts;
  final List<String> bodyLines;
  final List<String> chips;
  final WorkflowNodeData data;
  final String? warning;
  final String? footer;

  /// Creates a concrete [WorkflowNode] from this template.
  WorkflowNode createNode({required String id, required Offset position}) {
    return WorkflowNode(
      id: id,
      kind: kind,
      title: title,
      position: position,
      size: size,
      inputPorts: inputPorts,
      outputPorts: outputPorts,
      bodyLines: bodyLines,
      chips: chips,
      data: data,
      warning: warning,
      footer: footer,
    );
  }
}

/// Returns the creation template for [kind].
WorkflowNodeTemplate workflowNodeTemplate(WorkflowNodeKind kind) {
  return switch (kind) {
    WorkflowNodeKind.prompt => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.prompt,
      idPrefix: 'prompt',
      title: 'Text / Prompt',
      size: Size(320, 220),
      inputPorts: [
        WorkflowPort(
          id: 'top',
          label: 'top',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'bottom',
          label: 'bottom',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'text',
          label: 'text',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.text,
        ),
      ],
      bodyLines: ['Double click de nhap prompt.'],
      footer: 'Double click de nhap',
    ),
    WorkflowNodeKind.promptList => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.promptList,
      idPrefix: 'prompt-list',
      title: 'Prompt List',
      size: Size(330, 230),
      inputPorts: [],
      outputPorts: [
        WorkflowPort(
          id: 'text',
          label: 'text',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.text,
        ),
      ],
      bodyLines: ['Danh sach prompt theo batch.'],
      chips: ['Batch', 'Text'],
    ),
    WorkflowNodeKind.uploadMedia => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.uploadMedia,
      idPrefix: 'upload-media',
      title: 'Upload Media',
      size: Size(300, 180),
      inputPorts: [],
      outputPorts: [
        WorkflowPort(
          id: 'media',
          label: 'media',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.media,
        ),
      ],
      bodyLines: ['Double click de chon anh hoac video.'],
    ),
    WorkflowNodeKind.geminiPrompt => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.geminiPrompt,
      idPrefix: 'generated-prompt',
      title: 'Generated Prompt',
      size: Size(370, 230),
      inputPorts: [
        WorkflowPort(
          id: 'prompt',
          label: 'prompt',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'image-1',
          label: 'image 1',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.image,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'image-2',
          label: 'image 2',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.image,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'text',
          label: 'text',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.text,
        ),
      ],
      bodyLines: ['Tao prompt moi tu prompt va anh tham chieu.'],
      chips: ['Gemini'],
      data: WorkflowNodeData(model: 'Gemini'),
      footer: 'Double click de cau hinh',
    ),
    WorkflowNodeKind.generateImage => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.generateImage,
      idPrefix: 'generate-image',
      title: 'Generate Image',
      size: Size(350, 220),
      inputPorts: [
        WorkflowPort(
          id: 'prompt',
          label: 'prompt',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'image-1',
          label: 'image 1',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.image,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'image-2',
          label: 'image 2',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.image,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'image',
          label: 'image',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.image,
        ),
      ],
      data: WorkflowNodeData(
        model: 'Imagen 4',
        aspectRatio: '16:9',
        quality: '1080p',
        count: 1,
      ),
      chips: ['16:9', 'x1', '1080p', 'Imagen 4'],
    ),
    WorkflowNodeKind.generateVideo => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.generateVideo,
      idPrefix: 'generate-video',
      title: 'Generate Video',
      size: Size(380, 250),
      inputPorts: [
        WorkflowPort(
          id: 'prompt',
          label: 'prompt',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'start-frame',
          label: 'Start Frame',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.image,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'end-frame',
          label: 'End Frame',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.image,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'video',
          label: 'video',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.video,
        ),
      ],
      data: WorkflowNodeData(
        model: 'Veo',
        aspectRatio: '16:9',
        quality: '1080p',
        count: 1,
        durationSeconds: 5,
      ),
      chips: ['16:9', 'x1', '1080p', 'Fast', 'FRAME'],
    ),
    WorkflowNodeKind.mergeVideo => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.mergeVideo,
      idPrefix: 'merge-video',
      title: 'Ghep Video (Merge)',
      size: Size(330, 220),
      inputPorts: [
        WorkflowPort(
          id: 'video-1',
          label: 'video 1',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.video,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'video-2',
          label: 'video 2',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.video,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'video',
          label: 'video',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.video,
        ),
      ],
      footer: 'Ghep video lien tiep',
    ),
    WorkflowNodeKind.download => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.download,
      idPrefix: 'download',
      title: 'Download',
      size: Size(330, 210),
      inputPorts: [
        WorkflowPort(
          id: 'input',
          label: 'input',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.stream,
          isOptional: true,
        ),
      ],
      outputPorts: [],
      chips: ['Goc'],
      footer: 'Double click de nhap duong dan',
    ),
    WorkflowNodeKind.delay => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.delay,
      idPrefix: 'delay',
      title: 'Delay',
      size: Size(300, 190),
      inputPorts: [
        WorkflowPort(
          id: 'input-1',
          label: 'input 1',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.stream,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'output-1',
          label: 'output 1',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.stream,
        ),
      ],
      data: WorkflowNodeData(delaySeconds: 5),
      chips: ['5s'],
      footer: 'Cho truoc buoc tiep theo',
    ),
    WorkflowNodeKind.waitForAll => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.waitForAll,
      idPrefix: 'wait-for-all',
      title: 'Wait For All',
      size: Size(330, 220),
      inputPorts: [
        WorkflowPort(
          id: 'input-1',
          label: 'input 1',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.stream,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'output-1',
          label: 'output 1',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.stream,
        ),
      ],
      chips: ['Sync'],
      footer: 'Cho tat ca nhanh hoan tat',
    ),
    WorkflowNodeKind.postFacebook => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.postFacebook,
      idPrefix: 'post-facebook',
      title: 'Post Facebook',
      size: Size(340, 220),
      inputPorts: [
        WorkflowPort(
          id: 'video',
          label: 'video',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.video,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'caption',
          label: 'caption',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'stream-out',
          label: 'stream_out',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.stream,
        ),
      ],
      chips: ['Page', 'Reels'],
      footer: 'Dang len Facebook',
    ),
    WorkflowNodeKind.postYoutube => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.postYoutube,
      idPrefix: 'post-youtube',
      title: 'Post YouTube',
      size: Size(340, 220),
      inputPorts: [
        WorkflowPort(
          id: 'video',
          label: 'video',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.video,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'caption',
          label: 'caption',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'stream-out',
          label: 'stream_out',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.stream,
        ),
      ],
      chips: ['Shorts', 'Public'],
      footer: 'Dang len YouTube',
    ),
    WorkflowNodeKind.postTiktok => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.postTiktok,
      idPrefix: 'post-tiktok',
      title: 'Post TikTok',
      size: Size(340, 220),
      inputPorts: [
        WorkflowPort(
          id: 'video',
          label: 'video',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.video,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'caption',
          label: 'caption',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'stream-out',
          label: 'stream_out',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.stream,
        ),
      ],
      chips: ['9:16', 'Public'],
      footer: 'Dang len TikTok',
    ),
    WorkflowNodeKind.postInstagram => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.postInstagram,
      idPrefix: 'post-instagram',
      title: 'Post Instagram',
      size: Size(340, 220),
      inputPorts: [
        WorkflowPort(
          id: 'video',
          label: 'video',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.video,
          isOptional: true,
        ),
        WorkflowPort(
          id: 'caption',
          label: 'caption',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.text,
          isOptional: true,
        ),
      ],
      outputPorts: [
        WorkflowPort(
          id: 'stream-out',
          label: 'stream_out',
          direction: WorkflowPortDirection.output,
          dataType: WorkflowDataType.stream,
        ),
      ],
      chips: ['Reels', 'Public'],
      footer: 'Dang len Instagram',
    ),
    WorkflowNodeKind.frame => const WorkflowNodeTemplate(
      kind: WorkflowNodeKind.frame,
      idPrefix: 'frame',
      title: 'Khung Nhom',
      size: Size(460, 320),
      inputPorts: [],
      outputPorts: [],
      bodyLines: ['Khung gom cac node lien quan.'],
      footer: 'Keo de sap xep',
    ),
  };
}
