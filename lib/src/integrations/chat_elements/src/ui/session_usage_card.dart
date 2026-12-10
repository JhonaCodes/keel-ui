import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// «◔ Uso de la sesión»: una barra por agente con su parte del total, en el
/// color que lo identifica en el proyecto, y su tiempo. Los subagentes van
/// juntos y apagados, con sus tokens.
class SessionUsageCard extends StatelessWidget {
  const SessionUsageCard({super.key, required this.rows});

  final List<AgentUsageRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ThreadReportCard(
      icon: Icons.donut_large,
      title: t.threadUsageTitle,
      details: [ReportHeaderText(t.threadUsageSubtitle)],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          spacing: 6,
          children: [...rows.map((row) => _UsageRow(row: row))],
        ),
      ),
    );
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({required this.row});

  final AgentUsageRow row;

  static const _nameWidth = 150.0;
  static const _valueWidth = 104.0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      spacing: 10,
      children: [
        SizedBox(
          width: _nameWidth,
          child: Text(
            row.toNameLabel(t),
            maxLines: 1,
            overflow: .ellipsis,
            style: TextStyle(fontSize: 11.5, color: row.nameInk),
          ),
        ),
        Expanded(child: _UsageBar(row: row)),
        SizedBox(
          width: _valueWidth,
          child: Text(
            row.toValueLabel(t),
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
          ),
        ),
      ],
    );
  }
}

class _UsageBar extends StatelessWidget {
  const _UsageBar({required this.row});

  final AgentUsageRow row;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: Container(
      height: 8,
      color: AppColors.raise,
      alignment: .centerLeft,
      child: FractionallySizedBox(
        widthFactor: row.barFraction,
        heightFactor: 1,
        child: ColoredBox(color: row.barColor),
      ),
    ),
  );
}
