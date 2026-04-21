import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_canvas_models.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_canvas_storage_service.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_node_templates.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_colors.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_provider.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_state.dart';
import 'package:workflow_tool/main.dart';

void main() {
  testWidgets('renders workflow canvas shell', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    expect(find.text('Workflow AI Gia Re'), findsOneWidget);
    expect(find.text('Builder'), findsOneWidget);
    expect(find.text('Chay Workflow'), findsOneWidget);
    expect(find.text('Generate Image'), findsWidgets);
    expect(
      find.text('A compact product film with neon light,'),
      findsOneWidget,
    );
  });

  test('zoomAt keeps the cursor over the same canvas point', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    final before = container.read(workflowCanvasProvider);
    const focalPoint = Offset(420, 240);
    final canvasPointBefore = before.screenToCanvas(focalPoint);

    notifier.zoomAt(focalPoint, 1.4);

    final after = container.read(workflowCanvasProvider);
    final canvasPointAfter = after.screenToCanvas(focalPoint);
    expect(after.scale, greaterThan(before.scale));
    expect((canvasPointAfter - canvasPointBefore).distance, lessThan(0.0001));
  });

  test('zoomAt clamps to far-out and near-in bounds', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);

    notifier.zoomAt(const Offset(420, 240), 0.00001);
    expect(
      container.read(workflowCanvasProvider).scale,
      WorkflowCanvasState.minScale,
    );

    notifier.zoomAt(const Offset(420, 240), 1000);
    expect(
      container.read(workflowCanvasProvider).scale,
      WorkflowCanvasState.maxScale,
    );
  });

  test('marquee selection selects nodes intersecting the drag rectangle', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    final state = container.read(workflowCanvasProvider);
    final firstNode = state.nodes.first;
    final start = state.canvasToScreen(
      firstNode.position - const Offset(12, 12),
    );
    final end = state.canvasToScreen(firstNode.position + const Offset(80, 80));

    notifier.beginSelection(start);
    notifier.updateSelection(end);

    final selectingState = container.read(workflowCanvasProvider);
    expect(selectingState.selectedNodeIds, contains(firstNode.id));

    notifier.endSelection();
    expect(container.read(workflowCanvasProvider).selectionRect, isNull);
  });

  test('visible node query culls offscreen canvas nodes', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final state = container.read(workflowCanvasProvider);
    final firstNode = state.nodes.first;
    final visibleNodes = state.queryVisibleNodes(firstNode.rect.inflate(1));

    expect(visibleNodes.map((node) => node.id), contains(firstNode.id));
    expect(visibleNodes.length, lessThan(state.nodes.length));
    expect(state.nodeAtCanvasPosition(firstNode.rect.center)?.id, firstNode.id);
  });

  test('node visibility can distinguish full and partial viewport hits', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final state = container.read(workflowCanvasProvider);
    final firstNode = state.nodes.first;
    final fullViewport = firstNode.rect.inflate(1);
    final partialViewport = Rect.fromLTWH(
      firstNode.rect.left + firstNode.rect.width / 2,
      firstNode.rect.top,
      firstNode.rect.width,
      firstNode.rect.height,
    );

    expect(state.isNodeFullyVisible(firstNode, fullViewport), isTrue);
    expect(state.queryVisibleNodes(partialViewport), contains(firstNode));
    expect(state.isNodeFullyVisible(firstNode, partialViewport), isFalse);
  });

  test('every node kind has creation defaults and visual palette', () {
    for (final kind in WorkflowNodeKind.values) {
      final template = workflowNodeTemplate(kind);
      final palette = workflowNodePalette(kind);

      expect(template.kind, kind);
      expect(template.title, isNotEmpty);
      expect(template.size.width, greaterThan(0));
      expect(template.size.height, greaterThan(0));
      expect(palette.header, isA<Color>());
      expect(palette.stroke, isA<Color>());
      expect(palette.icon, isA<IconData>());
    }
  });

  test('addNode creates and selects a new workflow node', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.applyInitialViewport(const Size(1400, 900));
    final before = container.read(workflowCanvasProvider);

    notifier.addNode(WorkflowNodeKind.delay);

    final after = container.read(workflowCanvasProvider);
    final createdNode = after.nodes.last;
    expect(after.nodes, hasLength(before.nodes.length + 1));
    expect(createdNode.kind, WorkflowNodeKind.delay);
    expect(after.selectedNodeIds, equals({createdNode.id}));
    expect(createdNode.inputPorts, isNotEmpty);
    expect(createdNode.outputPorts, isNotEmpty);
  });

  test('nodes can be created outside the old finite canvas bounds', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.delay, const Offset(-500, -400));

    final node = container.read(workflowCanvasProvider).nodes.single;
    expect(node.position.dx, lessThan(0));
    expect(node.position.dy, lessThan(0));
  });

  test('workflow JSON should round-trip graph data', () {
    final service = const WorkflowCanvasStorageService();
    final workflow = WorkflowDocument(
      id: 'workflow-test',
      name: 'Round Trip',
      graph: WorkflowGraph(
        nodes: [
          workflowNodeTemplate(
            WorkflowNodeKind.prompt,
          ).createNode(id: 'prompt-test', position: const Offset(20, 40)),
        ],
        connections: const [],
      ),
      updatedAt: DateTime.utc(2026),
    );

    final encoded = service.encodeWorkflowList([workflow]);
    final decoded = service.decodeWorkflowList(encoded);

    expect(decoded.single.id, workflow.id);
    expect(decoded.single.name, workflow.name);
    expect(decoded.single.graph.nodes.single.kind, WorkflowNodeKind.prompt);
    expect(decoded.single.graph.nodes.single.position, const Offset(20, 40));
  });

  test('workflow selection should isolate canvas graphs', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    final originalWorkflowId = container
        .read(workflowCanvasProvider)
        .activeWorkflowId;

    notifier.createWorkflow();
    final newWorkflowId = container
        .read(workflowCanvasProvider)
        .activeWorkflowId;
    notifier.addNodeAt(WorkflowNodeKind.delay, const Offset(500, 500));
    expect(container.read(workflowCanvasProvider).nodes, hasLength(1));

    notifier.selectWorkflow(originalWorkflowId);
    expect(
      container.read(workflowCanvasProvider).activeWorkflowId,
      originalWorkflowId,
    );
    expect(container.read(workflowCanvasProvider).nodes, isNotEmpty);

    notifier.selectWorkflow(newWorkflowId);
    final newWorkflowState = container.read(workflowCanvasProvider);
    expect(newWorkflowState.nodes, hasLength(1));
    expect(newWorkflowState.nodes.single.kind, WorkflowNodeKind.delay);
  });

  test('connection drag should connect compatible ports only', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(160, 180));
    notifier.addNodeAt(WorkflowNodeKind.geminiPrompt, const Offset(620, 180));

    final state = container.read(workflowCanvasProvider);
    final prompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.prompt,
    );
    final gemini = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.geminiPrompt,
    );
    final output = WorkflowPortRef(
      nodeId: prompt.id,
      portId: 'text',
      direction: WorkflowPortDirection.output,
      dataType: WorkflowDataType.text,
    );
    final input = WorkflowPortRef(
      nodeId: gemini.id,
      portId: 'text',
      direction: WorkflowPortDirection.input,
      dataType: WorkflowDataType.text,
    );

    notifier.beginConnectionDrag(output, Offset.zero);
    notifier.endConnectionDrag(input);

    final connectedState = container.read(workflowCanvasProvider);
    expect(connectedState.connections, hasLength(1));
    expect(connectedState.connections.single.fromNodeId, prompt.id);
    expect(connectedState.connections.single.toNodeId, gemini.id);
  });

  test(
    'copySelectedNodesForDrag should duplicate selected nodes and links',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(workflowCanvasProvider.notifier);
      final state = container.read(workflowCanvasProvider);
      final prompt = state.nodes.firstWhere(
        (node) => node.id == 'prompt-brief',
      );
      final gemini = state.nodes.firstWhere((node) => node.id == 'gemini-copy');

      notifier.selectNode(prompt.id);
      notifier.selectNode(gemini.id, additive: true);
      notifier.copySelectedNodesForDrag();

      final copiedState = container.read(workflowCanvasProvider);
      expect(copiedState.nodes.length, state.nodes.length + 2);
      expect(copiedState.connections.length, state.connections.length + 1);
      expect(copiedState.selectedNodeIds, hasLength(2));
    },
  );

  test(
    'runActiveWorkflow should mark nodes successful after execution',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(workflowCanvasProvider.notifier);
      await notifier.runActiveWorkflow();

      final state = container.read(workflowCanvasProvider);
      expect(state.isRunning, isFalse);
      for (final node in state.nodes) {
        expect(state.nodeRunStatuses[node.id], WorkflowNodeRunStatus.success);
      }
    },
  );
}
