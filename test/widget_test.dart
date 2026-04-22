import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_canvas_models.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_canvas_storage_service.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_node_templates.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_colors.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_layout.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_provider.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_state.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/widgets/workflow_canvas_view.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/widgets/workflow_node_card.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/widgets/workflow_node_edit_dialogs.dart';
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
    expect(find.text('Khung Nhom'), findsNothing);
    expect(find.byType(WorkflowCanvasView), findsOneWidget);
    expect(find.byType(ListView), findsNWidgets(2));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Tooltip &&
            widget.message == 'Tao anh tu prompt va cac anh tham chieu.',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Tooltip &&
            (widget.message?.contains('Drag or click') ?? false),
      ),
      findsNothing,
    );

    final canvasTopLeft = tester.getTopLeft(find.byType(WorkflowCanvasView));
    expect(canvasTopLeft.dx, closeTo(256, 0.1));
    expect(canvasTopLeft.dy, closeTo(124, 0.1));
  });

  testWidgets('delay integer dialog saves without lifecycle assertions', (
    WidgetTester tester,
  ) async {
    int? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                result = await showWorkflowIntegerDialog(
                  context: context,
                  title: 'Delay',
                  label: 'Seconds',
                  initialValue: 5,
                );
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '12');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(result, 12);
    expect(tester.takeException(), isNull);
  });

  testWidgets('delete key removes the selected node', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MyApp)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    final nodeId = container.read(workflowCanvasProvider).nodes.first.id;

    notifier.selectNode(nodeId);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();

    final state = container.read(workflowCanvasProvider);
    expect(state.nodes.any((node) => node.id == nodeId), isFalse);
    expect(
      state.connections.any(
        (connection) =>
            connection.fromNodeId == nodeId || connection.toNodeId == nodeId,
      ),
      isFalse,
    );
    expect(state.selectedNodeIds, isEmpty);
  });

  testWidgets('ctrl z restores the last deleted node', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1600, 900));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MyApp)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    final nodeId = container.read(workflowCanvasProvider).nodes.first.id;

    notifier.selectNode(nodeId);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();

    expect(
      container
          .read(workflowCanvasProvider)
          .nodes
          .any((node) => node.id == nodeId),
      isFalse,
    );
    expect(container.read(workflowCanvasProvider).canUndo, isTrue);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    final state = container.read(workflowCanvasProvider);
    expect(state.nodes.any((node) => node.id == nodeId), isTrue);
    expect(state.selectedNodeIds, contains(nodeId));
    expect(state.canUndo, isFalse);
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

  testWidgets('canvas zoom controls update the viewport scale', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final initialScale = container.read(workflowCanvasProvider).scale;

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();

    final zoomedInState = container.read(workflowCanvasProvider);
    expect(zoomedInState.scale, greaterThan(initialScale));
    expect(zoomedInState.selectionRect, isNull);
    expect(zoomedInState.interaction, WorkflowCanvasInteraction.idle);

    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pump();

    final zoomedOutState = container.read(workflowCanvasProvider);
    expect(zoomedOutState.scale, lessThan(zoomedInState.scale));
    expect(zoomedOutState.selectionRect, isNull);
    expect(zoomedOutState.interaction, WorkflowCanvasInteraction.idle);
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

  test('node templates start without removed helper content', () {
    final prompt = workflowNodeTemplate(WorkflowNodeKind.prompt);
    final generatedPrompt = workflowNodeTemplate(WorkflowNodeKind.geminiPrompt);
    final mergeVideo = workflowNodeTemplate(WorkflowNodeKind.mergeVideo);
    final download = workflowNodeTemplate(WorkflowNodeKind.download);
    final wait = workflowNodeTemplate(WorkflowNodeKind.waitForAll);

    expect(prompt.bodyLines, isEmpty);
    expect(prompt.footer, isNull);
    expect(generatedPrompt.bodyLines, isEmpty);
    expect(mergeVideo.footer, isNull);
    expect(download.chips, isEmpty);
    expect(download.footer, isNull);
    expect(wait.chips, isEmpty);
    expect(wait.footer, isNull);
  });

  test('default workflow normalizes removed node helper content', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final state = container.read(workflowCanvasProvider);
    final generatedPrompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.geminiPrompt,
    );
    final mergeVideo = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.mergeVideo,
    );
    final download = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.download,
    );

    expect(generatedPrompt.bodyLines, isEmpty);
    expect(mergeVideo.footer, isNull);
    expect(download.chips, isEmpty);
    expect(download.footer, isNull);
  });

  testWidgets('node content is laid out below port rows', (
    WidgetTester tester,
  ) async {
    final template = workflowNodeTemplate(WorkflowNodeKind.geminiPrompt);
    final draft = template
        .createNode(id: 'generated-prompt-layout', position: Offset.zero)
        .copyWith(
          inputPorts: const [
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
            WorkflowPort(
              id: 'image-3',
              label: 'image 3',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.image,
              isOptional: true,
            ),
            WorkflowPort(
              id: 'image-4',
              label: 'image 4',
              direction: WorkflowPortDirection.input,
              dataType: WorkflowDataType.image,
              isOptional: true,
            ),
          ],
          bodyLines: const ['Node preview content.'],
          chips: const ['Gemini Pro'],
          data: const WorkflowNodeData(model: 'Gemini Pro'),
        );
    final node = draft.copyWith(
      size: workflowFittedNodeSize(draft, minimumSize: template.size),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: node.size.width,
              height: node.size.height,
              child: WorkflowNodeCard(
                node: node,
                isSelected: false,
                isHovered: false,
                runStatus: WorkflowNodeRunStatus.idle,
              ),
            ),
          ),
        ),
      ),
    );

    final lastPortBottom = tester.getBottomLeft(find.text('image 4 (opt)')).dy;
    final bodyTop = tester.getTopLeft(find.text('Node preview content.')).dy;
    expect(bodyTop, greaterThan(lastPortBottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('prompt card scrolls very long text without overflow', (
    WidgetTester tester,
  ) async {
    final template = workflowNodeTemplate(WorkflowNodeKind.prompt);
    final node = template
        .createNode(id: 'prompt-overflow', position: Offset.zero)
        .copyWith(
          bodyLines: [List.filled(70, 'Noi dung prompt dai').join(' ')],
          size: template.size,
        );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: node.size.width,
              height: node.size.height,
              child: WorkflowNodeCard(
                node: node,
                isSelected: false,
                isHovered: false,
                runStatus: WorkflowNodeRunStatus.idle,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('compact option node body scrolls instead of overflowing', (
    WidgetTester tester,
  ) async {
    final template = workflowNodeTemplate(WorkflowNodeKind.delay);
    final node = template.createNode(
      id: 'delay-compact',
      position: Offset.zero,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: node.size.width,
              height: node.size.height,
              child: WorkflowNodeCard(
                node: node,
                isSelected: false,
                isHovered: false,
                runStatus: WorkflowNodeRunStatus.idle,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('option node widens to keep long option values on one row', (
    WidgetTester tester,
  ) async {
    final template = workflowNodeTemplate(WorkflowNodeKind.generateImage);
    final node = template
        .createNode(id: 'image-options', position: Offset.zero)
        .copyWith(data: template.data.copyWith(model: 'Imagen 4 Ultra'));
    final fittedSize = workflowFittedNodeSize(node, minimumSize: template.size);
    final fittedNode = node.copyWith(size: fittedSize);

    expect(fittedSize.width, greaterThan(template.size.width));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: fittedNode.size.width,
              height: fittedNode.size.height,
              child: WorkflowNodeCard(
                node: fittedNode,
                isSelected: false,
                isHovered: false,
                runStatus: WorkflowNodeRunStatus.idle,
              ),
            ),
          ),
        ),
      ),
    );

    final optionTop = tester.getTopLeft(find.text('16:9')).dy;
    expect(tester.getTopLeft(find.text('x1')).dy, closeTo(optionTop, 0.1));
    expect(tester.getTopLeft(find.text('1080p')).dy, closeTo(optionTop, 0.1));
    expect(
      tester.getTopLeft(find.text('Imagen 4 Ultra')).dy,
      closeTo(optionTop, 0.1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('canvas node controls receive taps instead of starting drags', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();

    var state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.prompt,
      state.screenToCanvas(const Offset(420, 250)),
    );
    state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.generateImage,
      state.screenToCanvas(const Offset(420, 560)),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
    await tester.pumpAndSettle();

    var prompt = container
        .read(workflowCanvasProvider)
        .nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.prompt);
    expect(prompt.data.isCollapsed, isTrue);

    await tester.tap(find.text('16:9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4:3'));
    await tester.pumpAndSettle();

    final imageNode = container
        .read(workflowCanvasProvider)
        .nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.generateImage);
    expect(imageNode.data.aspectRatio, '4:3');
    prompt = container
        .read(workflowCanvasProvider)
        .nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.prompt);
    expect(prompt.data.isCollapsed, isTrue);
  });

  testWidgets('generated nodes ignore double click editing', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();

    const nodeSpecs = [
      (kind: WorkflowNodeKind.geminiPrompt, screenCenter: Offset(280, 280)),
      (kind: WorkflowNodeKind.generateImage, screenCenter: Offset(700, 280)),
      (kind: WorkflowNodeKind.generateVideo, screenCenter: Offset(1140, 280)),
    ];
    for (final (:kind, :screenCenter) in nodeSpecs) {
      final state = container.read(workflowCanvasProvider);
      notifier.addNodeAt(kind, state.screenToCanvas(screenCenter));
    }
    await tester.pumpAndSettle();

    final stateBefore = container.read(workflowCanvasProvider);
    final dataByKind = {
      for (final node in stateBefore.nodes) node.kind: node.data,
    };

    for (final (:kind, screenCenter: _) in nodeSpecs) {
      final state = container.read(workflowCanvasProvider);
      final node = state.nodes.firstWhere((node) => node.kind == kind);
      final tapPoint = state.canvasToScreen(node.rect.center);

      await tester.tapAt(tapPoint);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(tapPoint);
      await tester.pumpAndSettle();

      final currentNode = container
          .read(workflowCanvasProvider)
          .nodeById(node.id)!;
      expect(find.byType(AlertDialog), findsNothing);
      expect(currentNode.data, dataByKind[kind]);
    }
  });

  testWidgets('canvas paints edge nodes instead of building full node cards', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();

    var state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.prompt,
      state.screenToCanvas(const Offset(360, 260)),
    );
    state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.generateImage,
      state.screenToCanvas(const Offset(1180, 420)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WorkflowNodeCard), findsOneWidget);
  });

  testWidgets('canvas paints covered lower nodes in lightweight mode', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();

    final state = container.read(workflowCanvasProvider);
    final overlappingCenter = state.screenToCanvas(const Offset(440, 340));
    notifier
      ..addNodeAt(WorkflowNodeKind.prompt, overlappingCenter)
      ..addNodeAt(WorkflowNodeKind.generateImage, overlappingCenter);
    await tester.pumpAndSettle();

    expect(find.byType(WorkflowNodeCard), findsOneWidget);
  });

  testWidgets('canvas paints zoomed-out nodes in lightweight mode', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();

    notifier
      ..addNodeAt(WorkflowNodeKind.prompt, const Offset(160, 180))
      ..addNodeAt(WorkflowNodeKind.generateImage, const Offset(620, 180));
    notifier.zoomAt(const Offset(600, 400), 0.01);
    await tester.pumpAndSettle();

    expect(find.byType(WorkflowNodeCard), findsNothing);
  });

  testWidgets('dragging shift-click selected nodes moves the whole selection', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();

    var state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.prompt,
      state.screenToCanvas(const Offset(360, 260)),
    );
    state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.generateImage,
      state.screenToCanvas(const Offset(760, 260)),
    );
    await tester.pumpAndSettle();

    state = container.read(workflowCanvasProvider);
    final promptId = state.nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.prompt)
        .id;
    final imageId = state.nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.generateImage)
        .id;

    await tester.tapAt(
      state.canvasToScreen(state.nodeById(promptId)!.rect.center),
    );
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    state = container.read(workflowCanvasProvider);
    await tester.tapAt(
      state.canvasToScreen(state.nodeById(imageId)!.rect.center),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();

    state = container.read(workflowCanvasProvider);
    expect(state.selectedNodeIds, containsAll([promptId, imageId]));

    final beforePrompt = state.nodeById(promptId)!;
    final beforeImage = state.nodeById(imageId)!;
    const screenDelta = Offset(54, 32);
    final canvasDelta = screenDelta / state.scale;
    await tester.dragFrom(
      state.canvasToScreen(beforePrompt.rect.center),
      screenDelta,
    );
    await tester.pumpAndSettle();

    final after = container.read(workflowCanvasProvider);
    expect(
      after.nodeById(promptId)!.position.dx,
      closeTo(beforePrompt.position.dx + canvasDelta.dx, 0.001),
    );
    expect(
      after.nodeById(promptId)!.position.dy,
      closeTo(beforePrompt.position.dy + canvasDelta.dy, 0.001),
    );
    expect(
      after.nodeById(imageId)!.position.dx,
      closeTo(beforeImage.position.dx + canvasDelta.dx, 0.001),
    );
    expect(
      after.nodeById(imageId)!.position.dy,
      closeTo(beforeImage.position.dy + canvasDelta.dy, 0.001),
    );
    expect(after.selectedNodeIds, containsAll([promptId, imageId]));
  });

  testWidgets('dragging marquee-selected nodes moves the whole selection', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: WorkflowCanvasView())),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WorkflowCanvasView)),
    );
    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();

    var state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.prompt,
      state.screenToCanvas(const Offset(360, 260)),
    );
    state = container.read(workflowCanvasProvider);
    notifier.addNodeAt(
      WorkflowNodeKind.generateImage,
      state.screenToCanvas(const Offset(760, 260)),
    );
    await tester.pumpAndSettle();

    state = container.read(workflowCanvasProvider);
    final promptId = state.nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.prompt)
        .id;
    final imageId = state.nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.generateImage)
        .id;

    await tester.dragFrom(const Offset(140, 120), const Offset(820, 360));
    await tester.pumpAndSettle();

    state = container.read(workflowCanvasProvider);
    expect(state.selectedNodeIds, containsAll([promptId, imageId]));

    final beforePrompt = state.nodeById(promptId)!;
    final beforeImage = state.nodeById(imageId)!;
    const screenDelta = Offset(48, 36);
    final canvasDelta = screenDelta / state.scale;
    await tester.dragFrom(
      state.canvasToScreen(beforeImage.rect.center),
      screenDelta,
    );
    await tester.pumpAndSettle();

    final after = container.read(workflowCanvasProvider);
    expect(
      after.nodeById(promptId)!.position.dx,
      closeTo(beforePrompt.position.dx + canvasDelta.dx, 0.001),
    );
    expect(
      after.nodeById(promptId)!.position.dy,
      closeTo(beforePrompt.position.dy + canvasDelta.dy, 0.001),
    );
    expect(
      after.nodeById(imageId)!.position.dx,
      closeTo(beforeImage.position.dx + canvasDelta.dx, 0.001),
    );
    expect(
      after.nodeById(imageId)!.position.dy,
      closeTo(beforeImage.position.dy + canvasDelta.dy, 0.001),
    );
  });

  test('selectNode moves the active node to the top of z order', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(320, 260));
    final promptId = container.read(workflowCanvasProvider).nodes.single.id;
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(320, 260));

    var state = container.read(workflowCanvasProvider);
    expect(state.nodes.last.kind, WorkflowNodeKind.generateImage);

    notifier.selectNode(promptId);
    state = container.read(workflowCanvasProvider);
    final prompt = state.nodeById(promptId)!;

    expect(state.nodes.last.id, promptId);
    expect(state.nodeAtCanvasPosition(prompt.rect.center)?.id, promptId);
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
          workflowNodeTemplate(WorkflowNodeKind.prompt)
              .createNode(id: 'prompt-test', position: const Offset(20, 40))
              .copyWith(data: const WorkflowNodeData(text: 'Hello node')),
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
    expect(decoded.single.graph.nodes.single.data.text, 'Hello node');
  });

  test('workflow JSON drops legacy frame nodes and their connections', () {
    final prompt = workflowNodeTemplate(
      WorkflowNodeKind.prompt,
    ).createNode(id: 'prompt-test', position: const Offset(20, 40));
    final graph = WorkflowGraph.fromJson({
      'nodes': [
        {'id': 'legacy-frame', 'kind': 'frame'},
        prompt.toJson(),
      ],
      'connections': [
        {
          'id': 'frame-out',
          'fromNodeId': 'legacy-frame',
          'fromPortId': 'output',
          'toNodeId': 'prompt-test',
          'toPortId': 'top',
          'dataType': 'text',
        },
        {
          'id': 'frame-in',
          'fromNodeId': 'prompt-test',
          'fromPortId': 'text',
          'toNodeId': 'legacy-frame',
          'toPortId': 'input',
          'dataType': 'text',
        },
      ],
    });

    expect(graph.nodes.single.id, 'prompt-test');
    expect(graph.connections, isEmpty);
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

  test('undo restores graph edits and groups node drags', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    expect(container.read(workflowCanvasProvider).canUndo, isFalse);

    notifier.addNodeAt(WorkflowNodeKind.delay, const Offset(500, 500));
    var state = container.read(workflowCanvasProvider);
    expect(state.nodes, hasLength(1));
    expect(state.canUndo, isTrue);

    final nodeId = state.nodes.single.id;
    final originalPosition = state.nodes.single.position;
    notifier.beginNodeDrag();
    notifier.moveSelectedNodes(const Offset(82, 0));
    notifier.moveSelectedNodes(const Offset(82, 0));
    notifier.endNodeDrag();

    state = container.read(workflowCanvasProvider);
    final movedPosition = state.nodes.single.position;
    expect(movedPosition.dx, greaterThan(originalPosition.dx));
    expect(state.canUndo, isTrue);

    notifier.undo();
    state = container.read(workflowCanvasProvider);
    expect(state.nodes.single.id, nodeId);
    expect(state.nodes.single.position, originalPosition);
    expect(state.canUndo, isTrue);

    notifier.undo();
    state = container.read(workflowCanvasProvider);
    expect(state.nodes, isEmpty);
    expect(state.canUndo, isFalse);
  });

  test('workflows can be duplicated and deleted', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    final originalState = container.read(workflowCanvasProvider);
    final originalWorkflowId = originalState.activeWorkflowId;
    final originalWorkflow = originalState.activeWorkflow!;

    notifier.duplicateWorkflow(originalWorkflowId);

    final duplicatedState = container.read(workflowCanvasProvider);
    expect(
      duplicatedState.workflows,
      hasLength(originalState.workflows.length + 1),
    );
    expect(duplicatedState.activeWorkflowId, isNot(originalWorkflowId));
    expect(
      duplicatedState.activeWorkflow?.name,
      '${originalWorkflow.name} Copy',
    );
    expect(duplicatedState.nodes.length, originalWorkflow.graph.nodes.length);

    final duplicatedWorkflowId = duplicatedState.activeWorkflowId;
    notifier.deleteWorkflow(duplicatedWorkflowId);

    final deletedState = container.read(workflowCanvasProvider);
    expect(deletedState.workflows, hasLength(originalState.workflows.length));
    expect(
      deletedState.workflows.any(
        (workflow) => workflow.id == duplicatedWorkflowId,
      ),
      isFalse,
    );
    expect(deletedState.activeWorkflowId, isNot(duplicatedWorkflowId));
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
      portId: 'prompt',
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

  test('prompt node resizes to fit long multiline content', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(160, 180));
    final prompt = container.read(workflowCanvasProvider).nodes.single;
    final beforeHeight = prompt.size.height;

    notifier.updatePromptText(
      prompt.id,
      [
        'Dong mo ta rat dai can duoc hien thi day du tren node.',
        'Dong thu hai cung dai de dam bao node tu tang chieu cao.',
        'Dong thu ba khong bi cat va khong tao RenderFlex overflow.',
        'Dong thu tu tiep tuc hien thi thay vi bi rut gon.',
        'Dong thu nam van nam trong node sau khi resize.',
      ].join('\n'),
    );

    final resizedPrompt = container.read(workflowCanvasProvider).nodes.single;
    expect(resizedPrompt.size.height, greaterThan(beforeHeight));
    expect(resizedPrompt.bodyLines, hasLength(5));
  });

  test('prompt node does not show a character count footer', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(160, 180));
    final prompt = container.read(workflowCanvasProvider).nodes.single;

    notifier.updatePromptText(prompt.id, 'Mot prompt khong can dem ky tu.');

    final updatedPrompt = container.read(workflowCanvasProvider).nodes.single;
    expect(updatedPrompt.footer, isNot(contains('ky tu')));
    expect(updatedPrompt.footer, isNull);
  });

  test('prompt and upload nodes can be collapsed', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(160, 180));
    notifier.addNodeAt(WorkflowNodeKind.uploadMedia, const Offset(520, 180));

    var state = container.read(workflowCanvasProvider);
    final prompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.prompt,
    );
    final upload = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.uploadMedia,
    );

    notifier.updatePromptText(
      prompt.id,
      'Mot prompt rat dai de kiem tra trang thai thu gon cua node.',
    );
    notifier.setUploadMediaAsset(
      upload.id,
      const WorkflowMediaAsset(
        path: r'C:\tmp\reference.png',
        name: 'reference.png',
        kind: WorkflowMediaKind.image,
      ),
    );

    state = container.read(workflowCanvasProvider);
    final expandedPrompt = state.nodeById(prompt.id)!;
    final expandedUpload = state.nodeById(upload.id)!;

    notifier
      ..toggleNodeCollapsed(prompt.id)
      ..toggleNodeCollapsed(upload.id);

    final collapsedState = container.read(workflowCanvasProvider);
    final collapsedPrompt = collapsedState.nodeById(prompt.id)!;
    final collapsedUpload = collapsedState.nodeById(upload.id)!;

    expect(collapsedPrompt.data.isCollapsed, isTrue);
    expect(collapsedPrompt.size.height, lessThan(expandedPrompt.size.height));
    expect(collapsedUpload.data.isCollapsed, isTrue);
    expect(collapsedUpload.bodyLines, ['reference.png']);
    expect(collapsedUpload.chips, isEmpty);
    expect(collapsedUpload.size.height, lessThan(expandedUpload.size.height));
  });

  test('generated prompt can connect anywhere prompt output can connect', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.geminiPrompt, const Offset(160, 180));
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(620, 180));

    final state = container.read(workflowCanvasProvider);
    final generatedPrompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.geminiPrompt,
    );
    final imageNode = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.generateImage,
    );

    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: generatedPrompt.id,
        portId: 'text',
        direction: WorkflowPortDirection.output,
        dataType: WorkflowDataType.text,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: imageNode.id,
        portId: 'prompt',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.text,
      ),
    );

    final connectedState = container.read(workflowCanvasProvider);
    expect(connectedState.connections, hasLength(1));
    expect(connectedState.connections.single.fromNodeId, generatedPrompt.id);
    expect(connectedState.connections.single.toPortId, 'prompt');
  });

  test('new connection replaces the old connection on the same input', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(120, 120));
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(120, 420));
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(620, 220));

    final state = container.read(workflowCanvasProvider);
    final prompts = state.nodes
        .where((node) => node.kind == WorkflowNodeKind.prompt)
        .toList(growable: false);
    final imageNode = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.generateImage,
    );
    final firstOutput = WorkflowPortRef(
      nodeId: prompts[0].id,
      portId: 'text',
      direction: WorkflowPortDirection.output,
      dataType: WorkflowDataType.text,
    );
    final secondOutput = WorkflowPortRef(
      nodeId: prompts[1].id,
      portId: 'text',
      direction: WorkflowPortDirection.output,
      dataType: WorkflowDataType.text,
    );
    final imagePromptInput = WorkflowPortRef(
      nodeId: imageNode.id,
      portId: 'prompt',
      direction: WorkflowPortDirection.input,
      dataType: WorkflowDataType.text,
    );

    notifier
      ..beginConnectionDrag(firstOutput, Offset.zero)
      ..endConnectionDrag(imagePromptInput)
      ..beginConnectionDrag(secondOutput, Offset.zero)
      ..endConnectionDrag(imagePromptInput);

    final connectedState = container.read(workflowCanvasProvider);
    expect(connectedState.connections, hasLength(1));
    expect(connectedState.connections.single.fromNodeId, prompts[1].id);
    expect(connectedState.connections.single.toNodeId, imageNode.id);
    expect(connectedState.connections.single.toPortId, 'prompt');
  });

  test('deleteSelectedNodes removes nodes and related connections', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(120, 120));
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(620, 220));

    final state = container.read(workflowCanvasProvider);
    final prompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.prompt,
    );
    final imageNode = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.generateImage,
    );
    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: prompt.id,
        portId: 'text',
        direction: WorkflowPortDirection.output,
        dataType: WorkflowDataType.text,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: imageNode.id,
        portId: 'prompt',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.text,
      ),
    );

    notifier
      ..selectNode(prompt.id)
      ..deleteSelectedNodes();

    final afterDelete = container.read(workflowCanvasProvider);
    expect(afterDelete.nodes.any((node) => node.id == prompt.id), isFalse);
    expect(afterDelete.connections, isEmpty);
    expect(afterDelete.selectedNodeIds, isEmpty);
  });

  test('upload image can connect to generated image input dots only', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.uploadMedia, const Offset(100, 100));
    notifier.addNodeAt(WorkflowNodeKind.uploadMedia, const Offset(100, 360));
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(580, 180));

    final initialState = container.read(workflowCanvasProvider);
    final uploads = initialState.nodes
        .where((node) => node.kind == WorkflowNodeKind.uploadMedia)
        .toList(growable: false);
    final imageNode = initialState.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.generateImage,
    );
    notifier
      ..setUploadMediaAsset(
        uploads[0].id,
        const WorkflowMediaAsset(
          path: r'C:\tmp\first.png',
          name: 'first.png',
          kind: WorkflowMediaKind.image,
        ),
      )
      ..setUploadMediaAsset(
        uploads[1].id,
        const WorkflowMediaAsset(
          path: r'C:\tmp\second.png',
          name: 'second.png',
          kind: WorkflowMediaKind.image,
        ),
      );

    final state = container.read(workflowCanvasProvider);
    final firstUpload = state.nodeById(uploads[0].id)!;
    final secondUpload = state.nodeById(uploads[1].id)!;
    final refreshedImageNode = state.nodeById(imageNode.id)!;

    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: firstUpload.id,
        portId: 'media',
        direction: WorkflowPortDirection.output,
        dataType: firstUpload.outputPorts.single.dataType,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: refreshedImageNode.id,
        portId: 'image-1',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.image,
      ),
    );
    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: secondUpload.id,
        portId: 'media',
        direction: WorkflowPortDirection.output,
        dataType: secondUpload.outputPorts.single.dataType,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: refreshedImageNode.id,
        portId: 'image-2',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.image,
      ),
    );

    final connectedState = container.read(workflowCanvasProvider);
    final connectedImageNode = connectedState.nodeById(imageNode.id)!;
    expect(connectedState.connections, hasLength(2));
    expect(
      connectedImageNode.inputPorts.map((port) => port.id),
      contains('image-3'),
    );
  });

  test('video upload cannot connect to generated image', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.uploadMedia, const Offset(100, 100));
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(580, 180));
    final upload = container
        .read(workflowCanvasProvider)
        .nodes
        .firstWhere((node) => node.kind == WorkflowNodeKind.uploadMedia);
    notifier.setUploadMediaAsset(
      upload.id,
      const WorkflowMediaAsset(
        path: r'C:\tmp\clip.mp4',
        name: 'clip.mp4',
        kind: WorkflowMediaKind.video,
      ),
    );

    final state = container.read(workflowCanvasProvider);
    final videoUpload = state.nodeById(upload.id)!;
    final imageNode = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.generateImage,
    );

    expect(
      state.canConnectPorts(
        WorkflowPortRef(
          nodeId: videoUpload.id,
          portId: 'media',
          direction: WorkflowPortDirection.output,
          dataType: videoUpload.outputPorts.single.dataType,
        ),
        WorkflowPortRef(
          nodeId: imageNode.id,
          portId: 'image-1',
          direction: WorkflowPortDirection.input,
          dataType: WorkflowDataType.image,
        ),
      ),
      isFalse,
    );
  });

  test('delay node creates pass-through output for each input dot', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.prompt, const Offset(100, 100));
    notifier.addNodeAt(WorkflowNodeKind.delay, const Offset(580, 180));

    final state = container.read(workflowCanvasProvider);
    final prompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.prompt,
    );
    final delay = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.delay,
    );

    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: prompt.id,
        portId: 'text',
        direction: WorkflowPortDirection.output,
        dataType: WorkflowDataType.text,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: delay.id,
        portId: 'input-1',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.stream,
      ),
    );

    final connectedDelay = container
        .read(workflowCanvasProvider)
        .nodeById(delay.id)!;
    expect(connectedDelay.inputPorts.first.dataType, WorkflowDataType.text);
    expect(connectedDelay.outputPorts.first.dataType, WorkflowDataType.text);
    expect(
      connectedDelay.inputPorts.map((port) => port.id),
      contains('input-2'),
    );
    expect(
      connectedDelay.outputPorts.map((port) => port.id),
      contains('output-2'),
    );
  });

  test('delay output connects forward using the same row data type', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.geminiPrompt, const Offset(100, 100));
    notifier.addNodeAt(WorkflowNodeKind.delay, const Offset(540, 100));
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(980, 100));

    var state = container.read(workflowCanvasProvider);
    final generatedPrompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.geminiPrompt,
    );
    final delay = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.delay,
    );

    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: generatedPrompt.id,
        portId: 'text',
        direction: WorkflowPortDirection.output,
        dataType: WorkflowDataType.text,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: delay.id,
        portId: 'input-1',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.stream,
      ),
    );

    state = container.read(workflowCanvasProvider);
    final connectedDelay = state.nodeById(delay.id)!;
    final imageNode = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.generateImage,
    );
    expect(connectedDelay.outputPorts.first.dataType, WorkflowDataType.text);

    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: connectedDelay.id,
        portId: 'output-1',
        direction: WorkflowPortDirection.output,
        dataType: WorkflowDataType.text,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: imageNode.id,
        portId: 'prompt',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.text,
      ),
    );

    final finalState = container.read(workflowCanvasProvider);
    expect(finalState.connections, hasLength(2));
    expect(finalState.connections.last.fromPortId, 'output-1');
    expect(finalState.connections.last.toPortId, 'prompt');
  });

  test('wait output connects forward using the same row data type', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(workflowCanvasProvider.notifier);
    notifier.createWorkflow();
    notifier.addNodeAt(WorkflowNodeKind.geminiPrompt, const Offset(100, 100));
    notifier.addNodeAt(WorkflowNodeKind.waitForAll, const Offset(540, 100));
    notifier.addNodeAt(WorkflowNodeKind.generateImage, const Offset(980, 100));

    var state = container.read(workflowCanvasProvider);
    final generatedPrompt = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.geminiPrompt,
    );
    final wait = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.waitForAll,
    );

    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: generatedPrompt.id,
        portId: 'text',
        direction: WorkflowPortDirection.output,
        dataType: WorkflowDataType.text,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: wait.id,
        portId: 'input-1',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.stream,
      ),
    );

    state = container.read(workflowCanvasProvider);
    final connectedWait = state.nodeById(wait.id)!;
    final imageNode = state.nodes.firstWhere(
      (node) => node.kind == WorkflowNodeKind.generateImage,
    );

    notifier.beginConnectionDrag(
      WorkflowPortRef(
        nodeId: connectedWait.id,
        portId: 'output-1',
        direction: WorkflowPortDirection.output,
        dataType: WorkflowDataType.text,
      ),
      Offset.zero,
    );
    notifier.endConnectionDrag(
      WorkflowPortRef(
        nodeId: imageNode.id,
        portId: 'prompt',
        direction: WorkflowPortDirection.input,
        dataType: WorkflowDataType.text,
      ),
    );

    final finalState = container.read(workflowCanvasProvider);
    expect(finalState.connections, hasLength(2));
    expect(finalState.connections.last.fromPortId, 'output-1');
    expect(finalState.connections.last.toPortId, 'prompt');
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
