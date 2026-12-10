import 'package:flutter/material.dart';

import 'package:keel_core/modules/projects/model/migration_coverage.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// «▦ Cobertura del cambio · 6 de 8 áreas resueltas · 2 no aplican»: la
/// matriz de áreas de una migración, de a cuatro por fila. Cada celda dice el
/// área, su estado (✓ resuelto, ○ pendiente, — no aplica) y por qué.
///
/// Reemplaza a las tarjetas «Cobertura de migración · 4 lines · View» que se
/// repetían una por área: la cobertura se lee como un todo.
class CoverageMatrixCard extends StatelessWidget {
  const CoverageMatrixCard({super.key, required this.items});

  final List<MigrationCoverageItem> items;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ThreadReportCard(
      icon: Icons.grid_view,
      title: t.threadCoverageTitle,
      details: [ReportHeaderText(items.toSummary(t))],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          spacing: 6,
          children: [
            ...items.toGridRows().map((row) => _CoverageRow(cells: row)),
          ],
        ),
      ),
    );
  }
}

/// Una fila de la grilla: las celdas miden lo mismo de alto, como en una
/// grilla de verdad, aunque una traiga motivo y la de al lado no.
class _CoverageRow extends StatelessWidget {
  const _CoverageRow({required this.cells});

  final List<MigrationCoverageItem?> cells;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: .stretch,
      spacing: 6,
      children: [
        ...cells.map(
          (item) => Expanded(
            child: switch (item) {
              final MigrationCoverageItem item => _CoverageCell(item: item),
              null => const SizedBox.shrink(),
            },
          ),
        ),
      ],
    ),
  );
}

class _CoverageCell extends StatelessWidget {
  const _CoverageCell({required this.item});

  final MigrationCoverageItem item;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: ShapeDecoration(
        shape: AppRadius.control.smoothBorder(
          side: BorderSide(color: item.status.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 3,
        children: [
          Text(
            item.area.toLabel(t),
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: .w600,
              color: AppColors.ink,
            ),
          ),
          Text(
            item.status.toLabel(t),
            style: TextStyle(fontSize: 10.5, color: item.status.ink),
          ),
          if (item.rationale.isNotEmpty)
            Text(
              item.rationale,
              maxLines: 3,
              overflow: .ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.4,
                color: AppColors.inkFaint,
              ),
            ),
        ],
      ),
    );
  }
}
