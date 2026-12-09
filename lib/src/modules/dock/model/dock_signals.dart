import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/workflows/model/workflow.dart';

/// Lo que la insignia de «Flow» en la barra de herramientas tiene que decir.
enum FlowSignal {
  /// No hay sesión con flujo abierta: sin insignia.
  none,

  /// Hay un flujo y no está corriendo un turno: sin insignia.
  idle,

  /// Un paso está corriendo: punto dorado latiendo.
  running,

  /// Un permiso, una decisión o un plan te esperan: «!» rojo.
  needsYou,
}

/// Qué muestra la vista «Flow», resuelto por [DockViewModel.flowContent].
/// Transitorio: no se serializa.
sealed class FlowContent {
  const FlowContent();
}

/// No hay una sesión de proyecto abierta.
class FlowNoSession extends FlowContent {
  const FlowNoSession({this.project});

  final Project? project;
}

/// Hay sesión, pero no corre un flujo.
class FlowWithoutWorkflow extends FlowContent {
  const FlowWithoutWorkflow({required this.project, required this.session});

  final Project project;
  final Session session;
}

/// Una sesión con su flujo.
class FlowRunning extends FlowContent {
  const FlowRunning({
    required this.project,
    required this.session,
    required this.workflow,
    required this.members,
    required this.needsYou,
  });

  final Project project;
  final Session session;
  final Workflow workflow;
  final List<AgentProfile> members;

  /// Lo que te espera para seguir, o null si nada.
  final NeedsYou? needsYou;
}

/// Qué tipo de espera es: decide el título y los botones de la tarjeta.
enum NeedsYouKind {
  /// Un turno suspendido pidiendo una tool: permitir o denegar.
  turnPermission,

  /// Una decisión del motor de tipo permiso: una vez, la sesión, o denegar.
  decisionPermission,

  /// Una aprobación de un paso: aprobar o rechazar.
  approval,

  /// Una pregunta abierta: se contesta en el chat.
  question,

  /// Un plan listo: implementar o seguir planificando.
  plan,
}

/// Lo que te espera en la sesión, ya elegido entre todo lo pendiente.
class NeedsYou {
  const NeedsYou({required this.kind, required this.text, this.decisionId});

  final NeedsYouKind kind;
  final String text;

  /// La decisión a contestar, para las esperas que vienen del motor.
  final String? decisionId;
}

extension SessionShortTitle on Session {
  /// El título para un chip angosto: el ticket primero si lo trae.
  String get shortTitle =>
      RegExp(r'[A-Z][A-Z0-9]+-\d+').firstMatch(title)?.group(0) ?? title;
}
