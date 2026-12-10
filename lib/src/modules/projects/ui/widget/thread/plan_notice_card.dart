import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_elapsed_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/modules/projects/model/thread/plan_notice.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/plan/plan_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// The session's plan as the thread shows it: «☰ Plan de trabajo», what it
/// is about, «4 de 6» and a thin progress bar, then one numbered line per
/// point with its state, the verb in bold, code names as chips and who does
/// it on the right with its badge.
class PlanNoticeCard extends StatelessWidget {
  const PlanNoticeCard({super.key, required this.plan});

  final PlanNotice plan;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: .antiAlias,
    decoration: ShapeDecoration(
      color: AppColors.panel,
      shape: 12.smoothBorder(side: const BorderSide(color: AppColors.rule)),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _PlanNoticeHeader(plan: plan),
        _PlanNoticeProgress(plan: plan),
        for (final (index, point) in plan.points.indexed)
          _PlanNoticeLine(point: point, isFirst: index == 0),
        if (plan.trailing.isNotEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.rule)),
            ),
            child: MarkdownText(
              plan.trailing,
              color: AppColors.inkSoft,
              fontSize: 12,
            ),
          ),
      ],
    ),
  );
}

class _PlanNoticeHeader extends StatelessWidget {
  const _PlanNoticeHeader({required this.plan});

  final PlanNotice plan;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 10,
        children: [
          const Text(PlanNoticeGlyphs.plan, style: TextStyle(fontSize: 13)),
          Text(
            t.planNoticeTitle,
            maxLines: 1,
            style: const TextStyle(fontSize: 13, fontWeight: .w600),
          ),
          Expanded(
            child: Text(
              plan.subject,
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.inkSoft,
                fontWeight: AppWeights.secondary,
              ),
            ),
          ),
          Text(
            t.planNoticeProgress(plan.done, plan.total),
            maxLines: 1,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.inkSoft,
              fontWeight: AppWeights.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Green for what is done, brass for what is running, on a dark track.
class _PlanNoticeProgress extends StatelessWidget {
  const _PlanNoticeProgress({required this.plan});

  final PlanNotice plan;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 0, 14, 2),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 3,
        child: ColoredBox(
          color: AppColors.raise,
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                SizedBox(
                  width: constraints.maxWidth * plan.doneRatio,
                  child: const ColoredBox(color: AppColors.added),
                ),
                SizedBox(
                  width: constraints.maxWidth * plan.runningRatio,
                  child: const ColoredBox(color: AppColors.brass),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PlanNoticeLine extends StatelessWidget {
  const _PlanNoticeLine({required this.point, required this.isFirst});

  final PlanNoticePoint point;
  final bool isFirst;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: isFirst ? Colors.transparent : AppColors.raise),
      ),
    ),
    child: Row(
      spacing: 10,
      children: [
        SizedBox(
          width: 24,
          child: Text(
            '${point.number}',
            textAlign: .right,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.inkFaint,
              fontWeight: AppWeights.secondary,
            ),
          ),
        ),
        SizedBox(
          width: 22,
          child: Text(
            point.status.glyph,
            textAlign: .center,
            style: TextStyle(fontSize: 12, color: point.status.ink),
          ),
        ),
        Expanded(child: _PlanNoticeText(point: point)),
        _PlanNoticeOwner(point: point),
      ],
    ),
  );
}

/// «**Decidir el mensaje** en el ViewModel según `isEnquiryOrderType`».
class _PlanNoticeText extends StatelessWidget {
  const _PlanNoticeText({required this.point});

  final PlanNoticePoint point;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: point.lead,
          style: const TextStyle(fontWeight: .w600, color: AppColors.ink),
        ),
        const TextSpan(text: ' '),
        for (final segment in point.rest)
          switch (segment.isCode) {
            true => WidgetSpan(
              alignment: .middle,
              child: _CodeChip(text: segment.text),
            ),
            false => TextSpan(text: segment.text),
          },
      ],
    ),
    style: TextStyle(
      fontSize: 13,
      height: 1.5,
      color: AppColors.inkSoft,
      fontWeight: AppWeights.secondary,
      decoration: point.status.decoration,
    ),
  );
}

/// A code name inside a point: a chip in brass, not clickable.
class _CodeChip extends StatelessWidget {
  const _CodeChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    decoration: ShapeDecoration(
      color: AppColors.raise,
      shape: 4.smoothBorder(),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        color: AppColors.brass,
        fontWeight: FontWeight.w400,
      ),
    ),
  );
}

/// Who does the point: its badge and name, never split across lines.
class _PlanNoticeOwner extends StatelessWidget {
  const _PlanNoticeOwner({required this.point});

  final PlanNoticePoint point;

  @override
  Widget build(BuildContext context) => switch (point.owner) {
    final owner? => Row(
      mainAxisSize: .min,
      spacing: 6,
      children: [
        AgentBadge(badge: owner, size: 18),
        Text(
          owner.name,
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(fontSize: 11.5, color: AppColors.ink),
        ),
      ],
    ),
    null => Text(
      point.ownerRole,
      maxLines: 1,
      softWrap: false,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
    ),
  };
}

abstract final class PlanNoticeGlyphs {
  static const plan = '☰';
}

extension AgentQuestionNoticePresentation on AgentQuestionNotice {
  /// «hace 2 min · el paso espera tu respuesta», or just «hace 2 min» once
  /// answered.
  String toMeta(AppLocalizations t) => [
    askedAt.toElapsed(t),
    if (isWaiting) t.agentQuestionWaiting,
  ].join(PlanGlyphs.separator);
}
