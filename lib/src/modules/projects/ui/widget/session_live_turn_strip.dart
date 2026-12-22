import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

import 'package:keel_core/modules/projects/model/session_live_turn.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_live_line.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/reasoning_panel.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/turn_author_avatar.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';

/// Lo que está haciendo, ahora mismo, el miembro que tiene el turno: su
/// avatar y su nombre como en cualquier turno del hilo, y al lado la línea
/// en vivo «pensando… 4 s · Leyendo lib/main.dart».
///
/// El chat 1:1 deja esa línea anónima —ahí hay un solo agente—. Acá no: en
/// un hilo compartido, «leyendo un archivo» no dice nada hasta saber cuál
/// de los cuatro lee. El turno llega resuelto por [SessionThreadViewModel].
class SessionLiveTurnStrip extends StatelessWidget {
  const SessionLiveTurnStrip({super.key, required this.turn});

  final SessionLiveTurnView turn;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              Semantics(
                label: t.sessionTurnOpen,
                // The avatar's initial would be read as part of the label,
                // right before the full name.
                excludeSemantics: true,
                child: TurnAuthorAvatar(
                  color: memberColorFor(turn.memberIndex),
                  name: turn.name,
                ),
              ),
              Text(
                turn.name,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Flexible(
                child: ChatLiveLine(
                  // Una línea por turno: el reloj arranca de nuevo cuando el
                  // turno pasa a otro miembro.
                  key: ValueKey(turn.clockKey),
                  clockKey: turn.clockKey,
                  status: switch ((turn.awaitingOutput, turn.phase)) {
                    (true, _) => t.sessionAwaitingOutput,
                    (false, TurnPhase.thinking) => t.turnPhaseThinking,
                    (false, TurnPhase.writing) => t.turnPhaseWriting,
                    (false, TurnPhase.working) => t.turnPhaseWorking,
                  },
                  detail: turn.activity,
                ),
              ),
            ],
          ),
          if (turn.reasoning case final reasoning?)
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
