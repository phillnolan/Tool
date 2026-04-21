import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workflow_canvas_repository.dart';

final workflowCanvasRepositoryProvider = Provider<WorkflowCanvasRepository>(
  (ref) => const LocalWorkflowCanvasRepository(),
);
