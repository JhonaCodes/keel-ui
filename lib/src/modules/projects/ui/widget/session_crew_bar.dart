import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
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
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    crossAxisAlignment: .center,
    children: [
      ...crew.map(
        (entry) => _CrewChip(
          entry: entry,
          onTap: () => onToggle(entry.badge.profileId),
        ),
      ),
      ...trailing,
    ],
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
                  style: const TextStyle(fontSize: 11.5, color: AppColors.ink),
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
