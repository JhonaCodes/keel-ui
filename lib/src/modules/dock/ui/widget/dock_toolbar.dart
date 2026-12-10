import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/dock/model/dock_signals.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';

/// La barra vertical del borde derecho, como las tool windows de Android
/// Studio: cada ícono elige qué muestra la columna; el activo, otra vez,
/// la cierra.
class DockToolbar extends StatelessWidget {
  const DockToolbar({
    super.key,
    required this.panel,
    required this.unreadKeelAi,
    required this.flowSignal,
    required this.waitingTickets,
    required this.pendingApprovals,
  });

  final DockPanel panel;
  final int unreadKeelAi;
  final FlowSignal flowSignal;

  /// Tickets del automode esperando «Iniciar trabajo».
  final int waitingTickets;

  /// Aprobaciones esperando en todas las máquinas.
  final int pendingApprovals;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(left: BorderSide(color: AppColors.rule)),
      ),
      child: SizedBox(
        width: 44,
        child: Column(
          children: [
            const SizedBox(height: 10),
            _ToolButton(
              tooltip: t.dockToolKeelAi,
              icon: Icons.chat_bubble_outline,
              selected: panel == DockPanel.keelAi,
              badge: unreadKeelAi > 0 ? _Badge.count(unreadKeelAi) : null,
              onPressed: () =>
                  DockService.instance.notifier.toggle(DockPanel.keelAi),
            ),
            const SizedBox(height: 6),
            _ToolButton(
              tooltip: t.dockToolFlow,
              icon: Icons.account_tree_outlined,
              selected: panel == DockPanel.flow,
              badge: switch (flowSignal) {
                FlowSignal.running => const _Badge.running(),
                FlowSignal.needsYou => const _Badge.needsYou(),
                FlowSignal.idle || FlowSignal.none => null,
              },
              onPressed: () =>
                  DockService.instance.notifier.toggle(DockPanel.flow),
            ),
            const SizedBox(height: 6),
            _ToolButton(
              tooltip: t.dockToolAutomode,
              icon: Icons.move_to_inbox_outlined,
              selected: panel == DockPanel.automode,
              badge: waitingTickets > 0 ? _Badge.count(waitingTickets) : null,
              onPressed: () =>
                  DockService.instance.notifier.toggle(DockPanel.automode),
            ),
            const SizedBox(height: 6),
            _ToolButton(
              tooltip: t.dockToolKeel,
              icon: Icons.verified_user_outlined,
              selected: panel == DockPanel.keel,
              badge: pendingApprovals > 0
                  ? _Badge.count(pendingApprovals)
                  : null,
              onPressed: () =>
                  DockService.instance.notifier.toggle(DockPanel.keel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.tooltip,
    required this.icon,
    required this.selected,
    required this.onPressed,
    this.badge,
  });

  final String tooltip;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;
  final _Badge? badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        preferBelow: false,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Stack(
            clipBehavior: .none,
            children: [
              Positioned.fill(
                child: Material(
                  color: selected ? AppColors.brass : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: onPressed,
                    child: Icon(
                      icon,
                      size: 18,
                      color: selected ? AppColors.onBrass : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
              ?badge,
            ],
          ),
        ),
      ),
    );
  }
}

enum _BadgeKind { count, running, needsYou }

/// La señal sobre un ícono de la barra.
class _Badge extends StatelessWidget {
  const _Badge.count(this.count) : kind = _BadgeKind.count;
  const _Badge.running() : kind = _BadgeKind.running, count = 0;
  const _Badge.needsYou() : kind = _BadgeKind.needsYou, count = 0;

  final _BadgeKind kind;
  final int count;

  @override
  Widget build(BuildContext context) {
    return switch (kind) {
      _BadgeKind.running => const Positioned(
        top: 2,
        right: 2,
        child: DockPulseDot(size: 9, ring: AppColors.bg),
      ),
      _BadgeKind.count => Positioned(
        top: -3,
        right: -4,
        child: _BadgePill(
          label: count > 9 ? '9+' : '$count',
          fill: AppColors.ink,
          ink: AppColors.bg,
        ),
      ),
      _BadgeKind.needsYou => const Positioned(
        top: -3,
        right: -4,
        child: _BadgePill(
          label: '!',
          fill: AppColors.removed,
          ink: AppColors.ink,
        ),
      ),
    };
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({
    required this.label,
    required this.fill,
    required this.ink,
  });

  final String label;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 15),
      height: 15,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: .center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.bg, width: 2),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          height: 1,
          fontWeight: .w700,
          color: ink,
        ),
      ),
    );
  }
}

/// Un punto dorado que late: algo está corriendo. Quieto si el sistema pide
/// menos movimiento.
class DockPulseDot extends StatefulWidget {
  const DockPulseDot({super.key, this.size = 6, this.ring});

  final double size;

  /// Borde que lo separa del ícono de abajo, cuando va encima de algo.
  final Color? ring;

  @override
  State<DockPulseDot> createState() => _DockPulseDotState();
}

class _DockPulseDotState extends State<DockPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ring = widget.ring;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          shape: .circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.brass.withValues(
                alpha: 0.55 * (1 - _pulse.value),
              ),
              spreadRadius: 6 * _pulse.value,
            ),
          ],
        ),
        child: child,
      ),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: AppColors.brass,
          shape: .circle,
          border: ring == null ? null : Border.all(color: ring, width: 1.5),
        ),
      ),
    );
  }
}
