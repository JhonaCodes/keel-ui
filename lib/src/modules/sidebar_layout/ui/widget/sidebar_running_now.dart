import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_running_session.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_heading.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_pulse.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/sidebar_layout_viewmodel.dart';

/// «En curso · N»: una fila por sesión que está corriendo, plegable.
///
/// Es un atajo, no otra copia del árbol: un clic abre ESA sesión en su
/// proyecto y no despliega nada acá. Sin nada corriendo no ocupa lugar.
class SidebarRunningNow extends StatelessWidget {
  const SidebarRunningNow({
    super.key,
    required this.sessions,
    required this.onOpen,
  });

  final List<SidebarRunningSession> sessions;
  final void Function(String projectId, String sessionId) onOpen;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) return const SizedBox.shrink();
    return ReactiveViewModelBuilder<SidebarLayoutViewModel, SidebarLayoutState>(
      viewmodel: SidebarLayoutService.instance.notifier,
      build: (state, layout, keep) => Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          SidebarHeading(
            label: AppLocalizations.of(
              context,
            ).sidebarRunningNow(sessions.length),
            expanded: !layout.isRunningNowFolded,
            onToggle: layout.toggleRunningNow,
          ),
          if (!layout.isRunningNowFolded)
            ...sessions.map(
              (session) => _RunningRow(
                session: session,
                onTap: () => onOpen(session.projectId, session.sessionId),
              ),
            ),
        ],
      ),
    );
  }
}

/// «**con-app** · CON-2797    5/7», con el punto que late adelante.
class _RunningRow extends StatefulWidget {
  const _RunningRow({required this.session, required this.onTap});

  final SidebarRunningSession session;
  final VoidCallback onTap;

  @override
  State<_RunningRow> createState() => _RunningRowState();
}

class _RunningRowState extends State<_RunningRow> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final session = widget.session;
    final style = theme.textTheme.bodySmall?.copyWith(
      fontSize: SidebarMetrics.rowSize,
      color: _hovering ? scheme.onSurface : scheme.onSurfaceVariant,
    );

    return Tooltip(
      message: t.sidebarRunningSessionTooltip(
        session.projectName,
        session.title,
      ),
      waitDuration: const Duration(milliseconds: 600),
      child: InkWell(
        onTap: widget.onTap,
        onHover: (hovering) => setState(() => _hovering = hovering),
        hoverColor: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              const SizedBox(width: 8, child: Center(child: SidebarPulse())),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: session.projectName,
                        style: TextStyle(
                          fontWeight: .w500,
                          color: scheme.onSurface,
                        ),
                      ),
                      const TextSpan(text: SidebarGlyphs.separator),
                      TextSpan(text: session.shortTitle),
                    ],
                  ),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: style,
                ),
              ),
              if (session.hasPlan) ...[
                const SizedBox(width: 8),
                Text(
                  t.sidebarPlanProgress(session.planDone, session.planTotal),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: SidebarMetrics.smallSize,
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
