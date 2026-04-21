import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workflow_canvas_notifier.dart';
import 'workflow_canvas_state.dart';

final workflowCanvasProvider =
    NotifierProvider<WorkflowCanvasNotifier, WorkflowCanvasState>(
      WorkflowCanvasNotifier.new,
    );
