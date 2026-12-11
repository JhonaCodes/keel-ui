import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/service/chat_actions.dart';
import 'package:keel_ui/src/modules/agents/ui/view/chat_view.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_header_controls.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/context_usage_ring.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/assistant/model/assistant_window_state.dart';
import 'package:keel_ui/src/modules/assistant/ui/widget/assistant_welcome_card.dart';
import 'package:keel_ui/src/modules/assistant/ui/widget/conversation_history_menu.dart';
import 'package:keel_ui/src/modules/assistant/ui/widget/keel_ai_defaults_dialog.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';
import 'package:keel_ui/src/modules/dock/ui/widget/dock_header.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';

/// Keel AI dentro de la columna derecha. Es el mismo chat que la ventana
/// aparte, corriendo en este engine: un solo hilo que no cambia al navegar.
class KeelAiDockView extends StatelessWidget {
  const KeelAiDockView({super.key, required this.dock});

  final DockState dock;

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
              agent: agent,
            ),
            Expanded(
              child: switch (agent) {
                final Agent open => _KeelAiChat(
                  key: ValueKey(open.id),
                  agent: open,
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
  const _KeelAiHeader({required this.conversations, required this.agent});

  final List<AssistantSessionSummary> conversations;

  /// The open conversation; null while it is being resolved.
  final Agent? agent;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = DockService.instance.notifier;
    final open = agent;
    const actions = LocalChatActions();
    return DockHeader(
      title: t.dockKeelAiTitle,
      pill: open == null
          ? null
          : LayoutBuilder(
              builder: (context, constraints) => ComposerToolbarDensity(
                iconsOnly: constraints.maxWidth < 84,
                child: ChatModelPicker(
                  agent: open,
                  actions: actions,
                  onEditDefaults: () => showKeelAiDefaultsDialog(
                    context,
                    initial: AgentsService.instance.notifier.keelAiDefaults,
                  ),
                ),
              ),
            ),
      actions: [
        if (open != null)
          ContextUsageRing(
            ratio: open.contextUsageRatio,
            onCompact: () => actions.requestCompact(open.id),
          ),
        if (open != null)
          FileSystemAccessButton(agent: open, actions: actions, dense: true),
        ConversationHistoryMenu(
          conversations: conversations,
          selectedId: open?.id,
          onSelect: viewmodel.selectKeelAiConversation,
          onDelete: viewmodel.deleteKeelAiConversation,
          iconSize: 16,
          iconColor: AppColors.inkSoft,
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
    required this.focusRequest,
  });

  final Agent agent;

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
      actions: const LocalChatActions(),
      compact: true,
      sendTone: ChatSendTone.quiet,
      emptyState: AssistantWelcomeCard(
        onExampleTap: (prompt) => setState(() => _composer.text = prompt),
      ),
    );
  }
}
