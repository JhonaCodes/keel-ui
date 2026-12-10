import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El GO / NO-GO de un paso como evento del hilo: una franja ancha en verde o
/// en rojo con el veredicto en grande, quién lo dio y cuándo, el resumen, qué
/// se cumplió y qué no (✓ / ✗ / ○), y el siguiente paso como botón.
///
/// Los botones solo aparecen si hay a dónde ir: sin [onNext] no hay
/// «Seguir», sin [onEvidence] no hay «Ver evidencia».
class VerdictEvent extends StatelessWidget {
  const VerdictEvent({
    super.key,
    required this.verdict,
    this.onNext,
    this.nextLabel,
    this.onEvidence,
  });

  final StepVerdict verdict;
  final VoidCallback? onNext;

  /// El texto del botón principal: «Seguir: entregar», «Volver a
  /// implementar». Sin él, «Seguir».
  final String? nextLabel;
  final VoidCallback? onEvidence;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: ShapeDecoration(
        gradient: verdict.wash,
        shape: 12.smoothBorder(side: BorderSide(color: verdict.border)),
      ),
      child: Row(
        spacing: 14,
        children: [
          Text(
            verdict.toBigLabel(t),
            style: TextStyle(
              fontSize: 22,
              fontWeight: .w700,
              letterSpacing: 1,
              color: verdict.bigInk,
            ),
          ),
          Expanded(child: _VerdictBody(verdict: verdict)),
          if (onNext != null || onEvidence != null)
            _VerdictActions(
              onNext: onNext,
              nextLabel: nextLabel ?? t.threadVerdictNext,
              onEvidence: onEvidence,
            ),
        ],
      ),
    );
  }
}

class _VerdictBody extends StatelessWidget {
  const _VerdictBody({required this.verdict});

  final StepVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: verdict.title,
                style: const TextStyle(fontWeight: .w600),
              ),
              TextSpan(text: verdict.toByline(t, locale)),
            ],
          ),
          style: const TextStyle(
            fontSize: 12,
            height: 1.6,
            color: AppColors.ink,
          ),
        ),
        if (verdict.summary.isNotEmpty)
          Text(
            verdict.summary,
            style: const TextStyle(
              fontSize: 12,
              height: 1.6,
              color: AppColors.inkSoft,
            ),
          ),
        if (verdict.checks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...verdict.checks.map((check) => _CheckPill(check: check)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Un criterio del veredicto, como pastilla: informa un estado, no se pulsa.
class _CheckPill extends StatelessWidget {
  const _CheckPill({required this.check});

  final VerdictCheck check;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: ShapeDecoration(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: check.border),
      ),
    ),
    child: Text(
      check.toLabel(AppLocalizations.of(context)),
      style: TextStyle(fontSize: 11, color: check.ink),
    ),
  );
}

class _VerdictActions extends StatelessWidget {
  const _VerdictActions({
    required this.nextLabel,
    this.onNext,
    this.onEvidence,
  });

  final String nextLabel;
  final VoidCallback? onNext;
  final VoidCallback? onEvidence;

  static const _padding = EdgeInsets.symmetric(horizontal: 11, vertical: 5);
  static const _text = TextStyle(fontSize: 11.5, fontFamily: AppFonts.mono);

  /// Los dos botones del mismo ancho, el del más largo.
  @override
  Widget build(BuildContext context) => IntrinsicWidth(
    child: Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      spacing: 6,
      children: [
        if (onNext case final onNext?)
          FilledButton(
            onPressed: onNext,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brass,
              foregroundColor: AppColors.onBrass,
              padding: _padding,
              minimumSize: Size.zero,
              tapTargetSize: .shrinkWrap,
              textStyle: _text.copyWith(fontWeight: .w700),
            ),
            child: Text(nextLabel),
          ),
        if (onEvidence case final onEvidence?)
          OutlinedButton(
            onPressed: onEvidence,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: BorderSide(color: ThreadTones.neutralEdge),
              padding: _padding,
              minimumSize: Size.zero,
              tapTargetSize: .shrinkWrap,
              textStyle: _text,
            ),
            child: Text(AppLocalizations.of(context).threadVerdictEvidence),
          ),
      ],
    ),
  );
}
