/// This PC as a keel-api node (`kind: desktop`): the Keel app sends it work,
/// and it reports what its sessions do, on keel-core's shared node link.
///
/// What lives here is what makes the link run on keel-ui:
///
/// - [DesktopNodeRuntime]: the session engine ([CoreEngine]) over the same
///   `ProjectsStore` the widgets use, the node's [KeelProjection]
///   ([ProjectionHolder]) and the [NodeLink] that takes the app's tasks,
///   with the node's own `knt_` token.
/// - [KeelUiNodeHost]: how this PC runs a command the app sent, without
///   moving what the person is looking at.
/// - [DesktopKeelAi]: this PC's Keel AI, the one the app chats with
///   (`keelai.*`) and the work naming no workflow goes to. «Aceptar todo» on
///   this PC's sessions is keel-core's [NodeAutoApprove].
/// - [ServerOnlyTasks]: the task types only keel-server runs, refused here at
///   once.
/// - [DesktopNodeAdmin]: this PC under the phone's node commands (`node.*`):
///   its log and projects answered, update, restart and deploys refused
///   with why.
/// - [NodeMemoryLog]: the link's recent lines, in memory, for the Keel
///   panel's status.
///
/// Nothing here holds the token on disk: `KeelNodeCredentialsStore` (the
/// `keel_api` integration) keeps it in an owner-only file, and the link reads
/// it from memory on every call.
library;

import 'dart:async';
import 'package:keel_core/shared/shared.dart' show generateUuidV4;
import 'package:keel_core/modules/projects/service/supervised_checkout.dart';
import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_core/modules/projects/model/work_node.dart';
import 'package:keel_core/modules/projects/model/resolution_case.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier, mapEquals;
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'dart:convert';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';
import 'dart:io';

import 'package:keel_core/engine/core_engine.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agent_profiles/service/agent_profiles_store.dart';
import 'package:keel_core/integrations/approval_tasks/approval_tasks.dart';
import 'package:keel_core/integrations/approvals/approvals.dart';
import 'package:keel_core/integrations/laya_forms_tasks/laya_form_tasks.dart';
import 'package:keel_core/integrations/machine/machine.dart';
import 'package:keel_core/integrations/node_admin_tasks/node_admin_tasks.dart';
import 'package:keel_core/integrations/node_keel_ai/node_keel_ai.dart';
import 'package:keel_core/integrations/node_link/node_link.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_core/protocol/keel_protocol.dart';
import 'package:http/http.dart' as http;
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_core/modules/automode/service/ticket_reader.dart';
import 'package:keel_ui/src/modules/secrets/viewmodel/secrets_viewmodel.dart';
import 'package:logger_rs/logger_rs.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:result_controller/result_controller.dart';

// El KeelApiClient del nodo es el de node_link; el de keel_api es el de la
// sesión de la persona.
import 'package:keel_ui/src/integrations/keel_api/keel_api.dart'
    hide KeelApiClient;

part 'src/desktop_keel_ai.dart';
part 'src/desktop_node_admin.dart';
part 'src/desktop_automode_tasks.dart';
part 'src/desktop_node_identity.dart';
part 'src/desktop_node_runtime.dart';
part 'src/desktop_node_snapshot.dart';
part 'src/keel_ui_node_host.dart';
part 'src/node_memory_log.dart';
part 'src/server_only_tasks.dart';

part 'src/desktop_peer_workspace.dart';
part 'src/desktop_supervisor.dart';
part 'src/supervisor_plan.dart';
part 'src/supervisor_chat.dart';

part 'src/supervisor_fleet.dart';
part 'src/supervisor_policy.dart';
part 'src/supervisor_queue.dart';
part 'src/supervisor_recovery.dart';
