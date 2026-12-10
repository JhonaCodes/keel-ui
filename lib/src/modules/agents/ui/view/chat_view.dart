import 'dart:async';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agents/model/agent_icon_colors.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_ui/src/modules/agents/service/chat_actions.dart';
import 'package:keel_core/modules/agents/service/chat_attachment_store.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_attachment_strip.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_core/integrations/chat_references/chat_references.dart';
import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_column.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_empty_state.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_live_line.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_message_bubble.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_model_chip.dart';
import 'package:keel_core/modules/agents/model/queued_message.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/queued_message_editor_dialog.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/queued_messages_panel.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/agent_status_icon.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/context_usage_ring.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/fade_in_entrance.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/permission_request_banner.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/plan_mode_toggle.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/plan_ready_banner.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/reasoning_panel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/model_catalog_viewmodel.dart';

export 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart'
    show ChatSendTone;

/// El chat 1:1 con un agente —y el de Keel AI—, conversando como Grok: la
/// respuesta como texto limpio, lo tuyo en burbuja, el modelo y el contexto
/// adentro del compositor en píldora.
class ChatView extends StatefulWidget {
  const ChatView({
    super.key,
    required this.agent,
    this.controller,
    this.emptyState,
    this.actions = const LocalChatActions(),
    this.fontScaleOverride,
    this.catalog,
    this.composerLabel,
    this.composerContext,
    this.sendTone = ChatSendTone.primary,
    this.compact = false,
    this.composerFocusNode,
  });

  final Agent agent;

  /// Where the user's intents actually execute. The default talks to this
  /// engine's [AgentsService] singleton; the dedicated assistant window
  /// swaps in an RPC bridge because its engine's singletons are empty.
  final ChatActions actions;

  /// Lets a caller that also wants to fill the composer from outside (e.g.
  /// the Assistant panel's example prompts) own the controller instead of
  /// this widget creating its own. Defaults to an internally-owned one, so
  /// every other caller is unaffected.
  final TextEditingController? controller;

  /// Font scale to use instead of this engine's settings singleton. The
  /// assistant window has no database, so its settings hold defaults only —
  /// main sends the real value with the snapshot.
  final double? fontScaleOverride;

  /// The model catalog to read instead of the shared one — for tests, so a
  /// provider switch does not ask the real CLI.
  final RemoteModelCatalog? catalog;

  /// Lo que se muestra con la conversación vacía en lugar del estado por
  /// defecto (título, contexto y tres sugerencias). Keel AI pone el suyo.
  final Widget? emptyState;

  /// La etiqueta dentro del compositor, antes del texto: «✦ Keel AI».
  final Widget? composerLabel;

  /// La ficha de contexto (ojo, qué se está mirando y ×), en la fila de la
  /// píldora antes del modelo.
  final Widget? composerContext;

  /// De qué color envía: dorado (por defecto) o en claro para Keel AI.
  final ChatSendTone sendTone;

  /// Columna angosta (Keel AI acoplado): sin encabezado propio —lo pone la
  /// columna— y radios y tamaños del compositor angosto. Las fichas de
  /// referencia y el modo plan siguen en la píldora: la fila se desliza si
  /// no entran.
  final bool compact;

  /// El foco del compositor, cuando quien monta el chat necesita moverlo
  /// (⌘L en Keel AI acoplado). Sin él, el chat usa uno propio.
  final FocusNode? composerFocusNode;

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  bool get _ownsController => widget.controller == null;

  /// El foco del compositor: una sugerencia de la conversación vacía lo
  /// llena y deja el cursor ahí.
  final FocusNode _ownComposerFocus = FocusNode();

  FocusNode get _composerFocus => widget.composerFocusNode ?? _ownComposerFocus;

  /// Images already copied into app storage, waiting to travel with the
  /// next message. Stored paths, not the originals — see
  /// [ChatAttachmentStore].
  final List<String> _attachments = [];
  final ScrollController _messageScroll = ScrollController();
  late Future<List<AgentModelOption>> _modelOptions = _loadModels();

  /// The shared catalog, unless a test handed its own.
  Future<List<AgentModelOption>> _loadModels() =>
      widget.catalog?.load(widget.agent.provider) ??
      ModelCatalogService.instance.notifier.load(widget.agent.provider);

  /// The shared catalog's providers, unless a test handed its own.
  List<AgentProvider> _providers() =>
      widget.catalog?.providers(keep: widget.agent.provider) ??
      ModelCatalogService.instance.notifier.providers(
        keep: widget.agent.provider,
      );

  /// A drag is hovering the chat, so the drop hint is showing.
  bool _isDragging = false;
  bool _atLatest = true;

  /// Cuánto ocupa el pedido de permiso que está flotando, para que el hilo
  /// le reserve ese espacio abajo. Medido y no estimado: la tarjeta cambia
  /// de alto según la variante —un permiso de tool es una línea, un cambio
  /// de catálogo son cuatro— y un número inventado deja la última burbuja
  /// tapada o un hueco vacío.
  double _permissionHeight = 0;

  @override
  void initState() {
    super.initState();
    _messageScroll.addListener(_watchMessagePosition);
  }

  @override
  void didUpdateWidget(covariant ChatView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agent.provider != widget.agent.provider) {
      _modelOptions = _loadModels();
    }
    // Contestado el permiso, el hueco que le tenía reservado el hilo se va
    // con él: si no, queda un espacio en blanco abajo hasta el próximo.
    if (widget.agent.pendingPermission == null && _permissionHeight != 0) {
      _permissionHeight = 0;
    }
  }

  @override
  void dispose() {
    _messageScroll
      ..removeListener(_watchMessagePosition)
      ..dispose();
    _ownComposerFocus.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _watchMessagePosition() {
    if (!_messageScroll.hasClients) return;
    final atLatest = _messageScroll.offset <= 24;
    if (atLatest != _atLatest) setState(() => _atLatest = atLatest);
  }

  void _goToLatest() {
    _messageScroll.animateTo(
      0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  /// Sends, or QUEUES when the agent is mid-turn — the ViewModel decides.
  /// The composer never refuses input: a correction you thought of while
  /// the model works is exactly the one worth writing down.
  void _send() {
    final text = _controller.text;
    if (text.trim().isEmpty && _attachments.isEmpty) return;
    widget.actions.sendMessage(
      widget.agent.id,
      text,
      imagePaths: [..._attachments],
    );
    _controller.clear();
    setState(_attachments.clear);
  }

  /// Una sugerencia de la conversación vacía: llena el compositor, no lo
  /// envía, y deja el cursor al final para ajustarla.
  void _fillComposer(String text) {
    _controller.value = ChatThreadService.instance.notifier.suggestionDraft(
      text,
    );
    _composerFocus.requestFocus();
  }

  Future<void> _editQueuedMessage(QueuedMessage message) async {
    final edited = await showDialog<String>(
      context: context,
      builder: (_) => QueuedMessageEditorDialog(message: message),
    );
    if (edited == null || !mounted) return;
    widget.actions.editQueuedMessage(widget.agent.id, message.id, edited);
  }

  Future<void> _deleteQueuedMessage(QueuedMessage message) async {
    widget.actions.removeQueuedMessage(widget.agent.id, message.id);
    // Los adjuntos se van con el mensaje que los traía: si no, quedan
    // ocupando disco sin nada que los nombre.
    for (final imagePath in message.imagePaths) {
      await ChatAttachmentStore.discard(imagePath);
    }
  }

  Future<void> _pickImages() async {
    final t = AppLocalizations.of(context);
    final files = await openFiles(
      acceptedTypeGroups: [
        XTypeGroup(
          label: t.fileTypeImages,
          extensions: ChatAttachmentStore.supportedExtensions.toList(),
        ),
      ],
    );
    await _attach([for (final file in files) file.path]);
  }

  Future<void> _onDropDone(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    await _attach([for (final file in details.files) file.path]);
  }

  /// Everything dropped or picked goes through here: non-images are
  /// discarded silently (a drag can carry a folder or a PDF) and the rest
  /// is copied into app storage before it is ever shown as a thumbnail.
  Future<void> _attach(List<String> paths) async {
    if (paths.isEmpty) return;
    final stored = await ChatAttachmentStore.adoptImages(paths);
    if (!mounted || stored.isEmpty) return;
    setState(() => _attachments.addAll(stored));
  }

  void _removeAttachment(String path) {
    setState(() => _attachments.remove(path));
    // Never sent, so the stored copy has no reason to survive.
    unawaited(ChatAttachmentStore.discard(path));
  }

  Future<void> _confirmAndDelete() async {
    final agent = widget.agent;
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.buttonDeleteAgent,
      body: t.deleteAgentConfirmation(agent.name),
      destructive: true,
    );

    if (confirmed) {
      widget.actions.deleteAgent(agent.id);
    }
  }

  Future<void> _toggleFullFileSystemAccess() async {
    final agent = widget.agent;
    final t = AppLocalizations.of(context);

    if (agent.fullFileSystemAccess) {
      widget.actions.setAgentFullFileSystemAccess(agent.id, false);
      return;
    }

    final confirmed = await confirmWithCard(
      context,
      title: t.filesystemAccessTitle,
      body: t.filesystemAccessBody(agent.name),
      confirmLabel: t.filesystemAccessGrant,
    );

    if (confirmed) {
      widget.actions.setAgentFullFileSystemAccess(agent.id, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    final t = AppLocalizations.of(context);
    final compact = widget.compact;
    final chat = ChatThreadService.instance.notifier;
    final thread = chat.threadOf(agent);

    // The drop area is the WHOLE chat, not just the composer: you drag a
    // screenshot at the conversation you are reading, not at a 40px input.
    return DropTarget(
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: _onDropDone,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            children: [
              if (!compact)
                _ChatHeader(
                  agent: agent,
                  onCompact: () => widget.actions.requestCompact(agent.id),
                  onToggleFileSystem: _toggleFullFileSystemAccess,
                  onDelete: _confirmAndDelete,
                ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _ChatConversation(
                        agent: agent,
                        thread: thread,
                        scrollController: _messageScroll,
                        atLatest: _atLatest,
                        bottomInset: _permissionHeight,
                        compact: compact,
                        actions: widget.actions,
                        fontScaleOverride: widget.fontScaleOverride,
                        onGoToLatest: _goToLatest,
                        emptyState:
                            widget.emptyState ??
                            ChatEmptyState(
                              title: t.chatEmptyTitle,
                              contextLine: t.chatEmptyContext(agent.name),
                              suggestions: [
                                t.chatEmptySuggestionExplain,
                                t.chatEmptySuggestionReview,
                                t.chatEmptySuggestionNext,
                              ],
                              onSuggestion: _fillComposer,
                            ),
                      ),
                    ),
                    // El pedido de permiso va ENCIMA de la conversación, y
                    // pegado al compositor, que es donde está el ojo. Una
                    // tarjeta a la vez: un permiso es un turno suspendido
                    // esperándote, así que le gana a la decisión sobre un
                    // plan, que puede esperar.
                    if (thread.floatingCard != ChatFloatingCard.none)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LayoutBuilder(
                          builder: (context, constraints) => ConstrainedBox(
                            // Un pedido larguísimo no se come la
                            // conversación entera: se desplaza adentro.
                            constraints: BoxConstraints(
                              maxHeight: constraints.maxHeight * 0.7,
                            ),
                            child: SingleChildScrollView(
                              reverse: true,
                              child: _MeasuredHeight(
                                onChanged: (height) {
                                  if (height == _permissionHeight) return;
                                  setState(() => _permissionHeight = height);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _FloatingCard(
                                    agent: agent,
                                    card: thread.floatingCard,
                                    actions: widget.actions,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (thread.isLive)
                _ChatLiveArea(
                  agentId: agent.id,
                  thread: thread,
                  compact: compact,
                ),
              Padding(
                padding: compact
                    ? const EdgeInsets.fromLTRB(12, 10, 12, 12)
                    : const EdgeInsets.fromLTRB(
                        ChatColumn.sidePadding,
                        10,
                        ChatColumn.sidePadding,
                        14,
                      ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: compact ? double.infinity : ChatColumn.maxWidth,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        QueuedMessagesPanel(
                          messages: agent.queuedMessages,
                          isRunning: agent.isStreaming,
                          onEdit: _editQueuedMessage,
                          onDelete: _deleteQueuedMessage,
                          onSendNow: (message) => widget.actions
                              .sendQueuedMessageNow(agent.id, message.id),
                          onSendAfterTurn: (message) => widget.actions
                              .sendQueuedMessageAfterTurn(agent.id, message.id),
                          onHold: (message) => widget.actions.holdQueuedMessage(
                            agent.id,
                            message.id,
                          ),
                        ),
                        ChatAttachmentStrip(
                          paths: _attachments,
                          onRemove: _removeAttachment,
                        ),
                        ChatComposerBox(
                          controller: _controller,
                          focusNode: _composerFocus,
                          // Sin proyecto: se pueden nombrar las carpetas de
                          // los proyectos registrados, las raíces conocidas
                          // y todo el catálogo.
                          scope: const GlobalReferenceScope(),
                          suggestionsResolver:
                              widget.actions.referenceSuggestions,
                          onSend: _send,
                          compact: compact,
                          label: widget.composerLabel,
                          hintText: switch (thread.composerMode) {
                            ChatComposerMode.streaming => t.chatHintStreaming,
                            ChatComposerMode.plan => t.chatHintPlan,
                            ChatComposerMode.idle => t.chatAskAnything,
                          },
                          onAttach: _pickImages,
                          triggers: ChatComposerTrigger.values,
                          tools: [
                            PlanModeToggle(
                              enabled: agent.planMode,
                              provider: agent.provider,
                              onChanged: (enabled) => widget.actions
                                  .setAgentPlanMode(agent.id, enabled),
                            ),
                            ?widget.composerContext,
                            _ChatModelSelector(
                              agent: agent,
                              modelOptions: _modelOptions,
                              providers: _providers(),
                              actions: widget.actions,
                            ),
                          ],
                          trailing: [
                            _ChatSendControls(
                              controller: _controller,
                              streaming: agent.isStreaming,
                              attachments: _attachments.length,
                              tone: widget.sendTone,
                              onSend: _send,
                              onStop: () => widget.actions.stopAgent(agent.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_isDragging) const ChatDropHint(),
        ],
      ),
    );
  }
}

/// El encabezado del chat a pantalla completa: quién es el agente, cuánto
/// contexto lleva y lo que se hace sobre el agente entero (acceso al disco,
/// borrarlo). Proveedor, modelo y esfuerzo se mudaron a la píldora.
class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.agent,
    required this.onCompact,
    required this.onToggleFileSystem,
    required this.onDelete,
  });

  final Agent agent;
  final VoidCallback onCompact;
  final VoidCallback onToggleFileSystem;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 10, 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 8,
        children: [
          AgentStatusIcon(
            color: agent.iconColor,
            selected: true,
            isWorking: agent.isStreaming,
          ),
          Flexible(
            child: Text(
              agent.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          ContextUsageRing(
            ratio: agent.contextUsageRatio,
            onCompact: onCompact,
          ),
          const Spacer(),
          IconButton(
            tooltip: agent.fullFileSystemAccess
                ? t.filesystemAccessEnabledTooltip
                : t.filesystemAccessGrantTooltip,
            icon: Icon(
              agent.fullFileSystemAccess
                  ? Icons.folder_open
                  : Icons.folder_off_outlined,
              size: 18,
              color: agent.fullFileSystemAccess ? scheme.error : null,
            ),
            onPressed: onToggleFileSystem,
          ),
          IconButton(
            tooltip: t.buttonDeleteAgent,
            icon: const Icon(Icons.delete_outline, size: 18),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

/// El hilo: los mensajes de abajo hacia arriba, o la conversación vacía.
class _ChatConversation extends StatelessWidget {
  const _ChatConversation({
    required this.agent,
    required this.thread,
    required this.scrollController,
    required this.atLatest,
    required this.bottomInset,
    required this.compact,
    required this.actions,
    required this.fontScaleOverride,
    required this.onGoToLatest,
    required this.emptyState,
  });

  final Agent agent;
  final ChatThread thread;
  final ScrollController scrollController;
  final bool atLatest;

  /// Lo que ocupa la tarjeta que flota abajo, para no tapar el último
  /// mensaje.
  final double bottomInset;
  final bool compact;
  final ChatActions actions;
  final double? fontScaleOverride;
  final VoidCallback onGoToLatest;
  final Widget emptyState;

  @override
  Widget build(BuildContext context) {
    if (thread.isEmpty) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: compact ? double.infinity : ChatColumn.maxWidth,
          ),
          child: emptyState,
        ),
      );
    }

    return Stack(
      children: [
        SelectionArea(
          // Un chat suelto corre en la carpeta de inicio: ahí se resuelven
          // las rutas que nombra el agente; los cambios son los de cada
          // mensaje.
          child: CodeReferenceScope(
            context: CodeReferenceContext(
              workingDirectory:
                  CodeReferenceService.instance.notifier.looseWorkingDirectory,
              changeScope: .message,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Columna centrada de 760 a pantalla completa; en la columna
                // angosta, el margen fijo del panel.
                final side = compact
                    ? 16.0
                    : ChatColumn.sideInset(constraints.maxWidth);
                final vertical = compact ? 16.0 : 22.0;
                return ListView.separated(
                  controller: scrollController,
                  reverse: true,
                  padding: EdgeInsets.fromLTRB(
                    side,
                    vertical,
                    side,
                    vertical + bottomInset,
                  ),
                  itemCount: thread.entries.length,
                  separatorBuilder: (context, index) =>
                      SizedBox(height: compact ? 14 : 22),
                  itemBuilder: (context, index) {
                    final entry = thread.entries[index];
                    final message = entry.message;
                    return FadeInEntrance(
                      key: ValueKey(message.timestamp.microsecondsSinceEpoch),
                      child: ChatMessageBubble(
                        message: message,
                        agentId: agent.id,
                        agentColor: agent.iconColor,
                        actions: actions,
                        fontScaleOverride: fontScaleOverride,
                        compact: compact,
                        onResend: entry.canResend
                            ? () => actions.resendLastPrompt(
                                agent.id,
                                agent.messages,
                              )
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        if (!atLatest)
          Positioned(
            right: 20,
            bottom: 16,
            child: FloatingActionButton.small(
              tooltip: AppLocalizations.of(context).tooltipGoToLatestMessage,
              onPressed: onGoToLatest,
              child: const Icon(Icons.arrow_downward),
            ),
          ),
      ],
    );
  }
}

/// El turno en vivo, al pie del hilo: «Thinking… 4 s · lo que está
/// haciendo», y el razonamiento plegado si el modelo lo va mostrando.
class _ChatLiveArea extends StatelessWidget {
  const _ChatLiveArea({
    required this.agentId,
    required this.thread,
    required this.compact,
  });

  final String agentId;
  final ChatThread thread;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return switch (compact) {
      true => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: _LiveContent(agentId: agentId, thread: thread),
      ),
      false => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: ChatColumnBox(
          child: _LiveContent(agentId: agentId, thread: thread),
        ),
      ),
    };
  }
}

class _LiveContent extends StatelessWidget {
  const _LiveContent({required this.agentId, required this.thread});

  final String agentId;
  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          ChatLiveLine(
            clockKey: agentId,
            status: t.chatThinking,
            detail: thread.liveActivity,
          ),
          if (thread.liveReasoning case final reasoning?)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 140),
              child: SingleChildScrollView(
                child: ReasoningPanel(text: reasoning),
              ),
            ),
        ],
      ),
    );
  }
}

/// Lo que flota sobre la conversación. Nunca las dos cosas: un permiso es
/// un turno suspendido esperando respuesta, así que le gana a la decisión
/// sobre un plan, que ya terminó y puede esperar.
class _FloatingCard extends StatelessWidget {
  const _FloatingCard({
    required this.agent,
    required this.card,
    required this.actions,
  });

  final Agent agent;
  final ChatFloatingCard card;
  final ChatActions actions;

  @override
  Widget build(BuildContext context) {
    return switch ((card, agent.pendingPermission)) {
      (ChatFloatingCard.permission, final request?) => PermissionRequestBanner(
        request: request,
        onRespond: (grant) =>
            actions.respondToPermissionRequest(agent.id, grant: grant),
        onGrantAlways: () => actions.respondToPermissionRequest(
          agent.id,
          grant: true,
          always: true,
        ),
      ),
      (ChatFloatingCard.planDecision, _) => PlanReadyBanner(
        onImplement: () => actions.implementPlan(agent.id),
        onKeepPlanning: () => actions.keepPlanning(agent.id),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

/// La ficha «Opus 5.5 · High ▾» con el catálogo del proveedor del agente.
///
/// Each provider runs its own CLI with its own model names: a codex agent
/// must never be offered `sonnet`. Keyed by provider: a FutureBuilder keeps
/// the previous future's data while the next one loads, which would offer
/// Claude's models under Codex for a moment.
class _ChatModelSelector extends StatelessWidget {
  const _ChatModelSelector({
    required this.agent,
    required this.modelOptions,
    required this.providers,
    required this.actions,
  });

  final Agent agent;
  final Future<List<AgentModelOption>> modelOptions;
  final List<AgentProvider> providers;
  final ChatActions actions;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AgentModelOption>>(
      key: ValueKey(agent.provider),
      future: modelOptions,
      builder: (context, snapshot) => ChatModelChip(
        menu: ChatThreadService.instance.notifier.modelMenuOf(
          agent: agent,
          loaded: snapshot.data,
          providers: providers,
        ),
        onProvider: (provider) => actions.setAgentProvider(agent.id, provider),
        onModel: (model) => actions.setAgentModel(agent.id, model),
        onEffort: (effort) => actions.setAgentEffort(agent.id, effort),
      ),
    );
  }
}

/// El envío redondo, o detener mientras el modelo trabaja.
///
/// Con un turno corriendo y algo escrito conviven las dos intenciones
/// —detener lo que corre, o encolar lo que viene— y cada una tiene su
/// botón, en vez de uno que cambia de significado bajo el cursor.
class _ChatSendControls extends StatelessWidget {
  const _ChatSendControls({
    required this.controller,
    required this.streaming,
    required this.attachments,
    required this.tone,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final bool streaming;
  final int attachments;
  final ChatSendTone tone;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final controls = ChatThreadService.instance.notifier.sendControlsFor(
          streaming: streaming,
          draft: value.text,
          attachments: attachments,
        );
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            if (controls == ChatSendControls.queueAndStop)
              ChatSendButton(
                tone: tone,
                queues: true,
                tooltip: t.chatQueue,
                onPressed: onSend,
              ),
            if (controls == ChatSendControls.send)
              ChatSendButton(tone: tone, tooltip: t.chatSend, onPressed: onSend)
            else
              ChatStopButton(tooltip: t.chatStop, onPressed: onStop),
          ],
        );
      },
    );
  }
}

/// Le avisa a quien lo envuelve cuánto mide su hijo, después de dibujarlo.
///
/// Existe por una sola cosa: el pedido de permiso flota sobre el hilo, y el
/// hilo tiene que reservar exactamente ese alto abajo para que la última
/// burbuja no quede debajo de la tarjeta.
class _MeasuredHeight extends StatefulWidget {
  const _MeasuredHeight({required this.child, required this.onChanged});

  final Widget child;
  final ValueChanged<double> onChanged;

  @override
  State<_MeasuredHeight> createState() => _MeasuredHeightState();
}

class _MeasuredHeightState extends State<_MeasuredHeight> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    _report();
  }

  @override
  void didUpdateWidget(_MeasuredHeight oldWidget) {
    super.didUpdateWidget(oldWidget);
    _report();
  }

  /// Después del frame, nunca durante: leer el tamaño mientras se construye
  /// es preguntarle a un render que todavía no existe.
  void _report() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _key.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      widget.onChanged(box.size.height);
    });
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}
