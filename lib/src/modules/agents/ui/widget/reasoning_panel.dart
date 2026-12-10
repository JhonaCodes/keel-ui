import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';

/// «Thought for N s»: el razonamiento de un turno, plegado bajo una línea.
///
/// La respuesta se lee como texto limpio; lo que el modelo pensó para
/// llegar a ella queda a un click, con un chevron que gira al abrirse y el
/// razonamiento colgado de un borde a la izquierda. Sin [seconds] —un
/// razonamiento que todavía corre, o un turno sin duración registrada— la
/// línea dice «Reasoning» a secas.
class ReasoningPanel extends StatefulWidget {
  const ReasoningPanel({
    super.key,
    required this.text,
    this.seconds,
    this.initiallyExpanded = false,
    this.fontScale = 1,
  });

  final String text;

  /// Cuánto duró el turno que produjo este razonamiento.
  final int? seconds;
  final bool initiallyExpanded;
  final double fontScale;

  @override
  State<ReasoningPanel> createState() => _ReasoningPanelState();
}

class _ReasoningPanelState extends State<ReasoningPanel> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final label = switch (widget.seconds) {
      final int seconds => t.chatThoughtFor(seconds),
      null => t.chatReasoning,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _ThoughtToggle(
          label: label,
          expanded: _expanded,
          fontScale: widget.fontScale,
          onTap: () => setState(() => _expanded = !_expanded),
        ),
        if (_expanded)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 2, 0, 2),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: AppColors.rule, width: 2),
                ),
              ),
              child: Text(
                widget.text,
                style: TextStyle(
                  fontSize: 12.5 * widget.fontScale,
                  height: 1.45,
                  color: AppColors.inkSoft,
                  fontWeight: AppWeights.secondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// La línea que abre y cierra el razonamiento. Tinta suave en reposo, tinta
/// plena con el puntero encima, como el resto de las acciones discretas del
/// hilo.
class _ThoughtToggle extends StatefulWidget {
  const _ThoughtToggle({
    required this.label,
    required this.expanded,
    required this.fontScale,
    required this.onTap,
  });

  final String label;
  final bool expanded;
  final double fontScale;
  final VoidCallback onTap;

  @override
  State<_ThoughtToggle> createState() => _ThoughtToggleState();
}

class _ThoughtToggleState extends State<_ThoughtToggle> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final color = _hovering ? AppColors.ink : AppColors.inkSoft;

    return Semantics(
      button: true,
      expanded: widget.expanded,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedRotation(
                  turns: widget.expanded ? 0.25 : 0,
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  child: Icon(Icons.chevron_right, size: 14, color: color),
                ),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 12 * widget.fontScale,
                    color: color,
                    fontWeight: AppWeights.faint,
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
