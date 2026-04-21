import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workflow_canvas_models.dart';
import 'workflow_canvas_colors.dart';
import 'workflow_canvas_provider.dart';
import 'widgets/workflow_canvas_view.dart';

class WorkflowCanvasScreen extends ConsumerWidget {
  const WorkflowCanvasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      height: 72,
      color: const Color(0xFF0E0D18),
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        children: [
          const Icon(Icons.movie_filter_rounded, color: Colors.white, size: 28),
          const SizedBox(width: 14),
          const Text(
            'Workflow AI Gia Re',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(width: 12),
          const _VersionPill(),
          const SizedBox(width: 28),
          const _NavButton(
            icon: Icons.format_list_bulleted_rounded,
            label: 'Prompt',
          ),
          const SizedBox(width: 8),
          const _NavButton(
            icon: Icons.hub_rounded,
            label: 'Builder',
            isActive: true,
          ),
          const SizedBox(width: 8),
          const _NavButton(icon: Icons.storefront_rounded, label: 'Store'),
          const Spacer(),
          const _TopAction(
            icon: Icons.home_rounded,
            label: 'Main Page',
            isActive: true,
          ),
          const SizedBox(width: 10),
          const _TopAction(icon: Icons.person_rounded, label: 'Phuc Nguyen'),
          const SizedBox(width: 10),
          IconButton(
            tooltip: 'Settings',
            onPressed: () {},
            icon: const Icon(Icons.settings_rounded),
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
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          'v1.4.8',
          style: TextStyle(
            color: SynthColors.mutedText,
            fontSize: 12,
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
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isActive ? Colors.white : SynthColors.mutedText,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : SynthColors.mutedText,
                fontWeight: FontWeight.w800,
                fontSize: 15,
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
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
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
  const _BuilderToolbar({required this.nodeCount, required this.selectedCount});

  final int nodeCount;
  final int selectedCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      color: const Color(0xFF10101B),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF754FEF),
              foregroundColor: Colors.white,
              fixedSize: const Size(190, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {},
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text(
              'Chay Workflow',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 16),
          _MetricPill(
            value: '$nodeCount',
            label: 'nodes',
            color: SynthColors.purple,
          ),
          const SizedBox(width: 8),
          _MetricPill(
            value: '$selectedCount',
            label: 'selected',
            color: SynthColors.cyan,
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Layout',
            onPressed: () {},
            icon: const Icon(Icons.view_quilt_rounded),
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
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: SynthColors.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkflowSidebar extends StatelessWidget {
  const _WorkflowSidebar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      color: SynthColors.sidebar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
              children: const [
                _SidebarSectionTitle('NODES'),
                _SidebarSectionTitle('INPUT'),
                _PaletteTile(
                  kind: WorkflowNodeKind.prompt,
                  label: 'Text / Prompt',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.promptList,
                  label: 'Prompt List',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.uploadMedia,
                  label: 'Upload Media',
                ),
                SizedBox(height: 16),
                _SidebarSectionTitle('GENERATE'),
                _PaletteTile(
                  kind: WorkflowNodeKind.geminiPrompt,
                  label: 'Gemini Prompt',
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
                SizedBox(height: 16),
                _SidebarSectionTitle('FLOW'),
                _PaletteTile(kind: WorkflowNodeKind.delay, label: 'Delay'),
                _PaletteTile(
                  kind: WorkflowNodeKind.waitForAll,
                  label: 'Wait For All',
                ),
                SizedBox(height: 16),
                _SidebarSectionTitle('OUTPUT'),
                _PaletteTile(
                  kind: WorkflowNodeKind.download,
                  label: 'Download',
                ),
                SizedBox(height: 16),
                _SidebarSectionTitle('PUBLISH'),
                _PaletteTile(
                  kind: WorkflowNodeKind.postFacebook,
                  label: 'Post Facebook',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.postYoutube,
                  label: 'Post YouTube',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.postTiktok,
                  label: 'Post TikTok',
                ),
                _PaletteTile(
                  kind: WorkflowNodeKind.postInstagram,
                  label: 'Post Instagram',
                ),
                SizedBox(height: 16),
                _SidebarSectionTitle('CONG CU'),
                _PaletteTile(kind: WorkflowNodeKind.frame, label: 'Khung Nhom'),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0x33495495)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                _SidebarSectionTitle('WORKFLOWS'),
                _WorkflowRow(
                  name: 'Untitled Workflow',
                  count: '9 nodes',
                  active: true,
                ),
                SizedBox(height: 8),
                _WorkflowRow(name: 'Untitled Workflow', count: '3 nodes'),
                SizedBox(height: 8),
                _WorkflowRow(name: 'Untitled Workflow', count: '15 nodes'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarSectionTitle extends StatelessWidget {
  const _SidebarSectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF70779B),
          fontSize: 13,
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        height: 52,
        child: Tooltip(
          message: 'Add $label',
          child: Material(
            color: SynthColors.elevated.withValues(alpha: 0.52),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              side: BorderSide(
                color: SynthColors.border.withValues(alpha: 0.38),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: InkWell(
              hoverColor: SynthColors.hover,
              onTap: () =>
                  ref.read(workflowCanvasProvider.notifier).addNode(kind),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: palette.stroke,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        bottomLeft: Radius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Icon(palette.icon, color: palette.stroke, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: SynthColors.softText,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkflowRow extends StatelessWidget {
  const _WorkflowRow({
    required this.name,
    required this.count,
    this.active = false,
  });

  final String name;
  final String count;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? SynthColors.elevated : Colors.transparent,
        border: Border.all(
          color: active
              ? SynthColors.purple
              : SynthColors.border.withValues(alpha: 0.35),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              count,
              style: const TextStyle(
                color: SynthColors.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
