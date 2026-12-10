import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_crew_entry.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/thread_timeline_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El equipo de la sesión bajo el título: una ficha por miembro con su
/// sigla en su color, su nombre en tinta normal y su puesto («dueño»,
/// «auditor»). Tocar una acota el hilo a ese agente.
class SessionCrewBar extends StatelessWidget {
  const SessionCrewBar({
    super.key,
    required this.crew,
    required this.onToggle,
    this.trailing = const [],
  });

  final List<ThreadCrewEntry> crew;
  final ValueChanged<String> onToggle;

  /// Lo que sigue al equipo: el filtro del hilo y sumar agentes.
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      // Una sola línea: lo que no entra se corta, nunca baja de renglón; el
      // equipo entero está en «Equipo · N».
      Expanded(
        child: ClipRect(
          child: SingleChildScrollView(
            scrollDirection: .horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              spacing: 6,
              children: [
                ...crew.inLine.map(
                  (entry) => _CrewChip(
                    entry: entry,
                    onTap: () => onToggle(entry.badge.profileId),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      _CrewPanelButton(crew: crew, onToggle: onToggle),
      ...trailing,
    ],
  );
}

/// «Equipo · 29»: el equipo completo en el panel lateral.
class _CrewPanelButton extends StatelessWidget {
  const _CrewPanelButton({required this.crew, required this.onToggle});

  final List<ThreadCrewEntry> crew;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => showFormPanel<void>(
      context,
      width: 420,
      child: _CrewPanel(crew: crew, onToggle: onToggle),
    ),
    icon: const Icon(Icons.groups_2_outlined, size: 15),
    label: Text(
      AppLocalizations.of(context).threadCrewAll(crew.length),
      maxLines: 1,
      softWrap: false,
    ),
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.ink,
      side: const BorderSide(color: AppColors.userBubbleBorder),
      minimumSize: const Size(0, 28),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: const TextStyle(
        fontFamily: AppFonts.mono,
        fontSize: 11.5,
        fontWeight: .w600,
      ),
    ),
  );
}

/// El equipo entero, uno por línea. Elegir un agente acota el hilo a él y
/// cierra el panel para ver el resultado.
class _CrewPanel extends StatelessWidget {
  const _CrewPanel({required this.crew, required this.onToggle});

  final List<ThreadCrewEntry> crew;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 6,
      children: [
        Text(
          AppLocalizations.of(context).threadCrewAll(crew.length),
          style: const TextStyle(fontSize: 15, fontWeight: .w600),
        ),
        Text(
          AppLocalizations.of(context).threadCrewPanelHint,
          style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView(
            children: [
              ...crew.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Align(
                    alignment: .centerLeft,
                    child: _CrewChip(
                      entry: entry,
                      onTap: () {
                        onToggle(entry.badge.profileId);
                        Navigator.of(context).maybePop();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CrewChip extends StatelessWidget {
  const _CrewChip({required this.entry, required this.onTap});

  final ThreadCrewEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tag = entry.toTag(t);
    final shape = AppRadius.control.smoothBorder(
      side: const BorderSide(color: AppColors.rule),
    );
    return Tooltip(
      message: t.threadCrewFilter(entry.badge.name),
      child: Material(
        color: entry.isSelected ? AppColors.raise : Colors.transparent,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          hoverColor: AppColors.raise,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3, 3, 8, 3),
            child: Row(
              mainAxisSize: .min,
              spacing: 6,
              children: [
                AgentBadge(badge: entry.badge),
                Text(
                  entry.badge.name,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: entry.badge.color,
                    fontWeight: .w500,
                  ),
                ),
                if (tag.isNotEmpty)
                  Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkFaint,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
