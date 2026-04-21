import 'dart:ui';

import 'workflow_canvas_models.dart';
import 'workflow_canvas_storage_service.dart';

abstract interface class WorkflowCanvasRepository {
  WorkflowGraph loadInitialGraph();

  List<WorkflowDocument> buildDefaultWorkflows();

  Future<List<WorkflowDocument>> loadWorkflows();

  Future<void> saveWorkflows(List<WorkflowDocument> workflows);

  Future<WorkflowDocument?> importWorkflow();

  Future<String?> exportWorkflow(WorkflowDocument workflow);

  Future<WorkflowMediaAsset?> pickMediaAsset();
}

final class LocalWorkflowCanvasRepository implements WorkflowCanvasRepository {
  const LocalWorkflowCanvasRepository({
    this.storageService = const WorkflowCanvasStorageService(),
  });

  final WorkflowCanvasStorageService storageService;

  @override
  List<WorkflowDocument> buildDefaultWorkflows() {
    final now = DateTime.now();
    return [
      WorkflowDocument(
        id: 'workflow-main',
        name: 'Untitled Workflow',
        graph: loadInitialGraph(),
        updatedAt: now,
      ),
      WorkflowDocument(
        id: 'workflow-empty',
        name: 'Draft Workflow',
        graph: const WorkflowGraph(nodes: [], connections: []),
        updatedAt: now,
      ),
      WorkflowDocument(
        id: 'workflow-publish',
        name: 'Publish Flow',
        graph: const WorkflowGraph(
          nodes: [
            WorkflowNode(
              id: 'publish-video',
              kind: WorkflowNodeKind.uploadMedia,
              title: 'Upload Media',
              position: Offset(180, 260),
              size: Size(300, 180),
              inputPorts: [],
              outputPorts: [
                WorkflowPort(
                  id: 'media',
                  label: 'video',
                  direction: WorkflowPortDirection.output,
                  dataType: WorkflowDataType.video,
                ),
              ],
              data: WorkflowNodeData(
                mediaAsset: WorkflowMediaAsset(
                  path: '',
                  name: 'Video nguon',
                  kind: WorkflowMediaKind.video,
                ),
              ),
              bodyLines: ['Video nguon can dang.'],
            ),
            WorkflowNode(
              id: 'publish-caption',
              kind: WorkflowNodeKind.prompt,
              title: 'Text / Prompt',
              position: Offset(180, 520),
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
              data: WorkflowNodeData(text: 'Caption ngan gon cho bai dang.'),
              bodyLines: ['Caption ngan gon cho bai dang.'],
            ),
            WorkflowNode(
              id: 'publish-youtube',
              kind: WorkflowNodeKind.postYoutube,
              title: 'Post YouTube',
              position: Offset(640, 380),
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
            ),
          ],
          connections: [
            WorkflowConnection(
              id: 'caption-to-youtube',
              fromNodeId: 'publish-caption',
              fromPortId: 'text',
              toNodeId: 'publish-youtube',
              toPortId: 'caption',
              dataType: WorkflowDataType.text,
            ),
          ],
        ),
        updatedAt: now,
      ),
    ];
  }

  @override
  Future<List<WorkflowDocument>> loadWorkflows() async {
    final workflows = await storageService.readAutosavedWorkflows();
    if (workflows == null || workflows.isEmpty) {
      return buildDefaultWorkflows();
    }
    return workflows;
  }

  @override
  Future<void> saveWorkflows(List<WorkflowDocument> workflows) {
    return storageService.writeAutosavedWorkflows(workflows);
  }

  @override
  Future<WorkflowDocument?> importWorkflow() {
    return storageService.importWorkflow();
  }

  @override
  Future<String?> exportWorkflow(WorkflowDocument workflow) {
    return storageService.exportWorkflow(workflow);
  }

  @override
  Future<WorkflowMediaAsset?> pickMediaAsset() {
    return storageService.pickMediaAsset();
  }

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
          data: WorkflowNodeData(
            text:
                'A compact product film with neon light,\n'
                'fast editorial pacing, and premium detail.',
          ),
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
              label: 'image',
              direction: WorkflowPortDirection.output,
              dataType: WorkflowDataType.image,
            ),
          ],
          data: WorkflowNodeData(
            mediaAsset: WorkflowMediaAsset(
              path: '',
              name: 'Reference image A',
              kind: WorkflowMediaKind.image,
            ),
          ),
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
              label: 'image',
              direction: WorkflowPortDirection.output,
              dataType: WorkflowDataType.image,
            ),
          ],
          data: WorkflowNodeData(
            mediaAsset: WorkflowMediaAsset(
              path: '',
              name: 'Reference image B',
              kind: WorkflowMediaKind.image,
            ),
          ),
          bodyLines: ['Nhan de Upload Media'],
        ),
        WorkflowNode(
          id: 'gemini-copy',
          kind: WorkflowNodeKind.geminiPrompt,
          title: 'Generated Prompt',
          position: Offset(620, 330),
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
              id: 'image-1',
              label: 'image 1',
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
            aspectRatio: '1:1',
            quality: '4K',
            count: 2,
          ),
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
          data: WorkflowNodeData(
            model: 'Veo',
            aspectRatio: '16:9',
            quality: '1080p',
            count: 1,
            durationSeconds: 5,
          ),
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
      ],
      connections: [
        WorkflowConnection(
          id: 'prompt-to-gemini',
          fromNodeId: 'prompt-brief',
          fromPortId: 'text',
          toNodeId: 'gemini-copy',
          toPortId: 'prompt',
          dataType: WorkflowDataType.text,
        ),
        WorkflowConnection(
          id: 'upload-a-to-gemini',
          fromNodeId: 'upload-reference-a',
          fromPortId: 'media',
          toNodeId: 'gemini-copy',
          toPortId: 'image-1',
          dataType: WorkflowDataType.image,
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
          toPortId: 'image-1',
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
          toPortId: 'input',
          dataType: WorkflowDataType.video,
        ),
      ],
    );
  }
}
