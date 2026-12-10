import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/ui/view/chat_view.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/assistant/model/assistant_window_state.dart';
import 'package:keel_ui/src/modules/assistant/ui/widget/assistant_welcome_card.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';
import 'package:keel_ui/src/modules/dock/service/keel_ai_dock_actions.dart';
import 'package:keel_ui/src/modules/dock/ui/widget/dock_header.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';

/// Keel AI dentro de la columna derecha. Es el mismo chat que la ventana
/// aparte, corriendo en este engine: un solo hilo que no cambia al navegar.
class KeelAiDockView extends StatelessWidget {
  const KeelAiDockView({
    super.key,
    required this.dock,
    required this.contextLabel,
  });

  final DockState dock;

  /// Lo que Keel AI está viendo, para el chip del compositor. Null cuando no
  /// hay nada abierto.
  final String? contextLabel;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<AgentsViewModel, AgentsState>(
      viewmodel: AgentsService.instance.notifier,
      build: (agents, agentsViewModel, keep) {
        final viewmodel = DockService.instance.notifier;
        final agent = viewmodel.keelAiAgent;
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            _KeelAiHeader(
              conversations: viewmodel.keelAiConversations,
              selectedId: agent?.id,
            ),
            Expanded(
              child: switch (agent) {
                final Agent open => _KeelAiChat(
                  key: ValueKey(open.id),
                  agent: open,
                  contextLabel: dock.withContext ? contextLabel : null,
                  focusRequest: dock.focusRequest,
                ),
                null => const Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              },
            ),
          ],
        );
      },
    );
  }
}

class _KeelAiHeader extends StatelessWidget {
  const _KeelAiHeader({required this.conversations, required this.selectedId});

  final List<AssistantSessionSummary> conversations;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = DockService.instance.notifier;
    return DockHeader(
      title: t.dockKeelAiTitle,
      actions: [
        PopupMenuButton<String>(
          tooltip: t.dockConversations,
          icon: const Icon(Icons.history, size: 16),
          iconColor: AppColors.inkSoft,
          onSelected: viewmodel.selectKeelAiConversation,
          itemBuilder: (context) => [
            ...conversations.map(
              (entry) => CheckedPopupMenuItem<String>(
                value: entry.id,
                checked: entry.id == selectedId,
                child: Text(entry.label),
              ),
            ),
          ],
        ),
        DockHeaderAction(
          tooltip: t.tooltipNewConversation,
          icon: Icons.add,
          onPressed: viewmodel.newKeelAiConversation,
        ),
        DockHeaderAction(
          tooltip: t.dockOpenWindow,
          icon: Icons.open_in_new,
          onPressed: viewmodel.popOut,
        ),
      ],
    );
  }
}

/// El chat en sí. Con estado solo por el controlador del compositor: los
/// ejemplos de la bienvenida lo llenan.
class _KeelAiChat extends StatefulWidget {
  const _KeelAiChat({
    super.key,
    required this.agent,
    required this.contextLabel,
    required this.focusRequest,
  });

  final Agent agent;
  final String? contextLabel;

  /// Ver [DockState.focusRequest].
  final int focusRequest;

  @override
  State<_KeelAiChat> createState() => _KeelAiChatState();
}

class _KeelAiChatState extends State<_KeelAiChat> {
  final _composer = TextEditingController();
  final _composerFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Abrir Keel AI deja el cursor en su compositor, listo para escribir.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _composerFocus.requestFocus(),
    );
  }

  @override
  void didUpdateWidget(covariant _KeelAiChat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusRequest != widget.focusRequest) {
      _composerFocus.requestFocus();
    }
  }

  @override
  void dispose() {
    _composer.dispose();
    _composerFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChatView(
      agent: widget.agent,
      controller: _composer,
      composerFocusNode: _composerFocus,
      actions: const KeelAiDockActions(),
      compact: true,
      sendTone: ChatSendTone.quiet,
      composerLabel: const _KeelAiTag(),
      composerContext: switch (widget.contextLabel) {
        final String label => _ContextChip(label: label),
        null => null,
      },
      emptyState: AssistantWelcomeCard(
        onExampleTap: (prompt) => setState(() => _composer.text = prompt),
      ),
    );
  }
}

/// «✦ Keel AI» dentro de la píldora: dice a quién le escribís aunque ya
/// hayas empezado a escribir.
class _KeelAiTag extends StatelessWidget {
  const _KeelAiTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 1, 8, 1),
      decoration: BoxDecoration(
        color: AppColors.brass.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.auto_awesome, size: 12, color: AppColors.brass),
          const SizedBox(width: 5),
          Text(
            AppLocalizations.of(context).dockKeelAiTitle,
            style: const TextStyle(fontSize: 11.5, color: AppColors.brass),
          ),
        ],
      ),
    );
  }
}

/// Lo que Keel AI está viendo; la × lo quita y el mensaje sale sin contexto.
class _ContextChip extends StatelessWidget {
  const _ContextChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: AppLocalizations.of(context).dockContextTooltip,
      child: Container(
        height: 30,
        padding: const EdgeInsets.only(left: 9),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.rule),
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            const Icon(
              Icons.visibility_outlined,
              size: 14,
              color: AppColors.inkSoft,
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: Text(
                label,
                maxLines: 1,
                overflow: .ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
              ),
            ),
            IconButton(
              tooltip: AppLocalizations.of(context).dockRemoveContext,
              onPressed: () =>
                  DockService.instance.notifier.setWithContext(false),
              icon: const Icon(Icons.close, size: 13),
              color: AppColors.inkFaint,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              padding: .zero,
            ),
          ],
        ),
      ),
    );
  }
}
