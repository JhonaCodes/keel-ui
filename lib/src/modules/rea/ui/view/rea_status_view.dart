import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';

/// El estado de REA en esta instancia: servidor, workflow y cuántas tools
/// hay compiladas y pendientes, más cómo se usa.
class ReaStatusView extends StatelessWidget {
  const ReaStatusView({
    super.key,
    required this.serverRunning,
    required this.workflowSeeded,
    required this.availableCount,
    required this.pendingCount,
  });

  final bool serverRunning;
  final bool workflowSeeded;
  final int availableCount;
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CatalogGroupHeader(label: t.reaStatusTitle),
        CatalogDetailGrid(
          entries: [
            (
              t.reaServerLabel,
              _ReaStatusValue(
                text: serverRunning ? t.reaServerRunning : t.reaServerIdle,
                tone: serverRunning ? CatalogTone.green : CatalogTone.faint,
              ),
            ),
            (
              t.reaWorkflowLabel,
              _ReaStatusValue(
                text: workflowSeeded
                    ? t.reaWorkflowSeeded
                    : t.reaWorkflowMissing,
                tone: workflowSeeded ? CatalogTone.green : CatalogTone.red,
              ),
            ),
            (
              t.reaToolsLabel,
              CatalogDetailText(t.reaToolCounts(availableCount, pendingCount)),
            ),
            (t.reaUsageLabel, CatalogDetailText(t.reaUsage)),
          ],
        ),
      ],
    );
  }
}

class _ReaStatusValue extends StatelessWidget {
  const _ReaStatusValue({required this.text, required this.tone});

  final String text;
  final CatalogTone tone;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      CatalogStatusDot(tone: tone),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.ink),
        ),
      ),
    ],
  );
}
