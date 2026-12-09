import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/model/file_edit.dart';
import 'package:keel_ui/src/modules/agents/service/chat_actions.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_error_line.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_message_actions.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_message_body.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_notice_bubble.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_tool_result_chip.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/reasoning_panel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/model/app_settings.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';

/// Un mensaje del chat 1:1 (y de Keel AI), en el lenguaje del hilo:
///
/// - la respuesta del modelo va SIN caja: texto limpio, con «Thought for
///   N s» arriba si hubo razonamiento y las acciones discretas abajo;
/// - lo tuyo va en burbuja, a la derecha;
/// - lo que dejó hecho una herramienta va como ficha «✓ texto»;
/// - un turno que falló va como línea de error con «Retry».
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.agentId,
    required this.agentColor,
    this.actions = const LocalChatActions(),
    this.fontScaleOverride,
    this.compact = false,
    this.onResend,
  });

  final ChatMessage message;
  final String agentId;

  /// The agent's own colour, kept for callers that tint per agent.
  final Color agentColor;

  final ChatActions actions;

  /// Font scale handed down instead of read from the local settings
  /// singleton. The assistant window's engine has no database, so its
  /// settings only ever hold defaults — main sends the real value in the
  /// snapshot (see `AssistantWindowState.chatFontScale`).
  final double? fontScaleOverride;

  /// Columna angosta (Keel AI acoplado): texto de 13 y burbuja más ancha.
  final bool compact;

  /// Vuelve a mandar el último pedido. Llega solo cuando tiene sentido: en
  /// la última respuesta («Regenerate») o en un error final («Retry»), y
  /// nunca con un turno corriendo.
  final VoidCallback? onResend;

  @override
  Widget build(BuildContext context) {
    final override = fontScaleOverride;
    if (override != null) {
      return _ChatMessageContent(bubble: this, fontScale: override);
    }

    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) =>
          _ChatMessageContent(bubble: this, fontScale: settings.chatFontScale),
    );
  }
}

class _ChatMessageContent extends StatelessWidget {
  const _ChatMessageContent({required this.bubble, required this.fontScale});

  final ChatMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final message = bubble.message;
    final t = AppLocalizations.of(context);

    return switch (message.role) {
      ChatRole.error => ChatErrorLine(
        text: message.text,
        fontScale: fontScale,
        actions: [
          if (bubble.onResend case final onResend?)
            ChatErrorLineButton(label: t.chatRetry, onPressed: onResend),
        ],
      ),
      // Un cierre bloqueado es un resultado esperado, no una falla: conserva
      // su nota propia para no leerse como un crash.
      ChatRole.blocked => ChatNoticeBubble(
        role: message.role,
        text: message.text,
        fontSize: 13 * fontScale,
      ),
      ChatRole.system => ChatToolResultChip(
        text: message.text,
        fontScale: fontScale,
        background: bubble.compact ? AppColors.bg : AppColors.panel,
      ),
      ChatRole.user => _HoverDeleteOverlay(
        onDelete: () =>
            bubble.actions.deleteMessage(bubble.agentId, message.timestamp),
        child: _UserBubble(bubble: bubble, fontScale: fontScale),
      ),
      ChatRole.assistant => _HoverDeleteOverlay(
        onDelete: () =>
            bubble.actions.deleteMessage(bubble.agentId, message.timestamp),
        child: _AssistantAnswer(bubble: bubble, fontScale: fontScale),
      ),
    };
  }
}

/// Lo que escribiste: burbuja a la derecha, esquina inferior derecha casi
/// recta, como la cola de un globo de diálogo.
class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.bubble, required this.fontScale});

  final ChatMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: bubble.compact ? 0.88 : 0.78,
        alignment: Alignment.centerRight,
        child: Align(
          alignment: Alignment.centerRight,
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
            child: _MessageBody(bubble: bubble, fontScale: fontScale),
          ),
        ),
      ),
    );
  }
}

/// La respuesta del modelo: sin caja. Arriba el razonamiento plegado, abajo
/// copiar y —si es la última— regenerar.
class _AssistantAnswer extends StatelessWidget {
  const _AssistantAnswer({required this.bubble, required this.fontScale});

  final ChatMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final message = bubble.message;
    final view = ChatThreadService.instance.notifier.messageViewOf(message);
    final hover = bubble.compact ? AppColors.raise : AppColors.panel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: bubble.compact ? 14 : 6,
      children: [
        if (view.reasoning case final reasoning?)
          ReasoningPanel(
            text: reasoning,
            fontScale: fontScale,
            seconds: view.thoughtSeconds,
          ),
        _MessageBody(bubble: bubble, fontScale: fontScale),
        ChatMessageActions(
          children: [
            ChatCopyButton(text: message.text, hoverColor: hover),
            if (bubble.onResend case final onResend?)
              ChatActionButton(
                icon: Icons.refresh,
                tooltip: t.chatRegenerate,
                hoverColor: hover,
                onPressed: onResend,
              ),
          ],
        ),
      ],
    );
  }
}

/// El contenido del mensaje, con las ediciones de archivo en su lugar.
class _MessageBody extends StatelessWidget {
  const _MessageBody({required this.bubble, required this.fontScale});

  final ChatMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final actions = bubble.actions;
    final agentId = bubble.agentId;

    return ChatMessageBody(
      message: bubble.message,
      foreground: AppColors.ink,
      fontScale: fontScale,
      fontSize: bubble.compact ? 13 : 14,
      workingDirectory:
          AgentsService.instance.notifier.looseAgentWorkingDirectory,
      windowAgentId: agentId,
      onAskAboutLine:
          ({
            required filePath,
            required lineNumber,
            required lineContent,
            required question,
          }) => actions.askAboutLine(
            agentId,
            filePath: filePath,
            lineNumber: lineNumber,
            lineContent: lineContent,
            question: question,
          ),
      onManualEditSaved:
          ({
            required filePath,
            required beforeContent,
            required afterContent,
          }) async => actions.recordManualEdit(
            agentId,
            FileEdit(
              path: filePath,
              beforeContent: beforeContent,
              afterContent: afterContent,
            ),
          ),
    );
  }
}

/// Borrar un mensaje sigue a mano: aparece al pasar el puntero, en la
/// esquina, sin ocupar lugar en el hilo.
class _HoverDeleteOverlay extends StatefulWidget {
  const _HoverDeleteOverlay({required this.onDelete, required this.child});

  final VoidCallback onDelete;
  final Widget child;

  @override
  State<_HoverDeleteOverlay> createState() => _HoverDeleteOverlayState();
}

class _HoverDeleteOverlayState extends State<_HoverDeleteOverlay> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (_hovering)
            Positioned(
              top: -6,
              right: -6,
              child: Material(
                color: scheme.errorContainer,
                shape: const CircleBorder(),
                elevation: 2,
                child: IconButton(
                  tooltip: AppLocalizations.of(context).chatDeleteMessage,
                  icon: Icon(
                    Icons.close,
                    size: 14,
                    color: scheme.onErrorContainer,
                  ),
                  constraints: const BoxConstraints.tightFor(
                    width: 26,
                    height: 26,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: widget.onDelete,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
