import 'dart:async';

import 'package:flutter/services.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';

/// Qué dice el placeholder del compositor.
enum ChatComposerMode { idle, streaming, plan }

/// Qué flota sobre la conversación. Nunca dos cosas: un permiso es un turno
/// suspendido esperando respuesta, así que le gana a la decisión sobre un
/// plan, que ya terminó y puede esperar.
enum ChatFloatingCard { none, permission, planDecision }

/// Qué botones lleva el compositor a la derecha.
///
/// Con un turno corriendo y algo escrito conviven las dos intenciones
/// —detener lo que corre, o encolar lo que viene— y cada una tiene su
/// botón, en vez de uno que cambia de significado bajo el cursor.
enum ChatSendControls { send, stop, queueAndStop }

/// Lo que un mensaje muestra además de su cuerpo: el razonamiento (si hubo),
/// cuántos segundos dice «Thought for N s», y su actividad con los mismos
/// modelos que el hilo de una sesión — filas de herramienta, totales y un
/// cambio por archivo — para que los mismos widgets la dibujen acá.
class ChatMessageView {
  const ChatMessageView({
    this.reasoning,
    this.thoughtSeconds,
    this.toolRows = const [],
    this.toolTotals = const [],
    this.fileChanges = const [],
    this.parts = const [],
    this.foldKey = '',
  });

  /// Null cuando el turno no razonó o el razonamiento vino vacío.
  final String? reasoning;

  /// La duración del turno, redondeada. Null si no quedó registrada.
  final int? thoughtSeconds;

  /// Las llamadas a herramienta del turno, en orden.
  final List<ThreadToolRow> toolRows;

  /// Por categoría, de más a menos usadas.
  final List<ThreadToolTotal> toolTotals;

  /// Uno por archivo: el primer «antes» y el último «después» del turno.
  final List<ThreadFileChange> fileChanges;

  /// El cuerpo en orden: texto y tandas de herramientas.
  final List<MessageBodyPart> parts;

  /// Vacío si el turno usó pocas herramientas. Si no, la clave con la que
  /// sus tandas se pliegan y el resumen «Bash 7 · Edit 3» las abre.
  final String foldKey;
}

/// Un mensaje del hilo, listo para dibujar.
class ChatThreadEntry {
  const ChatThreadEntry({
    required this.message,
    required this.view,
    required this.canResend,
  });

  final ChatMessage message;
  final ChatMessageView view;

  /// Regenerar o reintentar solo tiene sentido sobre el final del hilo y con
  /// el agente quieto.
  final bool canResend;
}

/// El chat entero, resuelto: lo que la vista dibuja sin decidir nada.
class ChatThread {
  const ChatThread({
    required this.entries,
    required this.isLive,
    required this.composerMode,
    required this.floatingCard,
    this.liveActivity,
    this.liveReasoning,
  });

  /// Del más nuevo al más viejo, como los pide la lista invertida.
  final List<ChatThreadEntry> entries;

  /// Hay un turno corriendo: va la línea «Thinking… N s».
  final bool isLive;
  final ChatComposerMode composerMode;
  final ChatFloatingCard floatingCard;

  /// Lo que hace la herramienta que está corriendo, si hay una.
  final String? liveActivity;

  /// El razonamiento que el modelo va mostrando mientras piensa.
  final String? liveReasoning;

  bool get isEmpty => entries.isEmpty;
}

/// La ficha «Opus 5.5 · High ▾» resuelta: qué hay para elegir y qué está
/// elegido.
class ChatModelMenu {
  const ChatModelMenu({
    required this.provider,
    required this.providers,
    required this.models,
    required this.model,
    required this.modelLabel,
    required this.effort,
    required this.effortLabel,
    required this.efforts,
  });

  final AgentProvider provider;
  final List<AgentProvider> providers;
  final List<AgentModelOption> models;

  /// El alias del modelo elegido, ya resuelto contra el proveedor.
  final String model;
  final String modelLabel;
  final String effort;
  final String effortLabel;

  /// Los niveles que acepta el modelo, con su nombre.
  final List<({String alias, String label})> efforts;
}

/// Desde cuándo corre cada turno en vivo, y la hora del último tic.
class ChatLiveClockState {
  const ChatLiveClockState({this.startedAt = const {}, this.now});

  final Map<String, DateTime> startedAt;
  final DateTime? now;

  /// Segundos que lleva el turno [key]. Cero si no arrancó.
  int secondsOf(String key) {
    final start = startedAt[key];
    final at = now;
    if (start == null || at == null) return 0;
    final seconds = at.difference(start).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  ChatLiveClockState copyWith({
    Map<String, DateTime>? startedAt,
    DateTime? now,
  }) => ChatLiveClockState(
    startedAt: startedAt ?? this.startedAt,
    now: now ?? this.now,
  );
}

/// Todo lo que el chat 1:1 (y Keel AI) necesita resuelto para dibujarse:
/// el hilo ya ordenado, qué estado mostrar (vacío, pensando, error con
/// reintento), el menú de modelo, los botones de envío y el cronómetro de
/// «Thinking… N s».
///
/// Recibe el [Agent] por parámetro y no lo lee de un singleton: la ventana
/// de Keel AI corre en otro engine cuyo `AgentsService` está vacío, y el
/// agente le llega por el puente.
class ChatThreadViewModel extends ViewModel<ChatLiveClockState> {
  ChatThreadViewModel() : super(const ChatLiveClockState());

  Timer? _tick;

  final _activity = ThreadActivityReader();

  @override
  void init() => LineCountCache.addListener(_onExactLineCounts);

  @override
  void dispose() {
    _tick?.cancel();
    LineCountCache.removeListener(_onExactLineCounts);
    super.dispose();
  }

  /// An exact line count replaced the estimate a chat shows: redraw it.
  void _onExactLineCounts() => updateState(data);

  ChatThread threadOf(Agent agent) {
    final messages = agent.messages;
    final last = messages.length - 1;
    final reasoning = agent.liveReasoning;
    final activity = agent.currentActivity?.label;

    return ChatThread(
      entries: [
        for (var index = last; index >= 0; index--)
          ChatThreadEntry(
            message: messages[index],
            view: messageViewOf(messages[index]),
            canResend:
                index == last &&
                !agent.isStreaming &&
                (messages[index].role == ChatRole.assistant ||
                    messages[index].role == ChatRole.error),
          ),
      ],
      isLive: agent.isStreaming,
      composerMode: switch (agent) {
        Agent(isStreaming: true) => ChatComposerMode.streaming,
        Agent(planMode: true) => ChatComposerMode.plan,
        _ => ChatComposerMode.idle,
      },
      floatingCard: switch (agent) {
        Agent(pendingPermission: _?) => ChatFloatingCard.permission,
        Agent(planAwaitingDecision: true) => ChatFloatingCard.planDecision,
        _ => ChatFloatingCard.none,
      },
      liveActivity: activity == null || activity.isEmpty ? null : activity,
      liveReasoning: reasoning == null || reasoning.isEmpty ? null : reasoning,
    );
  }

  /// El razonamiento separado de la respuesta, su duración, y lo que el
  /// turno hizo: herramientas y archivos cambiados.
  ChatMessageView messageViewOf(ChatMessage message) {
    final reasoning = message.reasoning;
    final durationMs = message.durationMs;
    final toolRows = _activity.toolRowsOf(message);
    final foldKey = toolRows.length > ThreadActivityReader.foldAbove
        ? 'chat:${message.timestamp.microsecondsSinceEpoch}'
        : '';
    return ChatMessageView(
      reasoning: reasoning == null || reasoning.isEmpty ? null : reasoning,
      thoughtSeconds: durationMs == null ? null : (durationMs / 1000).round(),
      toolRows: toolRows,
      toolTotals: _activity.totalsOf(toolRows),
      fileChanges: _activity.fileChangesOf(message.fileEdits),
      parts: _activity.partsOf(message, foldKey: foldKey),
      foldKey: foldKey,
    );
  }

  ChatSendControls sendControlsFor({
    required bool streaming,
    required String draft,
    required int attachments,
  }) {
    final hasDraft = draft.trim().isNotEmpty || attachments > 0;
    return switch ((streaming, hasDraft)) {
      (false, _) => ChatSendControls.send,
      (true, false) => ChatSendControls.stop,
      (true, true) => ChatSendControls.queueAndStop,
    };
  }

  /// Pone [symbol] donde está el cursor, separado de la palabra anterior,
  /// con el cursor justo después: así se sigue escribiendo el nombre y la
  /// lista de sugerencias se abre igual que al tipearlo.
  TextEditingValue insertTrigger(TextEditingValue value, String symbol) {
    final text = value.text;
    final caret = value.selection.isValid
        ? value.selection.baseOffset
        : text.length;
    final needsSpace = caret > 0 && text[caret - 1].trim().isNotEmpty;
    final insertion = needsSpace ? ' $symbol' : symbol;
    return TextEditingValue(
      text: text.replaceRange(caret, caret, insertion),
      selection: TextSelection.collapsed(offset: caret + insertion.length),
    );
  }

  /// Una sugerencia de la conversación vacía: el compositor lleno con el
  /// cursor al final, para ajustarla antes de mandarla.
  TextEditingValue suggestionDraft(String text) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  /// El menú de modelo del agente. [loaded] es el catálogo del proveedor
  /// cuando ya llegó; mientras tanto, el que trae la app.
  ///
  /// Each provider runs its own CLI with its own model names: a codex agent
  /// must never be offered `sonnet`.
  ChatModelMenu modelMenuOf({
    required Agent agent,
    required List<AgentModelOption>? loaded,
    required List<AgentProvider> providers,
  }) {
    final provider = agent.provider;
    final options = loaded ?? modelOptionsFor(provider);
    final selected = initialModelFor(provider, agent.model);
    // Codex models each accept their own levels: offer those.
    final accepted = loaded?.effortsOf(agent.model) ?? const <String>[];
    final levels = accepted.isEmpty
        ? [for (final level in kEffortLevels) level.alias]
        : accepted;

    return ChatModelMenu(
      provider: provider,
      providers: providers,
      models: options.including(provider, selected),
      model: selected,
      modelLabel: options.labelOf(provider, selected),
      effort: agent.effort,
      effortLabel: effortLabel(agent.effort),
      efforts: [
        for (final level in levels) (alias: level, label: effortLabel(level)),
      ],
    );
  }

  /// Arranca el cronómetro del turno [key]. Mientras haya alguno corriendo
  /// el estado avanza una vez por segundo.
  void startClock(String key) {
    if (data.startedAt.containsKey(key)) return;
    final now = DateTime.now();
    transformStateSilently(
      (clock) =>
          clock.copyWith(startedAt: {...clock.startedAt, key: now}, now: now),
    );
    _tick ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => transformState((clock) => clock.copyWith(now: DateTime.now())),
    );
  }

  /// El turno [key] terminó: su cronómetro se descarta, y sin ninguno
  /// corriendo el tic se apaga.
  void stopClock(String key) {
    if (!data.startedAt.containsKey(key)) return;
    transformStateSilently(
      (clock) => clock.copyWith(startedAt: {...clock.startedAt}..remove(key)),
    );
    if (data.startedAt.isNotEmpty) return;
    _tick?.cancel();
    _tick = null;
  }
}

mixin ChatThreadService {
  static final ReactiveNotifier<ChatThreadViewModel> instance =
      ReactiveNotifier<ChatThreadViewModel>(ChatThreadViewModel.new);
}
