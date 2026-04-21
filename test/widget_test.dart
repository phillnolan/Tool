import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_canvas_models.dart';
import 'package:workflow_tool/features/workflow_canvas/data/workflow_node_templates.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_colors.dart';
import 'package:workflow_tool/features/workflow_canvas/ui/workflow_canvas_provider.dart';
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
}
