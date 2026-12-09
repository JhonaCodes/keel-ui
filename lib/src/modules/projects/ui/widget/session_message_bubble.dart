import 'dart:async';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_message_actions.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_message_body.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_notice_bubble.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/reasoning_panel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/model/app_settings.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_core/modules/projects/model/session_message_reference.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/turn_author_avatar.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';

/// Un mensaje del hilo de una sesión, en el lenguaje del chat: cada turno de
/// un agente es «avatar · nombre · paso · hora» y debajo el texto limpio,
/// sin caja, con «Thought for N s» si hubo razonamiento, la píldora de
/// cierre del paso y las acciones discretas. Lo tuyo va en burbuja a la
/// derecha.
class SessionMessageBubble extends StatelessWidget {
  const SessionMessageBubble({
    super.key,
    required this.message,
    required this.projectId,
    required this.sessionId,
    required this.author,
    required this.nodeTitle,
    required this.askedBy,
    required this.memberIndex,
    required this.askedByIndex,
  });

  final ChatMessage message;
  final String projectId;

  /// La sesión a la que pertenece este mensaje. Hace falta para armar la
  /// referencia que copia el botón: un id de mensaje derivado de un hilo
  /// histórico solo es único adentro de su sesión.
  final String sessionId;
  final AgentProfile? author;

  /// El título del paso del workflow al que pertenece el turno («Auditar»).
  final String? nodeTitle;
  final AgentProfile? askedBy;
  final int memberIndex;
  final int askedByIndex;

  SessionMessageReference get _reference => SessionMessageReference(
    projectId: projectId,
    sessionId: sessionId,
    messageId: message.id,
  );

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) =>
          _Content(bubble: this, fontScale: settings.chatFontScale),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.bubble, required this.fontScale});

  final SessionMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final message = bubble.message;

    return switch (message.role) {
      // La distinción entre una falla y un cierre bloqueado es el motivo
      // por el que la nota existe: no se toca.
      ChatRole.error || ChatRole.blocked => ChatNoticeBubble(
        role: message.role,
        text: message.text,
        fontSize: 13 * fontScale,
        reference: bubble._reference,
      ),
      ChatRole.user => _MineBubble(bubble: bubble, fontScale: fontScale),
      // Sin autor no es el turno de un miembro: es una nota que escribió la
      // app (el plan de la sesión, un aviso del motor).
      ChatRole.assistant || ChatRole.system when bubble.author == null =>
        _AppNote(bubble: bubble, fontScale: fontScale),
      ChatRole.assistant ||
      ChatRole.system => _AgentTurn(bubble: bubble, fontScale: fontScale),
    };
  }
}

/// Lo tuyo: burbuja a la derecha, con la marca de Keel AI si lo escribió en
/// tu nombre.
class _MineBubble extends StatelessWidget {
  const _MineBubble({required this.bubble, required this.fontScale});

  final SessionMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final message = bubble.message;

    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: 0.78,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.viaKeelAi) _OnBehalfLine(at: message.timestamp),
                _Body(
                  bubble: bubble,
                  fontScale: fontScale,
                  foreground: AppColors.ink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una nota de la app en el hilo: baja, en tinta suave, sobre el panel.
class _AppNote extends StatelessWidget {
  const _AppNote({required this.bubble, required this.fontScale});

  final SessionMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(10),
        ),
        child: _Body(
          bubble: bubble,
          fontScale: fontScale,
          foreground: AppColors.inkSoft,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

/// El turno de un miembro: encabezado, razonamiento plegado, texto limpio y
/// acciones. La respuesta a una consulta (`@handle`) va sangrada, colgada de
/// una línea en el color de quien preguntó.
class _AgentTurn extends StatelessWidget {
  const _AgentTurn({required this.bubble, required this.fontScale});

  final SessionMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final message = bubble.message;
    final view = ChatThreadService.instance.notifier.messageViewOf(message);
    final isConsult = bubble.askedBy != null;

    return Padding(
      padding: EdgeInsets.only(left: isConsult ? 28 : 0),
      child: Container(
        padding: EdgeInsets.only(left: isConsult ? 12 : 0),
        decoration: BoxDecoration(
          border: isConsult
              ? Border(
                  left: BorderSide(
                    color: memberColorFor(bubble.askedByIndex),
                    width: 2,
                  ),
                )
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            _ByLine(bubble: bubble),
            if (view.reasoning case final reasoning?)
              ReasoningPanel(
                text: reasoning,
                fontScale: fontScale,
                seconds: view.thoughtSeconds,
              ),
            _Body(
              bubble: bubble,
              fontScale: fontScale,
              foreground: AppColors.ink,
            ),
            ChatMessageActions(
              children: [
                ChatCopyButton(text: message.text),
                _CopyLinkAction(reference: bubble._reference),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// «avatar · nombre · paso · hora»: quién habla, en qué paso del flujo y
/// cuándo.
class _ByLine extends StatelessWidget {
  const _ByLine({required this.bubble});

  final SessionMessageBubble bubble;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final author = bubble.author;
    final askedBy = bubble.askedBy;
    final nodeTitle = bubble.nodeTitle;
    if (author == null) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TurnAuthorAvatar(
          color: memberColorFor(bubble.memberIndex),
          name: author.name,
          isKeelAi: author.name == kKeelAiHandle,
        ),
        Text(
          author.name,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        if (askedBy != null)
          _StepChip(
            label: t.threadConsultOf(askedBy.name),
            color: memberColorFor(bubble.askedByIndex),
          )
        else if (nodeTitle != null)
          _StepChip(label: nodeTitle),
        Text(
          _clockOf(bubble.message.timestamp),
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.inkSoft,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// El paso del flujo (o la consulta) como ficha redonda sobre el panel.
class _StepChip extends StatelessWidget {
  const _StepChip({required this.label, this.color = AppColors.inkSoft});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(fontSize: 11.5, color: color)),
    );
  }
}

/// El cuerpo del mensaje, con las ediciones de archivo en su lugar.
class _Body extends StatelessWidget {
  const _Body({
    required this.bubble,
    required this.fontScale,
    required this.foreground,
    this.fontSize = 14,
  });

  final SessionMessageBubble bubble;
  final double fontScale;
  final Color foreground;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final projects = ProjectsService.instance.notifier;

    return ChatMessageBody(
      message: bubble.message,
      foreground: foreground,
      fontScale: fontScale,
      fontSize: fontSize,
      workingDirectory: projects.workingDirectoryOf(bubble.projectId),
      onAskAboutLine:
          ({
            required filePath,
            required lineNumber,
            required lineContent,
            required question,
          }) => projects.askAboutLine(
            bubble.projectId,
            profileId: bubble.author?.id ?? '',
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
          }) => projects.recordManualEdit(
            bubble.projectId,
            profileId: bubble.author?.id ?? '',
            filePath: filePath,
          ),
    );
  }
}

String _clockOf(DateTime at) {
  return '${at.hour.toString().padLeft(2, '0')}:'
      '${at.minute.toString().padLeft(2, '0')}';
}

/// Se lo puso Keel AI: el usuario decidió la respuesta en el chat del
/// sistema y no la tipeó acá. Sin esta línea, al releer el hilo dentro de
/// una semana ese mensaje se lee como si lo hubiera escrito él a mano.
class _OnBehalfLine extends StatelessWidget {
  const _OnBehalfLine({required this.at});

  final DateTime at;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 12,
            color: AppColors.brass,
          ),
          Text(
            AppLocalizations.of(context).chatOnBehalf,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.brass,
            ),
          ),
          Text(
            _clockOf(at),
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.inkSoft,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// «Copy link» en la fila de acciones: copia el token que apunta a ESTE
/// mensaje, para pegarlo en Keel AI y preguntarle a qué se refiere.
class _CopyLinkAction extends StatefulWidget {
  const _CopyLinkAction({required this.reference});

  final SessionMessageReference reference;

  @override
  State<_CopyLinkAction> createState() => _CopyLinkActionState();
}

class _CopyLinkActionState extends State<_CopyLinkAction> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.reference.token));
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return ChatActionButton(
      icon: _copied ? Icons.check : Icons.link,
      tooltip: _copied ? t.chatLinkCopied : t.chatCopyLink,
      color: _copied ? AppColors.added : null,
      onPressed: () => unawaited(_copy()),
    );
  }
}

/// Copia el token que apunta a ESTE mensaje, para pegarlo en el chat de Keel
/// AI y preguntarle a qué se refiere. Confirma con un tilde durante dos
/// segundos, igual que el visor de código.
///
/// La versión chica, para encabezados de notas; en el hilo va la de la fila
/// de acciones.
class CopyMessageReferenceButton extends StatefulWidget {
  const CopyMessageReferenceButton({super.key, required this.reference});

  final SessionMessageReference reference;

  @override
  State<CopyMessageReferenceButton> createState() =>
      _CopyMessageReferenceButtonState();
}

class _CopyMessageReferenceButtonState
    extends State<CopyMessageReferenceButton> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.reference.token));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = AppLocalizations.of(context);

    return Tooltip(
      message: _copied ? t.chatLinkCopied : t.chatCopyLink,
      child: InkWell(
        onTap: _copy,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Icon(
            _copied ? Icons.check : Icons.link,
            size: 13,
            color: _copied ? scheme.primary : scheme.outline,
          ),
        ),
      ),
    );
  }
}
