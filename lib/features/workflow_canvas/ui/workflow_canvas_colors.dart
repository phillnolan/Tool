import 'package:flutter/material.dart';

import '../data/workflow_canvas_models.dart';

abstract final class SynthColors {
  static const Color appChrome = Color(0xFF171520);
  static const Color sidebar = Color(0xFF141320);
  static const Color canvas = Color(0xFF080810);
  static const Color surface = Color(0xFF241B2F);
  static const Color elevated = Color(0xFF2A2139);
  static const Color hover = Color(0x6634294F);
  static const Color border = Color(0xFF495495);
  static const Color mutedText = Color(0x99FFFFFF);
  static const Color softText = Color(0xCCB6B1B1);
  static const Color pink = Color(0xFFFF7EDB);
  static const Color coral = Color(0xFFF97E72);
  static const Color cyan = Color(0xFF03EDF9);
  static const Color mint = Color(0xFF72F1B8);
  static const Color yellow = Color(0xFFFEDE5D);
  static const Color red = Color(0xFFFE4450);
  static const Color lavender = Color(0xFFB893CE);
  static const Color purple = Color(0xFF7059AB);
}

final class WorkflowNodePalette {
  const WorkflowNodePalette({
    required this.header,
    required this.stroke,
    required this.icon,
  });

  final Color header;
  final Color stroke;
  final IconData icon;
}

WorkflowNodePalette workflowNodePalette(WorkflowNodeKind kind) {
  return switch (kind) {
    WorkflowNodeKind.prompt => const WorkflowNodePalette(
      header: Color(0xFF463465),
      stroke: Color(0xFF7059AB),
      icon: Icons.description_outlined,
    ),
    WorkflowNodeKind.promptList => const WorkflowNodePalette(
      header: Color(0xFF463465),
      stroke: Color(0xFF7059AB),
      icon: Icons.list_alt_rounded,
    ),
    WorkflowNodeKind.uploadMedia => const WorkflowNodePalette(
      header: Color(0xFF1D4151),
      stroke: Color(0xFF03EDF9),
      icon: Icons.file_upload_outlined,
    ),
    WorkflowNodeKind.geminiPrompt => const WorkflowNodePalette(
      header: Color(0xFF28483C),
      stroke: Color(0xFF72F1B8),
      icon: Icons.smart_toy_outlined,
    ),
    WorkflowNodeKind.generateImage => const WorkflowNodePalette(
      header: Color(0xFF4A234D),
      stroke: Color(0xFFFF7EDB),
      icon: Icons.image_outlined,
    ),
    WorkflowNodeKind.generateVideo => const WorkflowNodePalette(
      header: Color(0xFF4B2D24),
      stroke: Color(0xFFF97E72),
      icon: Icons.movie_creation_outlined,
    ),
    WorkflowNodeKind.mergeVideo => const WorkflowNodePalette(
      header: Color(0xFF3A2E4E),
      stroke: Color(0xFFB893CE),
      icon: Icons.merge_type_rounded,
    ),
    WorkflowNodeKind.download => const WorkflowNodePalette(
      header: Color(0xFF234345),
      stroke: Color(0xFF72F1B8),
      icon: Icons.save_alt_rounded,
    ),
    WorkflowNodeKind.delay => const WorkflowNodePalette(
      header: Color(0xFF5A4B2A),
      stroke: Color(0xFFFEDE5D),
      icon: Icons.timer_outlined,
    ),
    WorkflowNodeKind.waitForAll => const WorkflowNodePalette(
      header: Color(0xFF5A4B2A),
      stroke: Color(0xFFFEDE5D),
      icon: Icons.call_merge_rounded,
    ),
    WorkflowNodeKind.postFacebook => const WorkflowNodePalette(
      header: Color(0xFF1877F2),
      stroke: Color(0xFF8AB4F8),
      icon: Icons.facebook_outlined,
    ),
    WorkflowNodeKind.postYoutube => const WorkflowNodePalette(
      header: Color(0xFFC00000),
      stroke: Color(0xFFFF0000),
      icon: Icons.play_circle_outline_rounded,
    ),
    WorkflowNodeKind.postTiktok => const WorkflowNodePalette(
      header: Color(0xFF000000),
      stroke: Color(0xFFEE1D52),
      icon: Icons.music_note_outlined,
    ),
    WorkflowNodeKind.postInstagram => const WorkflowNodePalette(
      header: Color(0xFF000000),
      stroke: Color(0xFFEE1D52),
      icon: Icons.music_note_outlined,
    ),
    WorkflowNodeKind.frame => const WorkflowNodePalette(
      header: Color(0xFF5A4B2A),
      stroke: Color(0xFFFEDE5D),
      icon: Icons.crop_free_rounded,
    ),
  };
}

Color workflowDataTypeColor(WorkflowDataType dataType) {
  return switch (dataType) {
    WorkflowDataType.text => SynthColors.purple,
    WorkflowDataType.media => SynthColors.cyan,
    WorkflowDataType.image => Color(0xFF8AE7F8),
    WorkflowDataType.video => Color(0xFFE7952F),
    WorkflowDataType.stream => Color(0xFFA8F7B0),
  };
}
