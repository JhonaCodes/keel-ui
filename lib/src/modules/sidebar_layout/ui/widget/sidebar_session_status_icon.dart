import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_session_state.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';

/// Cómo está una sesión, en el lugar de 14 puntos al principio de su fila:
/// ✓ verde terminada, anillo dorado girando mientras corre un turno, rojo
/// fallida, y un círculo apagado abierta sin nada corriendo.
class SidebarSessionStatusIcon extends StatelessWidget {
  const SidebarSessionStatusIcon({super.key, required this.state});

  final SidebarSessionState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 14,
      child: Center(
        child: switch (state) {
          .finished => Icon(Icons.check, size: 13, color: scheme.tertiary),
          .failed => Icon(Icons.close, size: 13, color: scheme.error),
          .working => Tooltip(
            message: AppLocalizations.of(context).tooltipWorkingNow,
            child: const _SpinningRing(),
          ),
          .idle => Icon(
            Icons.circle_outlined,
            size: SidebarMetrics.spinner,
            color: scheme.outline,
          ),
        },
      ),
    );
  }
}

/// El anillo dorado abierto que gira, como `.ic-run` del mockup. Con
/// «reducir movimiento» queda quieto.
class _SpinningRing extends StatefulWidget {
  const _SpinningRing();

  @override
  State<_SpinningRing> createState() => _SpinningRingState();
}

class _SpinningRingState extends State<_SpinningRing>
    with SingleTickerProviderStateMixin {
  static const _turn = Duration(seconds: 1);

  /// Tres cuartos del anillo: el cuarto que falta es lo que se ve girar.
  static const _arc = 0.75;

  late final _controller = AnimationController(vsync: this, duration: _turn);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: SizedBox.square(
        dimension: SidebarMetrics.spinner,
        child: CircularProgressIndicator(
          value: _arc,
          strokeWidth: SidebarMetrics.spinnerStroke,
          color: Theme.of(context).colorScheme.primary,
          backgroundColor: Colors.transparent,
        ),
      ),
    );
  }
}
