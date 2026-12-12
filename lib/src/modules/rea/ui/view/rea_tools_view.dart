import 'package:flutter/material.dart';

import 'package:keel_core/integrations/rea/rea.dart' show ReaToolInfo;
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';

/// Una tarjeta por tool: qué hace, cómo se usa, de qué depende y si ya está
/// compilada o queda pendiente (con su tarea).
class ReaToolsView extends StatelessWidget {
  const ReaToolsView({
    super.key,
    required this.available,
    required this.pending,
  });

  final List<ReaToolInfo> available;
  final List<ReaToolInfo> pending;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        CatalogGroupHeader(label: t.reaToolsTitle(available.length)),
        for (final tool in available) ReaToolCard(tool: tool),
        CatalogGroupHeader(label: t.reaPendingTitle(pending.length)),
        for (final tool in pending) ReaToolCard(tool: tool),
      ],
    );
  }
}

class ReaToolCard extends StatelessWidget {
  const ReaToolCard({super.key, required this.tool});

  final ReaToolInfo tool;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      key: ValueKey('rea-tool-${tool.name}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.rule),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Flexible(
                child: SelectableText(
                  tool.name,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontFamily: 'monospace',
                    color: AppColors.ink,
                  ),
                ),
              ),
              CatalogPill(label: tool.group),
              CatalogPill(
                label: tool.isAvailable ? t.reaToolAvailable : t.reaToolPending,
                tone: tool.isAvailable ? CatalogTone.green : CatalogTone.faint,
              ),
            ],
          ),
          CatalogDetailText(tool.purpose),
          CatalogDetailGrid(
            entries: [
              (t.reaToolUsageLabel, CatalogDetailText(tool.usage, soft: true)),
              (
                t.reaToolDependencyLabel,
                CatalogDetailText(tool.dependency, soft: true),
              ),
              if (!tool.isAvailable)
                (
                  t.reaToolTaskLabel,
                  CatalogDetailText(tool.taskRef, soft: true),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
