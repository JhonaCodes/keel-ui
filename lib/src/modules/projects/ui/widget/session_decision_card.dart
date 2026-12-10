import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/pending_request_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/agent_question_card.dart';

/// Hasta dónde vale un permiso concedido. El nombre es el valor que espera
/// `answerSessionDecision`.
enum _GrantScope { once, session, profile, app }

/// La tarjeta de «te está esperando»: una pregunta, un permiso o una
/// aprobación que un agente le pidió al usuario y sin la cual el nodo no
/// sigue.
///
/// Vive sobre el composer, en el mismo lugar que la tarjeta de permiso y el
/// banner del plan, porque es la misma clase de cosa: un turno suspendido
/// esperándote. Muestra una decisión a la vez, la más vieja; la cola entera
/// llega con la fase de permisos bloqueantes.
///
/// Con la altura acotada por [PendingRequestCard]: una pregunta larga se lee
/// entera en el panel de «Ver completo», y los controles para contestar no se
/// van nunca de la pantalla.
class SessionDecisionCard extends StatefulWidget {
  const SessionDecisionCard({
    super.key,
    required this.decision,
    required this.memberHandle,
    this.memberBadge,
    required this.onAnswer,
    required this.onApprove,
    required this.onReject,
    required this.onPermission,
  });

  final SessionDecision decision;
  final String memberHandle;

  /// Who asks, for a question drawn in that agent's color.
  final ThreadAgentBadge? memberBadge;
  final ValueChanged<String> onAnswer;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  /// Un permiso concedido ([grant] true) o rechazado, con hasta dónde vale:
  /// once | session | profile | app.
  final void Function(bool grant, String scope) onPermission;

  @override
  State<SessionDecisionCard> createState() => _SessionDecisionCardState();
}

class _SessionDecisionCardState extends State<SessionDecisionCard> {
  final _controller = TextEditingController();
  bool _answered = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// La única puerta de salida de una respuesta: un doble click —o contestar
  /// en el panel y en la tarjeta— no la manda dos veces.
  void _answer(VoidCallback send) {
    if (_answered) return;
    setState(() => _answered = true);
    send();
  }

  void _submit(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _answer(() => widget.onAnswer(trimmed));
  }

  void _permit(bool grant, _GrantScope scope) =>
      _answer(() => widget.onPermission(grant, scope.name));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final decision = widget.decision;

    if (decision.kind == SessionDecisionKind.question) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: AgentQuestionCard(
          asker: widget.memberBadge,
          askerName: widget.memberHandle,
          body: decision.detail,
          meta: decision.toAskedClock(Localizations.localeOf(context)),
          options: decision.options,
          onOption: _submit,
          isAnswered: _answered,
          answer: AgentAnswerField(
            accent: widget.memberBadge?.color ?? AppColors.brass,
            controller: _controller,
            isAnswered: _answered,
            onSubmit: _submit,
          ),
        ),
      );
    }

    return PendingRequestCard(
      style: .docked,
      icon: decision.kind.toIcon(),
      label: t.pendingRequestWaitingLabel,
      title: t.sessionDecisionTitle(widget.memberHandle, decision.title),
      body: decision.detail,
      isAnswered: _answered,
      actions: switch ((decision.kind, decision.blocking)) {
        (SessionDecisionKind.permission, true) => _PermissionActions(
          isAnswered: _answered,
          onPermit: _permit,
        ),
        (SessionDecisionKind.approval, _) => _ApprovalActions(
          isAnswered: _answered,
          onApprove: () => _answer(widget.onApprove),
          onReject: () => _answer(widget.onReject),
        ),
        (SessionDecisionKind.question || SessionDecisionKind.permission, _) =>
          _AnswerActions(
            options: decision.options,
            controller: _controller,
            isAnswered: _answered,
            onSubmit: _submit,
          ),
      },
    );
  }
}

/// Un permiso que un turno vivo espera: rechazarlo, o concederlo con su
/// alcance.
class _PermissionActions extends StatelessWidget {
  const _PermissionActions({required this.isAnswered, required this.onPermit});

  final bool isAnswered;
  final void Function(bool grant, _GrantScope scope) onPermit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        OutlinedButton(
          onPressed: isAnswered ? null : () => onPermit(false, .once),
          child: Text(t.buttonReject),
        ),
        FilledButton.tonal(
          onPressed: isAnswered ? null : () => onPermit(true, .once),
          child: Text(t.sessionDecisionGrantOnce),
        ),
        FilledButton.tonal(
          onPressed: isAnswered ? null : () => onPermit(true, .session),
          child: Text(t.sessionDecisionGrantSession),
        ),
        FilledButton.tonal(
          onPressed: isAnswered ? null : () => onPermit(true, .profile),
          child: Text(t.sessionDecisionGrantProfile),
        ),
        FilledButton(
          onPressed: isAnswered ? null : () => onPermit(true, .app),
          child: Text(t.sessionDecisionGrantApp),
        ),
      ],
    );
  }
}

/// La aprobación de un paso antes de correrlo.
class _ApprovalActions extends StatelessWidget {
  const _ApprovalActions({
    required this.isAnswered,
    required this.onApprove,
    required this.onReject,
  });

  final bool isAnswered;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        FilledButton.tonal(
          onPressed: isAnswered ? null : onReject,
          child: Text(t.buttonReject),
        ),
        FilledButton(
          onPressed: isAnswered ? null : onApprove,
          child: Text(t.buttonApproveAndContinue),
        ),
      ],
    );
  }
}

/// Una pregunta: las opciones que trajo el agente, o una respuesta libre.
class _AnswerActions extends StatelessWidget {
  const _AnswerActions({
    required this.options,
    required this.controller,
    required this.isAnswered,
    required this.onSubmit,
  });

  final List<String> options;
  final TextEditingController controller;
  final bool isAnswered;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (options.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ...options.map(
                (option) => ActionChip(
                  label: Text(option),
                  onPressed: isAnswered ? null : () => onSubmit(option),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                enabled: !isAnswered,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: t.sessionDecisionAnswerHint,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: onSubmit,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: isAnswered ? null : () => onSubmit(controller.text),
              child: Text(t.sessionDecisionAnswerSubmit),
            ),
          ],
        ),
      ],
    );
  }
}

/// El ícono de cada clase de pedido.
extension _SessionDecisionKindIcon on SessionDecisionKind {
  IconData toIcon() => switch (this) {
    .question => Icons.help_outline_rounded,
    .permission => Icons.lock_open_rounded,
    .approval => Icons.fact_check_outlined,
  };
}

extension _SessionDecisionClock on SessionDecision {
  /// «16:19»: when the agent asked.
  String toAskedClock(Locale locale) =>
      DateFormat.Hm(locale.toString()).format(createdAt.toLocal());
}
