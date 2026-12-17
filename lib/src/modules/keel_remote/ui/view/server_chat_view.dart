import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_column.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_field.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_notice_bubble.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_nodes_state.dart';
import 'package:keel_ui/src/modules/keel_remote/model/server_chat.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_nodes_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/server_chat_viewmodel.dart';

/// The central area talking to Keel AI on a keel-server node, in the same
/// language as the app's chat: your messages in a bubble on the right, the
/// answers as plain text in the reading column, and the composer pill.
class ServerChatView extends StatefulWidget {
  const ServerChatView({super.key});

  @override
  State<ServerChatView> createState() => _ServerChatViewState();
}

class _ServerChatViewState extends State<ServerChatView> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Which servers are online decides where the next message goes.
    KeelNodesService.instance.notifier.refresh();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final chat = ServerChatService.instance.notifier;
    if (chat.data.waiting || _controller.text.trim().isEmpty) return;
    final text = _controller.text;
    _controller.clear();
    chat.send(text);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<KeelNodesViewModel, KeelNodesState>(
      viewmodel: KeelNodesService.instance.notifier,
      build: (nodes, nodesViewmodel, keepNodes) =>
          ReactiveViewModelBuilder<ServerChatViewModel, ServerChatState>(
            viewmodel: ServerChatService.instance.notifier,
            build: (chat, viewmodel, keep) {
              final target = nodes.byId(viewmodel.targetNodeId);
              return Column(
                crossAxisAlignment: .stretch,
                children: [
                  _ServerChatHeader(nodes: nodes, targetId: target?.id),
                  KeelLoadingBar(loading: chat.waiting),
                  Expanded(
                    child: chat.messages.isEmpty
                        ? KeelEmptyText(
                            text: target == null
                                ? t.keelApiChatNoServer
                                : t.keelApiChatEmpty,
                          )
                        : _ServerChatThread(messages: chat.messages),
                  ),
                  if (chat.waiting)
                    _ServerChatProgress(text: chat.progressLine(t)),
                  _ServerChatComposer(
                    controller: _controller,
                    waiting: chat.waiting,
                    onSend: _send,
                    onStop: viewmodel.cancel,
                  ),
                ],
              );
            },
          ),
    );
  }
}

class _ServerChatHeader extends StatelessWidget {
  const _ServerChatHeader({required this.nodes, required this.targetId});

  final KeelNodesState nodes;
  final String? targetId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final servers = nodes.onlineServers;
    final chat = ServerChatService.instance.notifier;
    final target = nodes.byId(targetId);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 10,
        children: [
          CatalogStatusDot(
            tone: target == null ? CatalogTone.faint : CatalogTone.green,
          ),
          Expanded(
            child: Text(
              t.keelApiChatTitle(target?.displayName ?? '—'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: .w600,
                color: AppColors.ink,
              ),
            ),
          ),
          if (servers.length > 1)
            DropdownButton<String>(
              value: targetId,
              isDense: true,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(8),
              dropdownColor: AppColors.raise,
              style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
              hint: Text(t.keelApiChatServerLabel),
              onChanged: chat.selectNode,
              items: [
                ...servers.map(
                  (node) => DropdownMenuItem<String>(
                    value: node.id,
                    child: Text(node.displayName),
                  ),
                ),
              ],
            ),
          CatalogTextAction(
            label: t.keelApiChatNew,
            onPressed: chat.newConversation,
          ),
        ],
      ),
    );
  }
}

class _ServerChatThread extends StatelessWidget {
  const _ServerChatThread({required this.messages});

  final List<ServerChatMessage> messages;

  @override
  Widget build(BuildContext context) {
    // Reversed so the newest message stays at the bottom, next to the
    // composer, as the thread grows. The side padding keeps the text in the
    // reading column while the wheel scrolls from anywhere in the window.
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = ChatColumn.sideInset(constraints.maxWidth);
        return ListView.builder(
          reverse: true,
          padding: EdgeInsets.fromLTRB(inset, 20, inset, 20),
          itemCount: messages.length,
          // Selection lives in each message, never around the list: Flutter's
          // selection delegate for a scrollable loses track of a live, lazy
          // list's children under a selection and crashes every frame.
          itemBuilder: (context, index) => SelectionArea(
            child: _ServerChatEntry(
              message: messages[messages.length - 1 - index],
            ),
          ),
        );
      },
    );
  }
}

/// One message: an error notice, your bubble, or Keel AI's answer.
class _ServerChatEntry extends StatelessWidget {
  const _ServerChatEntry({required this.message});

  final ServerChatMessage message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: switch ((message.role, message.failure)) {
      (ServerChatRole.notice, final failure?) => ChatNoticeBubble(
        role: ChatRole.error,
        text: failure.message(AppLocalizations.of(context)),
        fontSize: 13,
      ),
      (ServerChatRole.person, _) => _PersonBubble(text: message.text),
      _ => MarkdownText(message.text, color: AppColors.ink),
    },
  );
}

/// What you wrote: a bubble on the right, its bottom-right corner almost
/// square like the tail of a speech balloon, as in the app's chat.
class _PersonBubble extends StatelessWidget {
  const _PersonBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: .centerRight,
    child: FractionallySizedBox(
      widthFactor: 0.78,
      alignment: .centerRight,
      child: Align(
        alignment: .centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: const BoxDecoration(
            color: AppColors.userBubble,
            border: Border.fromBorderSide(
              BorderSide(color: AppColors.userBubbleBorder),
            ),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(6),
              bottomLeft: Radius.circular(18),
            ),
          ),
          child: MarkdownText(text, color: AppColors.ink),
        ),
      ),
    ),
  );
}

/// What Keel AI is doing on the node while it answers.
class _ServerChatProgress extends StatelessWidget {
  const _ServerChatProgress({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ChatColumnBox(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
        ),
      ),
    );
  }
}

/// The composer pill: the field, and stop while Keel AI answers, then send.
class _ServerChatComposer extends StatelessWidget {
  const _ServerChatComposer({
    required this.controller,
    required this.waiting,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final bool waiting;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 4),
      child: ChatColumnBox(
        inner: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
          decoration: BoxDecoration(
            color: AppColors.panel,
            border: Border.all(color: AppColors.userBubbleBorder),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            crossAxisAlignment: .end,
            spacing: 6,
            children: [
              Expanded(
                child: ChatComposerField(
                  controller: controller,
                  onSend: onSend,
                  hintText: t.keelApiChatHint,
                  dense: true,
                  fontSize: 14,
                ),
              ),
              if (waiting)
                ChatStopButton(tooltip: t.keelApiChatStop, onPressed: onStop),
              ChatSendButton(
                tone: ChatSendTone.quiet,
                tooltip: t.keelApiChatSend,
                onPressed: waiting ? null : onSend,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
