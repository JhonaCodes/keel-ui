import 'package:flutter/material.dart';

import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';

/// El punto dorado que late: «acá hay algo corriendo».
///
/// Late con un anillo que se abre y se apaga, como en el mockup, y no
/// parpadeando: algo corriendo es lo normal en esta app, es información y no
/// una alarma. Con «reducir movimiento» queda quieto.
class SidebarPulse extends StatefulWidget {
  const SidebarPulse({super.key});

  @override
  State<SidebarPulse> createState() => _SidebarPulseState();
}

class _SidebarPulseState extends State<SidebarPulse>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(milliseconds: 1800);

  /// El anillo se abre en el primer 80 % del ciclo y descansa el resto.
  static const _ring = Interval(0, 0.8, curve: Curves.easeOut);

  /// Lo fuerte que arranca el anillo antes de apagarse.
  static const _ringAlpha = 0.55;

  late final _controller = AnimationController(vsync: this, duration: _period);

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
    final brass = Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _ring.transform(_controller.value);
        return Container(
          width: SidebarMetrics.pulse,
          height: SidebarMetrics.pulse,
          decoration: BoxDecoration(
            color: brass,
            shape: .circle,
            boxShadow: [
              BoxShadow(
                color: brass.withValues(alpha: _ringAlpha * (1 - progress)),
                spreadRadius: SidebarMetrics.pulseRing * progress,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// El punto que late con cuántas cosas corren al lado, en dorado.
///
/// A diferencia de `RunningDot`, el número se escribe también cuando es uno:
/// en el sidebar el número es el dato, no un adorno del punto.
class SidebarRunningCount extends StatelessWidget {
  const SidebarRunningCount({super.key, required this.label});

  /// El número ya escrito.
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: .min,
      children: [
        const SidebarPulse(),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: SidebarMetrics.smallSize,
            fontWeight: .w400,
            color: theme.colorScheme.primary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
