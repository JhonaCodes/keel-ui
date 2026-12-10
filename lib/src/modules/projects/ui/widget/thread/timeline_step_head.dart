import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/shared/num_extension.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/thread_timeline_presentation.dart';

/// La cabeza de un paso: el título con cuánto tardó («✓ 6 min», «● en curso
/// · 4 min», «pendiente»), quién lo hace con su sigla y cuántas herramientas
/// y subagentes usó, y —si usó muchas— el resumen que las pliega.
class TimelineStepHead extends StatelessWidget {
  const TimelineStepHead({super.key, required this.row});

  final TimelineStepHeadRow row;

  @override
  Widget build(BuildContext context) {
    final step = row.step;
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _StepTitleLine(step: step),
        if (step.owner case final owner?
            when step.status != ThreadStepStatus.pending)
          _OwnerLine(owner: owner, step: step),
        if (row.foldKey.isNotEmpty)
          ToolTotalsStrip(
            totals: step.toolTotals,
            count: step.toolRows.length,
            foldKey: row.foldKey,
          ),
      ],
    );
  }
}

class _StepTitleLine extends StatelessWidget {
  const _StepTitleLine({required this.step});

  final ThreadStep step;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      // El título resaltado en el color de su punto: entre muchos pasos se
      // encuentra cada uno de un vistazo.
      Flexible(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: step.status.dotFill.withValues(alpha: 0.16),
            shape: AppRadius.control.smoothBorder(
              side: BorderSide(
                color: step.status.dotFill.withValues(alpha: 0.35),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Text(
              step.title,
              maxLines: 2,
              overflow: .ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: .w600,
                color: step.status.titleInk,
              ),
            ),
          ),
        ),
      ),
      const Spacer(),
      Text(
        step.toStatusLabel(AppLocalizations.of(context)),
        style: TextStyle(fontSize: 11, color: step.status.metaInk),
      ),
    ],
  );
}

/// «PL planner · 9 herramientas · 1 subagente».
class _OwnerLine extends StatelessWidget {
  const _OwnerLine({required this.owner, required this.step});

  final ThreadAgentBadge owner;
  final ThreadStep step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 8),
    child: Row(
      spacing: 6,
      children: [
        AgentBadge(badge: owner, size: 16),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                // El nombre en el color de su sigla: se reconoce de un vistazo.
                TextSpan(
                  text: owner.name,
                  style: TextStyle(color: owner.color, fontWeight: .w500),
                ),
                TextSpan(
                  text: step.toOwnerExtras(AppLocalizations.of(context)),
                ),
              ],
            ),
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.inkSoft,
              fontWeight: AppWeights.secondary,
            ),
          ),
        ),
      ],
    ),
  );
}
