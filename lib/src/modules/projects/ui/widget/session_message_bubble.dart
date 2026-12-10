import 'dart:async';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_message_actions.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_message_body.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_notice_bubble.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/reasoning_panel.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/model/app_settings.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';
import 'package:keel_core/modules/projects/model/session_message_reference.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Un mensaje del hilo de una sesión, dentro de su paso: el texto limpio,
/// sin caja, con sus herramientas en su lugar y «Thought for N s» si hubo
/// razonamiento. El dueño del paso ya está dicho en la cabeza del paso, así
/// que su mensaje no repite quién habla; el de otro (una consulta, la
/// conversación fuera de un paso) lleva «sigla · nombre · hora». Lo tuyo va
/// en burbuja a la derecha. Copiar y copiar referencia aparecen al pasar el
/// puntero.
class SessionMessageBubble extends StatelessWidget {
  const SessionMessageBubble({
    super.key,
    required this.row,
    required this.projectId,
    required this.sessionId,
  });

  final TimelineMessageRow row;
  final String projectId;

  /// La sesión a la que pertenece este mensaje. Hace falta para armar la
  /// referencia que copia el botón: un id de mensaje derivado de un hilo
  /// histórico solo es único adentro de su sesión.
  final String sessionId;

  ChatMessage get message => row.message;

  SessionMessageReference get _reference => SessionMessageReference(
    projectId: projectId,
    sessionId: sessionId,
    messageId: message.id,
  );

  /// El texto del hilo: un punto menos que el del chat, como en el diseño.
  static const fontSize = 13.0;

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
      ChatRole.error ||
      ChatRole.blocked => _FailedTurn(bubble: bubble, fontScale: fontScale),
      ChatRole.user => _MineBubble(bubble: bubble, fontScale: fontScale),
      // Sin autor no es el turno de un miembro: es una nota que escribió la
      // app (el plan de la sesión, un aviso del motor).
      ChatRole.assistant || ChatRole.system when bubble.row.author == null =>
        _AppNote(bubble: bubble, fontScale: fontScale),
      ChatRole.assistant ||
      ChatRole.system => _AgentTurn(bubble: bubble, fontScale: fontScale),
    };
  }
}

/// Un turno que falló o cerró bloqueado y, si su paso se puede reintentar
/// con la sesión parada, el botón para hacerlo.
class _FailedTurn extends StatelessWidget {
  const _FailedTurn({required this.bubble, required this.fontScale});

  final SessionMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final row = bubble.row;
    final message = bubble.message;
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        ChatNoticeBubble(
          role: message.role,
          text: message.text,
          fontSize: 13 * fontScale,
          reference: bubble._reference,
        ),
        if ((row.canRetry, message.workNodeId) case (true, final nodeId?))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TextButton.icon(
              onPressed: () => ProjectsService.instance.notifier.retryWorkNode(
                bubble.projectId,
                bubble.sessionId,
                nodeId,
              ),
              style: TextButton.styleFrom(
                shape: AppRadius.control.smoothBorder(),
              ),
              icon: const Icon(Icons.replay_rounded, size: 16),
              label: Text(t.chatRetryStep(row.nodeTitle ?? nodeId)),
            ),
          ),
      ],
    );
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
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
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
      alignment: .centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: ShapeDecoration(
          color: AppColors.panel,
          shape: 10.smoothBorder(),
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

/// El turno de un miembro: quién (si no es el dueño del paso), razonamiento
/// plegado, texto y herramientas, y las acciones al pasar el puntero. La
/// respuesta a una consulta (`@handle`) va sangrada, colgada de una línea en
/// el color de quien preguntó.
class _AgentTurn extends StatelessWidget {
  const _AgentTurn({required this.bubble, required this.fontScale});

  final SessionMessageBubble bubble;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final message = bubble.message;
    final row = bubble.row;
    final view = ChatThreadService.instance.notifier.messageViewOf(message);
    final askedBy = row.askedBy;

    return _HoverActions(
      actions: [
        ChatCopyButton(text: message.text),
        _CopyLinkAction(reference: bubble._reference),
      ],
      child: Container(
        margin: EdgeInsets.only(left: askedBy == null ? 0 : 16),
        padding: EdgeInsets.only(left: askedBy == null ? 0 : 12),
        decoration: BoxDecoration(
          border: switch (askedBy) {
            final ThreadAgentBadge asker => Border(
              left: BorderSide(color: asker.color, width: 2),
            ),
            null => null,
          },
        ),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 6,
          children: [
            if (row.showByline) _ByLine(row: row),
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
          ],
        ),
      ),
    );
  }
}

/// Copiar y copiar referencia, arriba a la derecha del turno, solo con el
/// puntero encima: están para cuando se las busca y no ocupan una línea por
/// mensaje en un paso de veinte turnos.
class _HoverActions extends StatefulWidget {
  const _HoverActions({required this.actions, required this.child});

  final List<Widget> actions;
  final Widget child;

  @override
  State<_HoverActions> createState() => _HoverActionsState();
}

class _HoverActionsState extends State<_HoverActions> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovering = true),
    onExit: (_) => setState(() => _hovering = false),
    child: Stack(
      clipBehavior: .none,
      children: [
        widget.child,
        if (_hovering)
          Positioned(
            top: -4,
            right: 0,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: AppColors.bg,
                shape: AppRadius.control.smoothBorder(
                  side: const BorderSide(color: AppColors.rule),
                ),
              ),
              child: ChatMessageActions(children: widget.actions),
            ),
          ),
      ],
    ),
  );
}

/// «sigla · nombre · consulta de X · hora»: quién habla cuando no es el
/// dueño del paso.
class _ByLine extends StatelessWidget {
  const _ByLine({required this.row});

  final TimelineMessageRow row;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final author = row.author;
    if (author == null) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: .center,
      children: [
        AgentBadge(badge: author),
        Text(
          author.name,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: .w600,
            color: AppColors.ink,
          ),
        ),
        if (row.askedBy case final askedBy?)
          _StepChip(label: t.threadConsultOf(askedBy.name)),
        Text(
          _clockOf(row.message.timestamp),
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

/// La consulta como pastilla sobre el panel.
class _StepChip extends StatelessWidget {
  const _StepChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
      ),
    );
  }
}

/// El cuerpo del mensaje: texto y herramientas en su lugar. Los archivos
/// que cambió van a «Cambios de este paso», al cierre del paso.
class _Body extends StatelessWidget {
  const _Body({
    required this.bubble,
    required this.fontScale,
    required this.foreground,
    this.fontSize = SessionMessageBubble.fontSize,
  });

  final SessionMessageBubble bubble;
  final double fontScale;
  final Color foreground;
  final double fontSize;

  @override
  Widget build(BuildContext context) => ChatMessageBody(
    message: bubble.message,
    parts: bubble.row.parts,
    foreground: foreground,
    fontScale: fontScale,
    fontSize: fontSize,
  );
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
