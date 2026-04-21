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

enum WorkflowNodeRunStatus { idle, queued, running, success, error }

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

  factory WorkflowPort.fromJson(Map<String, Object?> json) {
    return WorkflowPort(
      id: _readString(json, 'id'),
      label: _readString(json, 'label'),
      direction: _readEnum(
        WorkflowPortDirection.values,
        json['direction'],
        'direction',
      ),
      dataType: _readEnum(
        WorkflowDataType.values,
        json['dataType'],
        'dataType',
      ),
      isOptional: json['isOptional'] as bool? ?? false,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'label': label,
      'direction': direction.name,
      'dataType': dataType.name,
      'isOptional': isOptional,
    };
  }
}

final class WorkflowPortRef {
  const WorkflowPortRef({
    required this.nodeId,
    required this.portId,
    required this.direction,
    required this.dataType,
  });

  final String nodeId;
  final String portId;
  final WorkflowPortDirection direction;
  final WorkflowDataType dataType;

  bool get isInput => direction == WorkflowPortDirection.input;

  bool get isOutput => direction == WorkflowPortDirection.output;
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

  factory WorkflowNode.fromJson(Map<String, Object?> json) {
    return WorkflowNode(
      id: _readString(json, 'id'),
      kind: _readEnum(WorkflowNodeKind.values, json['kind'], 'kind'),
      title: _readString(json, 'title'),
      position: _offsetFromJson(_readMap(json['position'], 'position')),
      size: _sizeFromJson(_readMap(json['size'], 'size')),
      inputPorts: _readList(json['inputPorts'], 'inputPorts')
          .map((value) => WorkflowPort.fromJson(_readMap(value, 'inputPorts')))
          .toList(growable: false),
      outputPorts: _readList(json['outputPorts'], 'outputPorts')
          .map((value) => WorkflowPort.fromJson(_readMap(value, 'outputPorts')))
          .toList(growable: false),
      bodyLines: _readOptionalStringList(json['bodyLines']),
      chips: _readOptionalStringList(json['chips']),
      warning: json['warning'] as String?,
      footer: json['footer'] as String?,
    );
  }

  WorkflowNode copyWith({
    String? id,
    WorkflowNodeKind? kind,
    String? title,
    Offset? position,
    Size? size,
    List<WorkflowPort>? inputPorts,
    List<WorkflowPort>? outputPorts,
    List<String>? bodyLines,
    List<String>? chips,
    String? warning,
    String? footer,
  }) {
    return WorkflowNode(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      position: position ?? this.position,
      size: size ?? this.size,
      inputPorts: inputPorts ?? this.inputPorts,
      outputPorts: outputPorts ?? this.outputPorts,
      bodyLines: bodyLines ?? this.bodyLines,
      chips: chips ?? this.chips,
      warning: warning ?? this.warning,
      footer: footer ?? this.footer,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'kind': kind.name,
      'title': title,
      'position': _offsetToJson(position),
      'size': _sizeToJson(size),
      'inputPorts': inputPorts.map((port) => port.toJson()).toList(),
      'outputPorts': outputPorts.map((port) => port.toJson()).toList(),
      'bodyLines': bodyLines,
      'chips': chips,
      'warning': warning,
      'footer': footer,
    };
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

  factory WorkflowConnection.fromJson(Map<String, Object?> json) {
    return WorkflowConnection(
      id: _readString(json, 'id'),
      fromNodeId: _readString(json, 'fromNodeId'),
      fromPortId: _readString(json, 'fromPortId'),
      toNodeId: _readString(json, 'toNodeId'),
      toPortId: _readString(json, 'toPortId'),
      dataType: _readEnum(
        WorkflowDataType.values,
        json['dataType'],
        'dataType',
      ),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'fromNodeId': fromNodeId,
      'fromPortId': fromPortId,
      'toNodeId': toNodeId,
      'toPortId': toPortId,
      'dataType': dataType.name,
    };
  }
}

final class WorkflowGraph {
  const WorkflowGraph({required this.nodes, required this.connections});

  final List<WorkflowNode> nodes;
  final List<WorkflowConnection> connections;

  factory WorkflowGraph.fromJson(Map<String, Object?> json) {
    return WorkflowGraph(
      nodes: _readList(json['nodes'], 'nodes')
          .map((value) => WorkflowNode.fromJson(_readMap(value, 'nodes')))
          .toList(growable: false),
      connections: _readList(json['connections'], 'connections')
          .map(
            (value) =>
                WorkflowConnection.fromJson(_readMap(value, 'connections')),
          )
          .toList(growable: false),
    );
  }

  WorkflowGraph copyWith({
    List<WorkflowNode>? nodes,
    List<WorkflowConnection>? connections,
  }) {
    return WorkflowGraph(
      nodes: nodes ?? this.nodes,
      connections: connections ?? this.connections,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'nodes': nodes.map((node) => node.toJson()).toList(),
      'connections': connections
          .map((connection) => connection.toJson())
          .toList(),
    };
  }
}

final class WorkflowDocument {
  const WorkflowDocument({
    required this.id,
    required this.name,
    required this.graph,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final WorkflowGraph graph;
  final DateTime updatedAt;

  factory WorkflowDocument.fromJson(Map<String, Object?> json) {
    return WorkflowDocument(
      id: _readString(json, 'id'),
      name: _readString(json, 'name'),
      graph: WorkflowGraph.fromJson(_readMap(json['graph'], 'graph')),
      updatedAt:
          DateTime.tryParse(_readString(json, 'updatedAt')) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  WorkflowDocument copyWith({
    String? id,
    String? name,
    WorkflowGraph? graph,
    DateTime? updatedAt,
  }) {
    return WorkflowDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      graph: graph ?? this.graph,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'name': name,
      'graph': graph.toJson(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

String _readString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String) {
    return value;
  }
  throw FormatException('Expected string field "$key".');
}

Map<String, Object?> _readMap(Object? value, String key) {
  if (value is Map<String, Object?>) {
    return value;
  }
  if (value is Map) {
    return Map<String, Object?>.from(value);
  }
  throw FormatException('Expected object field "$key".');
}

List<Object?> _readList(Object? value, String key) {
  if (value is List) {
    return value.cast<Object?>();
  }
  throw FormatException('Expected list field "$key".');
}

List<String> _readOptionalStringList(Object? value) {
  if (value == null) {
    return const [];
  }
  return _readList(
    value,
    'strings',
  ).whereType<String>().toList(growable: false);
}

T _readEnum<T extends Enum>(List<T> values, Object? value, String key) {
  if (value is String) {
    for (final item in values) {
      if (item.name == value) {
        return item;
      }
    }
  }
  throw FormatException('Expected enum field "$key".');
}

Offset _offsetFromJson(Map<String, Object?> json) {
  return Offset(_readDouble(json, 'dx'), _readDouble(json, 'dy'));
}

Map<String, Object?> _offsetToJson(Offset value) {
  return {'dx': value.dx, 'dy': value.dy};
}

Size _sizeFromJson(Map<String, Object?> json) {
  return Size(_readDouble(json, 'width'), _readDouble(json, 'height'));
}

Map<String, Object?> _sizeToJson(Size value) {
  return {'width': value.width, 'height': value.height};
}

double _readDouble(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is num) {
    return value.toDouble();
  }
  throw FormatException('Expected numeric field "$key".');
}
