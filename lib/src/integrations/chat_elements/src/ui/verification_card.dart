import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/report_elements_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/report_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/modules/agents/model/verification_check.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';

/// Un bloque ```verificacion como la tarjeta «✓ Verificación»: un chequeo
/// por fila con su estado, qué se verificó, el comando como ficha, el
/// resultado, las métricas y una pastilla. El encabezado cuenta cuántos
/// quedaron en cada estado.
///
/// Va en el lugar del mensaje donde el agente escribió el bloque, no al
/// final.
class VerificationCard extends StatelessWidget {
  const VerificationCard({super.key, required this.checks});

  final List<VerificationCheck> checks;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ThreadReportCard(
        icon: Icons.check,
        title: t.verificationTitle,
        details: [ReportHeaderText(checks.toSummary(t))],
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            ...checks.indexed.map(
              (entry) => _CheckRow(check: entry.$2, isFirst: entry.$1 == 0),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un chequeo. A lo ancho, en cuatro columnas como el mockup (marca,
/// etiqueta de 150, detalle, pastilla); en el dock de 320 px el detalle baja
/// debajo de la etiqueta para no apretarse.
class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.isFirst});

  final VerificationCheck check;
  final bool isFirst;

  static const _wideFrom = 480.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: isFirst
          ? null
          : const Border(top: BorderSide(color: AppColors.raise)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= _wideFrom
            ? _WideCheck(check: check)
            : _NarrowCheck(check: check),
      ),
    ),
  );
}

class _WideCheck extends StatelessWidget {
  const _WideCheck({required this.check});

  final VerificationCheck check;

  static const _labelWidth = 150.0;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: 10,
    children: [
      _CheckMarker(check: check),
      SizedBox(
        width: _labelWidth,
        child: _CheckLabel(check: check),
      ),
      Expanded(child: _CheckDetail(check: check)),
      _CheckPill(check: check),
    ],
  );
}

class _NarrowCheck extends StatelessWidget {
  const _NarrowCheck({required this.check});

  final VerificationCheck check;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: 8,
    children: [
      _CheckMarker(check: check),
      Expanded(
        child: Column(
          crossAxisAlignment: .start,
          spacing: 3,
          children: [
            Row(
              crossAxisAlignment: .start,
              spacing: 8,
              children: [
                Expanded(child: _CheckLabel(check: check)),
                _CheckPill(check: check),
              ],
            ),
            _CheckDetail(check: check),
          ],
        ),
      ),
    ],
  );
}

class _CheckMarker extends StatelessWidget {
  const _CheckMarker({required this.check});

  final VerificationCheck check;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Icon(check.status.icon, size: 13, color: check.status.color),
  );
}

class _CheckLabel extends StatelessWidget {
  const _CheckLabel({required this.check});

  final VerificationCheck check;

  @override
  Widget build(BuildContext context) => Text(
    check.label,
    style: const TextStyle(
      fontSize: 12,
      height: 1.5,
      fontWeight: .w600,
      color: AppColors.ink,
    ),
  );
}

class _CheckPill extends StatelessWidget {
  const _CheckPill({required this.check});

  final VerificationCheck check;

  @override
  Widget build(BuildContext context) => StatusPill(
    label: check.toPillLabel(AppLocalizations.of(context)),
    color: check.status.pillText,
    borderColor: check.status.pillBorder,
  );
}

/// El comando, las métricas y el resultado de un chequeo.
class _CheckDetail extends StatelessWidget {
  const _CheckDetail({required this.check});

  final VerificationCheck check;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      if (check.command.isNotEmpty) CommandChip(command: check.command),
      if (check.hasMetrics) _Metrics(check: check),
      if (check.result.isNotEmpty)
        MarkdownText(check.result, color: AppColors.inkSoft, fontSize: 12),
    ],
  );
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.check});

  final VerificationCheck check;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Wrap(
      spacing: 14,
      runSpacing: 2,
      children: [
        ...check.metrics.map(
          (metric) => _Metric(parts: metric.toMetricParts(), check: check),
        ),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.parts, required this.check});

  final ({String value, String label}) parts;
  final VerificationCheck check;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        if (parts.value.isNotEmpty)
          TextSpan(
            text: '${parts.value} ',
            style: TextStyle(fontWeight: .w600, color: check.status.color),
          ),
        TextSpan(text: parts.label),
      ],
    ),
    style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.ink),
  );
}
