import 'dart:ui';

enum WorkflowNodeKind {
  prompt,
  promptList,
  uploadMedia,
  geminiPrompt,
  generateImage,
  generateVideo,
  mergeVideo,
  download,
  delay,
  waitForAll,
  postFacebook,
  postYoutube,
  postTiktok,
  postInstagram,
  frame,
}

enum WorkflowPortDirection { input, output }

enum WorkflowDataType { text, media, image, video, stream }

final class WorkflowPort {
  const WorkflowPort({
    required this.id,
    required this.label,
    required this.direction,
    required this.dataType,
    this.isOptional = false,
  });

  final String id;
  final String label;
  final WorkflowPortDirection direction;
  final WorkflowDataType dataType;
  final bool isOptional;
}

final class WorkflowNode {
  const WorkflowNode({
    required this.id,
    required this.kind,
    required this.title,
    required this.position,
    required this.size,
    required this.inputPorts,
    required this.outputPorts,
    this.bodyLines = const [],
    this.chips = const [],
    this.warning,
    this.footer,
  });

  final String id;
  final WorkflowNodeKind kind;
  final String title;
  final Offset position;
  final Size size;
  final List<WorkflowPort> inputPorts;
  final List<WorkflowPort> outputPorts;
  final List<String> bodyLines;
  final List<String> chips;
  final String? warning;
  final String? footer;

  Rect get rect => position & size;

  WorkflowNode copyWith({Offset? position}) {
    return WorkflowNode(
      id: id,
      kind: kind,
      title: title,
      position: position ?? this.position,
      size: size,
      inputPorts: inputPorts,
      outputPorts: outputPorts,
      bodyLines: bodyLines,
      chips: chips,
      warning: warning,
      footer: footer,
    );
  }
}

final class WorkflowConnection {
  const WorkflowConnection({
    required this.id,
    required this.fromNodeId,
    required this.fromPortId,
    required this.toNodeId,
    required this.toPortId,
    required this.dataType,
  });

  final String id;
  final String fromNodeId;
  final String fromPortId;
  final String toNodeId;
  final String toPortId;
  final WorkflowDataType dataType;
}

final class WorkflowGraph {
  const WorkflowGraph({required this.nodes, required this.connections});

  final List<WorkflowNode> nodes;
  final List<WorkflowConnection> connections;
}
