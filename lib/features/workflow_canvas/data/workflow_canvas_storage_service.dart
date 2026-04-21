import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'workflow_canvas_models.dart';

const int workflowFileVersion = 1;

/// Handles workflow persistence at filesystem and file-dialog boundaries.
final class WorkflowCanvasStorageService {
  const WorkflowCanvasStorageService();

  Future<List<WorkflowDocument>?> readAutosavedWorkflows() async {
    final file = await _autosaveFile();
    if (!await file.exists()) {
      return null;
    }

    final contents = await file.readAsString();
    return decodeWorkflowList(contents);
  }

  Future<void> writeAutosavedWorkflows(List<WorkflowDocument> workflows) async {
    final file = await _autosaveFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(encodeWorkflowList(workflows));
  }

  Future<WorkflowDocument?> importWorkflow() async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Import workflow',
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
      lockParentWindow: true,
    );
    final path = result?.files.single.path;
    if (path == null) {
      return null;
    }

    final contents = await File(path).readAsString();
    final document = decodeWorkflowDocument(contents);
    return document.copyWith(
      id: 'workflow-${DateTime.now().microsecondsSinceEpoch}',
      updatedAt: DateTime.now(),
    );
  }

  Future<String?> exportWorkflow(WorkflowDocument workflow) async {
    final fileName = '${_safeFileName(workflow.name)}.json';
    final bytes = Uint8List.fromList(utf8.encode(encodeWorkflow(workflow)));
    return FilePicker.saveFile(
      dialogTitle: 'Export workflow',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: bytes,
      lockParentWindow: true,
    );
  }

  String encodeWorkflowList(List<WorkflowDocument> workflows) {
    return const JsonEncoder.withIndent('  ').convert({
      'version': workflowFileVersion,
      'workflows': workflows.map((workflow) => workflow.toJson()).toList(),
    });
  }

  List<WorkflowDocument> decodeWorkflowList(String contents) {
    final decoded = jsonDecode(contents);
    if (decoded case {'workflows': final List<dynamic> workflows}) {
      return workflows
          .map(
            (workflow) => WorkflowDocument.fromJson(
              Map<String, Object?>.from(workflow as Map),
            ),
          )
          .toList(growable: false);
    }
    if (decoded case {'workflow': final Map<dynamic, dynamic> workflow}) {
      return [WorkflowDocument.fromJson(Map<String, Object?>.from(workflow))];
    }
    throw const FormatException('Workflow file is missing workflow data.');
  }

  String encodeWorkflow(WorkflowDocument workflow) {
    return const JsonEncoder.withIndent(
      '  ',
    ).convert({'version': workflowFileVersion, 'workflow': workflow.toJson()});
  }

  WorkflowDocument decodeWorkflowDocument(String contents) {
    final decoded = jsonDecode(contents);
    if (decoded case {'workflow': final Map<dynamic, dynamic> workflow}) {
      return WorkflowDocument.fromJson(Map<String, Object?>.from(workflow));
    }
    if (decoded case {
      'workflows': final List<dynamic> workflows,
    } when workflows.isNotEmpty) {
      return WorkflowDocument.fromJson(
        Map<String, Object?>.from(workflows.first as Map),
      );
    }
    if (decoded is Map) {
      return WorkflowDocument.fromJson(Map<String, Object?>.from(decoded));
    }
    throw const FormatException('Workflow file is not a JSON object.');
  }

  Future<File> _autosaveFile() async {
    final supportDirectory = await getApplicationSupportDirectory();
    return File(
      '${supportDirectory.path}${Platform.pathSeparator}workflows.json',
    );
  }

  String _safeFileName(String value) {
    final sanitized = value
        .trim()
        .replaceAll(RegExp(r'[<>:"/\\|?*]+'), '-')
        .replaceAll(RegExp(r'\s+'), '-')
        .toLowerCase();
    return sanitized.isEmpty ? 'workflow' : sanitized;
  }
}
