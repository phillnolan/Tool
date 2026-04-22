import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workflow_canvas_models.dart';
import 'workflow_canvas_colors.dart';
import 'workflow_canvas_provider.dart';
import 'widgets/workflow_canvas_view.dart';

const double _topBarHeight = 64;
const double _builderToolbarHeight = 60;
const double _workflowSidebarWidth = 256;
const double _workflowPanelHeight = 264;
const double _paletteTileWidth = 228;
const double _paletteTileHeight = 46;

class WorkflowCanvasScreen extends ConsumerStatefulWidget {
  const WorkflowCanvasScreen({super.key});

  @override
  ConsumerState<WorkflowCanvasScreen> createState() =>
      _WorkflowCanvasScreenState();
}

class _WorkflowCanvasScreenState extends ConsumerState<WorkflowCanvasScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ref.read(workflowCanvasProvider.notifier).initializeStorage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const _TopBar(),
          Expanded(
            child: Row(
              children: [
                const _WorkflowSidebar(),
                Expanded(
                  child: Column(
                    children: [
                      _BuilderToolbar(
                        workflowName:
                            ref
                                .watch(workflowCanvasProvider)
                                .activeWorkflow
                                ?.name ??
                            'Workflow',
                        nodeCount: ref.watch(
                          workflowCanvasProvider.select(
                            (state) => state.nodes.length,
                          ),
                        ),
                        selectedCount: ref.watch(
                          workflowCanvasProvider.select(
                            (state) => state.selectedNodeIds.length,
                          ),
                        ),
                        isRunning: ref.watch(
                          workflowCanvasProvider.select(
                            (state) => state.isRunning,
                          ),
                        ),
                        isSaving: ref.watch(
                          workflowCanvasProvider.select(
                            (state) => state.isSaving,
                          ),
                        ),
                        canUndo: ref.watch(
                          workflowCanvasProvider.select(
                            (state) => state.canUndo,
                          ),
                        ),
                        statusMessage: ref.watch(
                          workflowCanvasProvider.select(
                            (state) => state.lastPersistenceMessage,
                          ),
                        ),
                        onRun: () => ref
                            .read(workflowCanvasProvider.notifier)
                            .runActiveWorkflow(),
                        onUndo: () =>
                            ref.read(workflowCanvasProvider.notifier).undo(),
                      ),
                      const Expanded(child: WorkflowCanvasView()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _topBarHeight,
      color: const Color(0xFF0E0D18),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: [
          const Icon(Icons.movie_filter_rounded, color: Colors.white, size: 24),
          const SizedBox(width: 10),
          const Text(
            'Workflow AI Gia Re',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(width: 10),
          const _VersionPill(),
          const SizedBox(width: 20),
          const _NavButton(
            icon: Icons.format_list_bulleted_rounded,
            label: 'Prompt',
          ),
          const SizedBox(width: 6),
          const _NavButton(
            icon: Icons.hub_rounded,
            label: 'Builder',
            isActive: true,
          ),
          const SizedBox(width: 6),
          const _NavButton(icon: Icons.storefront_rounded, label: 'Store'),
          const Spacer(),
          const _TopAction(
            icon: Icons.home_rounded,
            label: 'Main Page',
            isActive: true,
          ),
          const SizedBox(width: 8),
          const _TopAction(icon: Icons.person_rounded, label: 'Phuc Nguyen'),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Settings',
            onPressed: () {},
            icon: const Icon(Icons.settings_rounded),
            iconSize: 19,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            visualDensity: VisualDensity.compact,
            color: SynthColors.mutedText,
          ),
        ],
      ),
    );
  }
}

class _VersionPill extends StatelessWidget {
  const _VersionPill();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SynthColors.elevated,
        border: Border.all(color: SynthColors.border.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Text(
          'v1.4.8',
          style: TextStyle(
            color: SynthColors.mutedText,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isActive ? SynthColors.purple.withValues(alpha: 0.42) : null,
        border: Border.all(
          color: isActive
              ? SynthColors.purple.withValues(alpha: 0.85)
              : Colors.transparent,
        ),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive ? Colors.white : SynthColors.mutedText,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : SynthColors.mutedText,
                fontWeight: FontWeight.w800,
                fontSize: 14,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopAction extends StatelessWidget {
  const _TopAction({
    required this.icon,
    required this.label,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isActive ? SynthColors.elevated : Colors.transparent,
        border: Border.all(color: SynthColors.border.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuilderToolbar extends StatelessWidget {
  const _BuilderToolbar({
    required this.workflowName,
    required this.nodeCount,
    required this.selectedCount,
    required this.isRunning,
    required this.isSaving,
    required this.canUndo,
    required this.onRun,
    required this.onUndo,
    this.statusMessage,
  });

  final String workflowName;
  final int nodeCount;
  final int selectedCount;
  final bool isRunning;
  final bool isSaving;
  final bool canUndo;
  final VoidCallback onRun;
  final VoidCallback onUndo;
  final String? statusMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _builderToolbarHeight,
      color: const Color(0xFF10101B),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF754FEF),
              foregroundColor: Colors.white,
              fixedSize: const Size(168, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(7),
              ),
            ),
            onPressed: isRunning ? null : onRun,
            icon: Icon(
              isRunning ? Icons.bolt_rounded : Icons.play_arrow_rounded,
            ),
            label: Text(
              isRunning ? 'Dang chay' : 'Chay Workflow',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: Text(
              workflowName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _MetricPill(
            value: '$nodeCount',
            label: 'nodes',
            color: SynthColors.purple,
          ),
          const SizedBox(width: 6),
          _MetricPill(
            value: '$selectedCount',
            label: 'selected',
            color: SynthColors.cyan,
          ),
          const Spacer(),
          if (statusMessage case final message?)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                isSaving ? 'Autosaving...' : message,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSaving ? SynthColors.yellow : SynthColors.mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Undo (Ctrl+Z)',
            onPressed: canUndo ? onUndo : null,
            icon: const Icon(Icons.undo_rounded),
            iconSize: 19,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            visualDensity: VisualDensity.compact,
            color: SynthColors.mutedText,
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Layout',
            onPressed: () {},
            icon: const Icon(Icons.view_quilt_rounded),
            iconSize: 19,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            visualDensity: VisualDensity.compact,
            color: SynthColors.mutedText,
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SynthColors.appChrome,
        border: Border.all(color: SynthColors.border.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: SynthColors.mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkflowSidebar extends ConsumerWidget {
  const _WorkflowSidebar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(workflowCanvasProvider);
    return Container(
      width: _workflowSidebarWidth,
      color: SynthColors.sidebar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              children: const [
                _SidebarSectionTitle('NODES'),
                _SidebarSectionTitle('INPUT'),
                _PaletteTile(
                  kind: WorkflowNodeKind.prompt,
                  label: 'Text / Prompt',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.uploadMedia,
                  label: 'Upload Media',
                ),
                SizedBox(height: 12),
                _SidebarSectionTitle('GENERATE'),
                _PaletteTile(
                  kind: WorkflowNodeKind.geminiPrompt,
                  label: 'Generated Prompt',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.generateImage,
                  label: 'Generate Image',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.generateVideo,
                  label: 'Generate Video',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.mergeVideo,
                  label: 'Ghep Video (Merge)',
                ),
                SizedBox(height: 12),
                _SidebarSectionTitle('FLOW'),
                _PaletteTile(kind: WorkflowNodeKind.delay, label: 'Delay'),
                _PaletteTile(
                  kind: WorkflowNodeKind.waitForAll,
                  label: 'Wait For All',
                ),
                SizedBox(height: 12),
                _SidebarSectionTitle('OUTPUT'),
                _PaletteTile(
                  kind: WorkflowNodeKind.download,
                  label: 'Download',
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0x33495495)),
          SizedBox(
            height: _workflowPanelHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(child: _SidebarSectionTitle('WORKFLOWS')),
                      _SidebarIconButton(
                        icon: Icons.add_rounded,
                        tooltip: 'New workflow',
                        onPressed: () => ref
                            .read(workflowCanvasProvider.notifier)
                            .createWorkflow(),
                      ),
                      _SidebarIconButton(
                        icon: Icons.file_upload_outlined,
                        tooltip: 'Import workflow',
                        onPressed: () => ref
                            .read(workflowCanvasProvider.notifier)
                            .importWorkflow(),
                      ),
                      _SidebarIconButton(
                        icon: Icons.file_download_outlined,
                        tooltip: 'Export active workflow',
                        onPressed: () => ref
                            .read(workflowCanvasProvider.notifier)
                            .exportActiveWorkflow(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: state.workflows.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final workflow = state.workflows[index];
                        return _WorkflowRow(
                          name: workflow.name,
                          count: '${workflow.graph.nodes.length} nodes',
                          active: workflow.id == state.activeWorkflowId,
                          onTap: () => ref
                              .read(workflowCanvasProvider.notifier)
                              .selectWorkflow(workflow.id),
                          onRename: () =>
                              _showRenameDialog(context, ref, workflow),
                          onDuplicate: () => ref
                              .read(workflowCanvasProvider.notifier)
                              .duplicateWorkflow(workflow.id),
                          onDelete: () => ref
                              .read(workflowCanvasProvider.notifier)
                              .deleteWorkflow(workflow.id),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    WorkflowDocument workflow,
  ) async {
    final controller = TextEditingController(text: workflow.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: SynthColors.surface,
          title: const Text('Rename workflow'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Workflow name'),
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (name == null) {
      return;
    }
    ref.read(workflowCanvasProvider.notifier).renameWorkflow(workflow.id, name);
  }
}

class _SidebarSectionTitle extends StatelessWidget {
  const _SidebarSectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 3),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF70779B),
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.4,
        ),
      ),
    );
  }
}

class _PaletteTile extends ConsumerWidget {
  const _PaletteTile({required this.kind, required this.label});

  final WorkflowNodeKind kind;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = workflowNodePalette(kind);
    return Draggable<WorkflowNodeKind>(
      data: kind,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: _paletteTileWidth,
          height: _paletteTileHeight,
          child: _PaletteTileVisual(
            label: label,
            palette: palette,
            isDragging: true,
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.45,
        child: _PaletteTileVisual(label: label, palette: palette),
      ),
      child: Tooltip(
        message: _paletteTileDescription(kind),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => ref.read(workflowCanvasProvider.notifier).addNode(kind),
          child: _PaletteTileVisual(label: label, palette: palette),
        ),
      ),
    );
  }
}

String _paletteTileDescription(WorkflowNodeKind kind) {
  return switch (kind) {
    WorkflowNodeKind.prompt => 'Nhap text prompt va noi input vao top/bottom.',
    WorkflowNodeKind.promptList => 'Tao danh sach prompt theo batch.',
    WorkflowNodeKind.uploadMedia => 'Chon mot anh hoac video lam input.',
    WorkflowNodeKind.geminiPrompt =>
      'Sinh prompt moi tu prompt va media tham chieu.',
    WorkflowNodeKind.generateImage =>
      'Tao anh tu prompt va cac anh tham chieu.',
    WorkflowNodeKind.generateVideo => 'Tao video tu prompt va start/end frame.',
    WorkflowNodeKind.mergeVideo => 'Ghep nhieu video theo thu tu input.',
    WorkflowNodeKind.download => 'Luu ket qua input ve may.',
    WorkflowNodeKind.delay => 'Tam dung workflow trong so giay da chon.',
    WorkflowNodeKind.waitForAll => 'Cho tat ca input san sang roi chuyen tiep.',
    WorkflowNodeKind.postFacebook => 'Dang video va caption len Facebook.',
    WorkflowNodeKind.postYoutube => 'Dang video va caption len YouTube.',
    WorkflowNodeKind.postTiktok => 'Dang video va caption len TikTok.',
    WorkflowNodeKind.postInstagram => 'Dang video va caption len Instagram.',
  };
}

class _PaletteTileVisual extends StatelessWidget {
  const _PaletteTileVisual({
    required this.label,
    required this.palette,
    this.isDragging = false,
  });

  final String label;
  final WorkflowNodePalette palette;
  final bool isDragging;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      height: _paletteTileHeight,
      decoration: BoxDecoration(
        color: SynthColors.elevated.withValues(alpha: isDragging ? 0.92 : 0.52),
        border: Border.all(color: SynthColors.border.withValues(alpha: 0.38)),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: double.infinity,
            decoration: BoxDecoration(
              color: palette.stroke,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(7),
                bottomLeft: Radius.circular(7),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Icon(palette.icon, color: palette.stroke, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: SynthColors.softText,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
    );

    if (isDragging) {
      return tile;
    }
    return Padding(padding: const EdgeInsets.only(bottom: 7), child: tile);
  }
}

class _SidebarIconButton extends StatelessWidget {
  const _SidebarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints.tightFor(width: 30, height: 30),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      iconSize: 17,
      color: SynthColors.mutedText,
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

class _WorkflowRow extends StatelessWidget {
  const _WorkflowRow({
    required this.name,
    required this.count,
    required this.onTap,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
    this.active = false,
  });

  final String name;
  final String count;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? SynthColors.elevated : Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: active
              ? SynthColors.purple
              : SynthColors.border.withValues(alpha: 0.35),
        ),
        borderRadius: BorderRadius.circular(7),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 4, 7),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                count,
                style: const TextStyle(
                  color: SynthColors.mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              _WorkflowRowIconButton(
                tooltip: 'Rename',
                onPressed: onRename,
                icon: Icons.edit_outlined,
              ),
              _WorkflowRowIconButton(
                tooltip: 'Duplicate',
                onPressed: onDuplicate,
                icon: Icons.copy_rounded,
              ),
              _WorkflowRowIconButton(
                tooltip: 'Delete',
                onPressed: onDelete,
                icon: Icons.delete_outline_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkflowRowIconButton extends StatelessWidget {
  const _WorkflowRowIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints.tightFor(width: 24, height: 24),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      iconSize: 14,
      color: SynthColors.mutedText,
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}
