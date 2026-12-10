import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/report_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/modules/agents/model/markdown_table.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';

/// Una tabla markdown de un mensaje como una tarjeta por fila: la primera
/// columna es el título y el resto va debajo como «encabezado · valor». Nunca
/// se desplaza de costado: a 320 px (el dock de Keel AI) y a 900 se lee
/// igual. Una celda con una lista de nombres entre comillas va como fichas.
///
/// El encabezado lleva la línea que presentaba la tabla, si había una, y
/// cuántas filas tiene.
class MarkdownTableCard extends StatelessWidget {
  const MarkdownTableCard({super.key, required this.table});

  final MarkdownTable table;

  @override
  Widget build(BuildContext context) {
    final records = table.records;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ThreadReportCard(
        icon: Icons.table_rows_outlined,
        title: table.intro,
        note: AppLocalizations.of(context).markdownTableRows(records.length),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            ...records.indexed.map(
              (entry) => _TableRow(record: entry.$2, isFirst: entry.$1 == 0),
            ),
          ],
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.record, required this.isFirst});

  final MarkdownTableRecord record;
  final bool isFirst;

  @override
  Widget build(BuildContext context) => ReportRow(
    isFirst: isFirst,
    title: record.title.withoutInlineMarks,
    fields: [
      ...record.fields.map(
        (field) => ReportRowField(
          label: field.label.withoutInlineMarks,
          value: switch (field.names) {
            [_, ...] => NameChips(names: field.names),
            _ => MarkdownText(field.value, color: AppColors.ink, fontSize: 12),
          },
        ),
      ),
    ],
  );
}
