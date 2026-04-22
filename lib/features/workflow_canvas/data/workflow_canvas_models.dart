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
}

enum WorkflowPortDirection { input, output }

enum WorkflowDataType { text, media, image, video, stream }

enum WorkflowNodeRunStatus { idle, queued, running, success, error }

enum WorkflowMediaKind { image, video }

/// Describes a local media file selected for an upload node.
final class WorkflowMediaAsset {
  const WorkflowMediaAsset({
    required this.path,
    required this.name,
    required this.kind,
  });

  final String path;
  final String name;
  final WorkflowMediaKind kind;

  WorkflowDataType get dataType {
    return switch (kind) {
      WorkflowMediaKind.image => WorkflowDataType.image,
      WorkflowMediaKind.video => WorkflowDataType.video,
    };
  }

  factory WorkflowMediaAsset.fromJson(Map<String, Object?> json) {
    return WorkflowMediaAsset(
      path: _readString(json, 'path'),
      name: _readString(json, 'name'),
      kind: _readEnum(WorkflowMediaKind.values, json['kind'], 'kind'),
    );
  }

  Map<String, Object?> toJson() {
    return {'path': path, 'name': name, 'kind': kind.name};
  }

  @override
  bool operator ==(Object other) {
    return other is WorkflowMediaAsset &&
        other.path == path &&
        other.name == name &&
        other.kind == kind;
  }

  @override
  int get hashCode => Object.hash(path, name, kind);
}

/// Stores editable node content and generation settings.
final class WorkflowNodeData {
  const WorkflowNodeData({
    this.text = '',
    this.mediaAsset,
    this.model = '',
    this.aspectRatio = '',
    this.quality = '',
    this.count = 1,
    this.durationSeconds = 5,
    this.delaySeconds = 5,
    this.downloadPath = '',
    this.isCollapsed = false,
  });

  final String text;
  final WorkflowMediaAsset? mediaAsset;
  final String model;
  final String aspectRatio;
  final String quality;
  final int count;
  final int durationSeconds;
  final int delaySeconds;
  final String downloadPath;
  final bool isCollapsed;

  factory WorkflowNodeData.fromJson(Map<String, Object?> json) {
    final media = json['mediaAsset'];
    return WorkflowNodeData(
      text: json['text'] as String? ?? '',
      mediaAsset: media == null
          ? null
          : WorkflowMediaAsset.fromJson(_readMap(media, 'mediaAsset')),
      model: json['model'] as String? ?? '',
      aspectRatio: json['aspectRatio'] as String? ?? '',
      quality: json['quality'] as String? ?? '',
      count: _readOptionalInt(json['count'], fallback: 1),
      durationSeconds: _readOptionalInt(json['durationSeconds'], fallback: 5),
      delaySeconds: _readOptionalInt(json['delaySeconds'], fallback: 5),
      downloadPath: json['downloadPath'] as String? ?? '',
      isCollapsed: json['isCollapsed'] as bool? ?? false,
    );
  }

  WorkflowNodeData copyWith({
    String? text,
    Object? mediaAsset = _WorkflowValueUnchanged.instance,
    String? model,
    String? aspectRatio,
    String? quality,
    int? count,
    int? durationSeconds,
    int? delaySeconds,
    String? downloadPath,
    bool? isCollapsed,
  }) {
    return WorkflowNodeData(
      text: text ?? this.text,
      mediaAsset: identical(mediaAsset, _WorkflowValueUnchanged.instance)
          ? this.mediaAsset
          : mediaAsset as WorkflowMediaAsset?,
      model: model ?? this.model,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      quality: quality ?? this.quality,
      count: count ?? this.count,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      delaySeconds: delaySeconds ?? this.delaySeconds,
      downloadPath: downloadPath ?? this.downloadPath,
      isCollapsed: isCollapsed ?? this.isCollapsed,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'text': text,
      'mediaAsset': mediaAsset?.toJson(),
      'model': model,
      'aspectRatio': aspectRatio,
      'quality': quality,
      'count': count,
      'durationSeconds': durationSeconds,
      'delaySeconds': delaySeconds,
      'downloadPath': downloadPath,
      'isCollapsed': isCollapsed,
    };
  }

  @override
  bool operator ==(Object other) {
    return other is WorkflowNodeData &&
        other.text == text &&
        other.mediaAsset == mediaAsset &&
        other.model == model &&
        other.aspectRatio == aspectRatio &&
        other.quality == quality &&
        other.count == count &&
        other.durationSeconds == durationSeconds &&
        other.delaySeconds == delaySeconds &&
        other.downloadPath == downloadPath &&
        other.isCollapsed == isCollapsed;
  }

  @override
  int get hashCode {
    return Object.hash(
      text,
      mediaAsset,
      model,
      aspectRatio,
      quality,
      count,
      durationSeconds,
      delaySeconds,
      downloadPath,
      isCollapsed,
    );
  }
}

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
    this.data = const WorkflowNodeData(),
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
  final WorkflowNodeData data;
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
      data: json['data'] == null
          ? const WorkflowNodeData()
          : WorkflowNodeData.fromJson(_readMap(json['data'], 'data')),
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
    WorkflowNodeData? data,
    Object? warning = _WorkflowValueUnchanged.instance,
    Object? footer = _WorkflowValueUnchanged.instance,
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
      data: data ?? this.data,
      warning: identical(warning, _WorkflowValueUnchanged.instance)
          ? this.warning
          : warning as String?,
      footer: identical(footer, _WorkflowValueUnchanged.instance)
          ? this.footer
          : footer as String?,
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
      'data': data.toJson(),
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
    final removedNodeIds = <String>{};
    final nodes = <WorkflowNode>[];
    for (final value in _readList(json['nodes'], 'nodes')) {
      final nodeJson = _readMap(value, 'nodes');
      if (nodeJson['kind'] == 'frame') {
        if (nodeJson['id'] case final String id) {
          removedNodeIds.add(id);
        }
        continue;
      }
      nodes.add(WorkflowNode.fromJson(nodeJson));
    }

    return WorkflowGraph(
      nodes: nodes,
      connections: _readList(json['connections'], 'connections')
          .map(
            (value) =>
                WorkflowConnection.fromJson(_readMap(value, 'connections')),
          )
          .where(
            (connection) =>
                !removedNodeIds.contains(connection.fromNodeId) &&
                !removedNodeIds.contains(connection.toNodeId),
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

int _readOptionalInt(Object? value, {required int fallback}) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return fallback;
}

final class _WorkflowValueUnchanged {
  const _WorkflowValueUnchanged._();

  static const instance = _WorkflowValueUnchanged._();
}
