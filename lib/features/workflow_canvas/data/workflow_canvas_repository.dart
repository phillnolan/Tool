import 'dart:ui';

import 'workflow_canvas_models.dart';

abstract interface class WorkflowCanvasRepository {
  WorkflowGraph loadInitialGraph();
}

final class LocalWorkflowCanvasRepository implements WorkflowCanvasRepository {
  const LocalWorkflowCanvasRepository();

  @override
  WorkflowGraph loadInitialGraph() {
    return const WorkflowGraph(
      nodes: [
        WorkflowNode(
          id: 'prompt-brief',
          kind: WorkflowNodeKind.prompt,
          title: 'Text / Prompt',
          position: Offset(160, 240),
          size: Size(320, 220),
          inputPorts: [],
          outputPorts: [
            WorkflowPort(
              id: 'text',
              label: 'text',
              direction: WorkflowPortDirection.output,
              dataType: WorkflowDataType.text,
            ),
          ],
          bodyLines: [
            'A compact product film with neon light,',
            'fast editorial pacing, and premium detail.',
          ],
          footer: 'Thu gon',
        ),
        WorkflowNode(
          id: 'upload-reference-a',
          kind: WorkflowNodeKind.uploadMedia,
          title: 'Upload Media',
          position: Offset(160, 560),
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
          bodyLines: ['Nhan de Upload Media'],
        ),
        WorkflowNode(
          id: 'upload-reference-b',
          kind: WorkflowNodeKind.uploadMedia,
          title: 'Upload Media',
          position: Offset(560, 90),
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
          bodyLines: ['Nhan de Upload Media'],
        ),
        WorkflowNode(
          id: 'gemini-copy',
          kind: WorkflowNodeKind.geminiPrompt,
          title: 'Gemini Prompt',
          position: Offset(620, 330),
          size: Size(370, 230),
          inputPorts: [
            WorkflowPort(
              id: 'text',
              label: 'text',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.text,
              isOptional: true,
            ),
            WorkflowPort(
              id: 'media-1',
              label: 'media 1',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.media,
              isOptional: true,
            ),
            WorkflowPort(
              id: 'media-2',
              label: 'media 2',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.media,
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
          warning: 'Chua cai API Key!',
          footer: 'Double click de nhap',
        ),
        WorkflowNode(
          id: 'image-main',
          kind: WorkflowNodeKind.generateImage,
          title: 'Generate Image',
          position: Offset(1160, 420),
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
              id: 'ref-image-1',
              label: 'ref img 1',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.image,
              isOptional: true,
            ),
            WorkflowPort(
              id: 'ref-image-2',
              label: 'ref img 2',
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
          chips: ['16:9', 'x1', '1080p', 'Imagen 4'],
        ),
        WorkflowNode(
          id: 'image-variant',
          kind: WorkflowNodeKind.generateImage,
          title: 'Generate Image',
          position: Offset(1160, 820),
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
              id: 'ref-image-1',
              label: 'ref img 1',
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
          chips: ['1:1', 'x2', '4K', 'Imagen 4'],
        ),
        WorkflowNode(
          id: 'video-shot',
          kind: WorkflowNodeKind.generateVideo,
          title: 'Generate Video',
          position: Offset(1680, 580),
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
          chips: ['16:9', 'x1', '1080p', 'Fast', 'FRAME'],
        ),
        WorkflowNode(
          id: 'merge-final',
          kind: WorkflowNodeKind.mergeVideo,
          title: 'Ghep Video (Merge)',
          position: Offset(2120, 690),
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
          footer: 'Ghep 1 video lien tiep',
        ),
        WorkflowNode(
          id: 'download-final',
          kind: WorkflowNodeKind.download,
          title: 'Download',
          position: Offset(2580, 760),
          size: Size(330, 210),
          inputPorts: [
            WorkflowPort(
              id: 'stream-1',
              label: 'stream 1',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.stream,
              isOptional: true,
            ),
            WorkflowPort(
              id: 'stream-2',
              label: 'stream 2',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.stream,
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
          chips: ['Goc'],
          footer: '1 stream(s)',
        ),
      ],
      connections: [
        WorkflowConnection(
          id: 'prompt-to-gemini',
          fromNodeId: 'prompt-brief',
          fromPortId: 'text',
          toNodeId: 'gemini-copy',
          toPortId: 'text',
          dataType: WorkflowDataType.text,
        ),
        WorkflowConnection(
          id: 'upload-a-to-gemini',
          fromNodeId: 'upload-reference-a',
          fromPortId: 'media',
          toNodeId: 'gemini-copy',
          toPortId: 'media-1',
          dataType: WorkflowDataType.media,
        ),
        WorkflowConnection(
          id: 'gemini-to-image',
          fromNodeId: 'gemini-copy',
          fromPortId: 'text',
          toNodeId: 'image-main',
          toPortId: 'prompt',
          dataType: WorkflowDataType.text,
        ),
        WorkflowConnection(
          id: 'upload-b-to-image',
          fromNodeId: 'upload-reference-b',
          fromPortId: 'media',
          toNodeId: 'image-main',
          toPortId: 'ref-image-1',
          dataType: WorkflowDataType.image,
        ),
        WorkflowConnection(
          id: 'gemini-to-variant',
          fromNodeId: 'gemini-copy',
          fromPortId: 'text',
          toNodeId: 'image-variant',
          toPortId: 'prompt',
          dataType: WorkflowDataType.text,
        ),
        WorkflowConnection(
          id: 'image-to-video',
          fromNodeId: 'image-main',
          fromPortId: 'image',
          toNodeId: 'video-shot',
          toPortId: 'start-frame',
          dataType: WorkflowDataType.image,
        ),
        WorkflowConnection(
          id: 'variant-to-video',
          fromNodeId: 'image-variant',
          fromPortId: 'image',
          toNodeId: 'video-shot',
          toPortId: 'end-frame',
          dataType: WorkflowDataType.image,
        ),
        WorkflowConnection(
          id: 'video-to-merge',
          fromNodeId: 'video-shot',
          fromPortId: 'video',
          toNodeId: 'merge-final',
          toPortId: 'video-1',
          dataType: WorkflowDataType.video,
        ),
        WorkflowConnection(
          id: 'merge-to-download',
          fromNodeId: 'merge-final',
          fromPortId: 'video',
          toNodeId: 'download-final',
          toPortId: 'stream-1',
          dataType: WorkflowDataType.stream,
        ),
      ],
    );
  }
}
