import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/report_elements_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/report_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/modules/agents/model/counterfactual_entry.dart';

/// Un bloque ```contrafactuales: una fila por cambio hecho a propósito para
/// probar que un test lo protege — qué se quitó, qué tests rompieron (como
/// fichas) y por qué. Un cambio que no rompió nada es un hueco en los
/// tests: lleva ○ y lo dice.
class CounterfactualsCard extends StatelessWidget {
  const CounterfactualsCard({super.key, required this.entries});

  final List<CounterfactualEntry> entries;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ThreadReportCard(
        icon: Icons.table_rows_outlined,
        title: t.counterfactualsTitle,
        note: entries.toSummary(t),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            ...entries.indexed.map(
              (entry) =>
                  _CounterfactualRow(entry: entry.$2, isFirst: entry.$1 == 0),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterfactualRow extends StatelessWidget {
  const _CounterfactualRow({required this.entry, required this.isFirst});

  final CounterfactualEntry entry;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReportRow(
      isFirst: isFirst,
      title: entry.change,
      marker: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(
          entry.isCaught ? Icons.close : Icons.radio_button_unchecked,
          size: 13,
          color: entry.isCaught ? AppColors.errInk : AppColors.brass,
        ),
      ),
      fields: [
        ReportRowField(
          label: t.counterfactualBreaks,
          value: switch (entry) {
            CounterfactualEntry(brokenTests: [_, ...]) => NameChips(
              names: entry.brokenTests,
              isFailure: true,
            ),
            CounterfactualEntry(isCaught: true) => ReportRowValue(
              entry.breaksText,
            ),
            _ => ReportRowValue(
              t.counterfactualUncaught,
              color: AppColors.brass,
            ),
          },
        ),
        if (entry.reason.isNotEmpty)
          ReportRowField(
            label: t.counterfactualWhy,
            value: ReportRowValue(entry.reason),
          ),
      ],
    );
  }
}
