import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_core/integrations/git_worktree/git_worktree.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_blocker.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_chip.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_factor.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_item.dart';
import 'package:keel_ui/src/modules/projects/model/closing/closing_kpi.dart';
import 'package:keel_ui/src/modules/projects/model/closing/session_closing_summary.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/closing/confidence_gauge_painter.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/closing/session_closing_presentation.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El cierre de una sesión, al final del hilo: verde cuando salió el PR o
/// la revisión cerró en GO, violeta cuando ese PR ya se mergeó, rojo cuando
/// se frenó.
///
/// Arriba la confianza, el título y los botones (abrir el PR o volver a
/// implementar, y copiar el resumen). Después, en rojo, qué la frenó; qué
/// se hizo y qué no (y por qué); los tests y qué prueban; cómo se calculó
/// la confianza; dónde tocó; y lo que se tuvo en cuenta.
class SessionClosingCard extends StatelessWidget {
  const SessionClosingCard({
    super.key,
    required this.summary,
    required this.projectId,
    required this.sessionId,
  });

  final SessionClosingSummary summary;
  final String projectId;
  final String sessionId;

  static const radius = 14.0;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: .antiAlias,
    decoration: ShapeDecoration(
      gradient: LinearGradient(
        begin: .topCenter,
        end: .bottomCenter,
        colors: summary.wash,
      ),
      shape: radius.smoothBorder(side: BorderSide(color: summary.edge)),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _ClosingHeader(
          summary: summary,
          projectId: projectId,
          sessionId: sessionId,
        ),
        if (summary.blockers.isNotEmpty) _BlockersSection(summary: summary),
        if (summary.done.isNotEmpty || summary.notDone.isNotEmpty)
          _DoneGrid(summary: summary),
        if (summary.kpis.isNotEmpty) _TestsSection(summary: summary),
        if (summary.factors.isNotEmpty) _ConfidenceSection(summary: summary),
        if (!summary.impact.isEmpty) _TouchedSection(summary: summary),
        if (summary.cleanup.isNotEmpty) _CleanupSection(summary: summary),
        _ContextSection(summary: summary),
      ],
    ),
  );
}

/// El anillo, el título en una línea, el subtítulo y los botones.
class _ClosingHeader extends StatelessWidget {
  const _ClosingHeader({
    required this.summary,
    required this.projectId,
    required this.sessionId,
  });

  final SessionClosingSummary summary;
  final String projectId;
  final String sessionId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 14,
        children: [
          if (summary.confidence != null) _ConfidenceGauge(summary: summary),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 3,
              children: [
                Text(
                  summary.toTitle(t),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: .w700,
                    color: summary.titleColor,
                  ),
                ),
                Text(
                  summary.toSubtitle(t),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          if (summary.pullRequest case (number: _, url: final url))
            _PrimaryButton(
              label: summary.toPullRequestLabel(t),
              color: summary.pullRequestButtonColor,
              ink: summary.pullRequestButtonInk,
              onPressed: () => openExternalUrl(url),
            )
          else if (summary.retryNodeId case final nodeId?)
            _PrimaryButton(
              label: t.closingRetry,
              color: AppColors.brass,
              ink: AppColors.onBrass,
              onPressed: () => unawaited(
                ProjectsService.instance.notifier.retryWorkNode(
                  projectId,
                  sessionId,
                  nodeId,
                ),
              ),
            ),
          _CopySummaryButton(markdown: summary.toMarkdown(t)),
        ],
      ),
    );
  }
}

/// «87%» sobre «confianza», dentro del anillo.
class _ConfidenceGauge extends StatelessWidget {
  const _ConfidenceGauge({required this.summary});

  final SessionClosingSummary summary;

  static const _size = 84.0;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _size,
    child: Stack(
      alignment: .center,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: ConfidenceGaugePainter(
                value: summary.confidenceShare,
                color: summary.gaugeColor,
                track: ClosingTones.gaugeTrack,
              ),
            ),
          ),
        ),
        Column(
          mainAxisSize: .min,
          children: [
            Text(
              summary.confidenceLabel,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: .w700,
                color: AppColors.ink,
              ),
            ),
            Text(
              AppLocalizations.of(context).closingConfidence,
              style: const TextStyle(
                fontSize: 8,
                color: AppColors.inkSoft,
                fontWeight: AppWeights.secondary,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.color,
    required this.ink,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: ink,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      minimumSize: Size.zero,
      tapTargetSize: .shrinkWrap,
      shape: AppRadius.control.smoothBorder(),
      textStyle: const TextStyle(
        fontFamily: AppFonts.mono,
        fontSize: 11.5,
        fontWeight: .w700,
      ),
    ),
    child: Text(label, maxLines: 1, softWrap: false),
  );
}

/// «⧉ copiar resumen»: la tarjeta en markdown. Pasa a «✓ copiado» un
/// momento.
class _CopySummaryButton extends StatefulWidget {
  const _CopySummaryButton({required this.markdown});

  final String markdown;

  @override
  State<_CopySummaryButton> createState() => _CopySummaryButtonState();
}

class _CopySummaryButtonState extends State<_CopySummaryButton> {
  bool _copied = false;
  Timer? _reset;

  static const _checkFor = Duration(milliseconds: 1500);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.markdown));
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(_checkFor, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return OutlinedButton(
      onPressed: () => unawaited(_copy()),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        side: BorderSide(color: ThreadTones.neutralEdge),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        minimumSize: Size.zero,
        tapTargetSize: .shrinkWrap,
        shape: AppRadius.control.smoothBorder(),
        textStyle: const TextStyle(fontFamily: AppFonts.mono, fontSize: 11.5),
      ),
      child: Text(
        _copied ? t.closingCopied : t.closingCopySummary,
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

/// Una sección: su título en mayúsculas y lo de adentro.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.hasLeftRule = false,
    this.hasBottomRule = true,
  });

  final String title;
  final Widget child;
  final bool hasLeftRule;
  final bool hasBottomRule;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    decoration: BoxDecoration(
      border: Border(
        left: hasLeftRule
            ? const BorderSide(color: AppColors.rule)
            : BorderSide.none,
        bottom: hasBottomRule
            ? const BorderSide(color: AppColors.rule)
            : BorderSide.none,
      ),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 8,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: .ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: .w600,
            color: AppColors.inkSoft,
          ),
        ),
        child,
      ],
    ),
  );
}

/// «Qué lo frenó»: cada bloqueo con dónde, por qué y qué hacer.
class _BlockersSection extends StatelessWidget {
  const _BlockersSection({required this.summary});

  final SessionClosingSummary summary;

  @override
  Widget build(BuildContext context) => _Section(
    title: AppLocalizations.of(context).closingBlockersTitle,
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 6,
      children: [
        ...summary.blockers.map((blocker) => _BlockerBox(blocker: blocker)),
      ],
    ),
  );
}

class _BlockerBox extends StatelessWidget {
  const _BlockerBox({required this.blocker});

  final ClosingBlocker blocker;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: ShapeDecoration(
        color: ClosingTones.blockWash,
        shape: AppRadius.control.smoothBorder(
          side: BorderSide(color: ClosingTones.blockedEdge),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 3,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: blocker.toTitle(t),
                  style: const TextStyle(fontWeight: .w600),
                ),
                if (blocker.where.isNotEmpty)
                  TextSpan(text: ' · ${blocker.where}'),
              ],
            ),
            style: const TextStyle(
              fontSize: 12,
              height: 1.55,
              color: AppColors.ink,
            ),
          ),
          if (blocker.why.isNotEmpty)
            Text(
              blocker.why,
              style: const TextStyle(
                fontSize: 12,
                height: 1.55,
                color: AppColors.inkSoft,
              ),
            ),
          if (blocker.todo.isNotEmpty)
            Text(
              t.closingTodo(blocker.todo),
              style: const TextStyle(fontSize: 11.5, color: AppColors.brass),
            ),
        ],
      ),
    );
  }
}

/// «Qué se hizo y por qué» y «Qué no y por qué», lado a lado.
class _DoneGrid extends StatelessWidget {
  const _DoneGrid({required this.summary});

  final SessionClosingSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Cada columna solo si tiene algo: sin «lo que no», lo hecho usa todo
    // el ancho.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: .stretch,
        children: [
          if (summary.done.isNotEmpty)
            Expanded(
              child: _Section(
                title: summary.toDoneTitle(t),
                child: _ItemList(items: summary.done, accent: summary.accent),
              ),
            ),
          if (summary.notDone.isNotEmpty)
            Expanded(
              child: _Section(
                title: summary.toNotDoneTitle(t),
                hasLeftRule: summary.done.isNotEmpty,
                child: _ItemList(
                  items: summary.notDone,
                  accent: summary.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemList extends StatelessWidget {
  const _ItemList({required this.items, required this.accent});

  final List<ClosingItem> items;
  final Color accent;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 10,
    children: [...items.map((item) => _ItemLine(item: item, accent: accent))],
  );
}

/// ✓ / ✗ / ○ / – y el qué; debajo, en tono suave, el por qué.
class _ItemLine extends StatelessWidget {
  const _ItemLine({required this.item, required this.accent});

  final ClosingItem item;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final why = item.toWhy(t);
    return Row(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        SizedBox(
          width: 16,
          child: Text(
            item.mark.symbol,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: item.mark.colorOn(accent),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                item.toText(t),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.ink,
                ),
              ),
              if (why.isNotEmpty)
                Text(
                  why,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: AppColors.inkSoft,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// «Tests»: hasta cuatro números y qué prueban.
class _TestsSection extends StatelessWidget {
  const _TestsSection({required this.summary});

  final SessionClosingSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _Section(
      title: t.closingTestsTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              spacing: 8,
              children: [
                ...summary.kpis.map(
                  (kpi) => Expanded(
                    child: _KpiTile(kpi: kpi, accent: summary.accent),
                  ),
                ),
                ...List.filled(
                  summary.kpiGaps,
                  const Expanded(child: SizedBox.shrink()),
                ),
              ],
            ),
          ),
          if (summary.testedBehaviours.isNotEmpty)
            Text(
              summary.toBehaviours(t),
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: AppColors.inkSoft,
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.kpi, required this.accent});

  final ClosingKpi kpi;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: ShapeDecoration(
      shape: AppRadius.control.smoothBorder(
        side: const BorderSide(color: AppColors.rule),
      ),
    ),
    child: Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          kpi.value,
          maxLines: 1,
          style: TextStyle(
            fontSize: 18,
            fontWeight: .w700,
            color: kpi.colorOn(accent),
          ),
        ),
        Text(
          kpi.toLabel(AppLocalizations.of(context)),
          maxLines: 2,
          overflow: .ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
        ),
      ],
    ),
  );
}

/// «Confianza · cómo se calcula»: una barra por factor y la nota de que
/// todos pesan lo mismo.
class _ConfidenceSection extends StatelessWidget {
  const _ConfidenceSection({required this.summary});

  final SessionClosingSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _Section(
      title: t.closingConfidenceTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 6,
        children: [
          ...summary.factors.map(
            (factor) => _FactorRow(factor: factor, accent: summary.accent),
          ),
          Text(
            t.closingConfidenceNote,
            style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}

class _FactorRow extends StatelessWidget {
  const _FactorRow({required this.factor, required this.accent});

  final ClosingFactor factor;
  final Color accent;

  static const _labelWidth = 150.0;
  static const _valueWidth = 44.0;
  static const _barHeight = 8.0;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      SizedBox(
        width: _labelWidth,
        child: Text(
          factor.kind.toLabel(AppLocalizations.of(context)),
          maxLines: 1,
          overflow: .ellipsis,
          style: const TextStyle(fontSize: 11.5, color: AppColors.ink),
        ),
      ),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            minHeight: _barHeight,
            value: factor.score,
            color: factor.colorOn(accent),
            backgroundColor: AppColors.raise,
          ),
        ),
      ),
      SizedBox(
        width: _valueWidth,
        child: Text(
          factor.toValueLabel(),
          maxLines: 1,
          style: TextStyle(fontSize: 11.5, color: factor.valueColorOn(accent)),
        ),
      ),
    ],
  );
}

/// «Dónde tocó»: el grafo de toda la sesión y cuánto tocó.
class _TouchedSection extends StatelessWidget {
  const _TouchedSection({required this.summary});

  final SessionClosingSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _Section(
      title: summary.toTouchedTitle(t),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          ImpactGraphCard(graph: summary.impact),
          Text(
            summary.touch.toCaption(t),
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// «Limpieza del worktree»: qué se eliminó, qué se actualizó y qué se omitió
/// (y por qué) cuando el PR se mergeó.
class _CleanupSection extends StatelessWidget {
  const _CleanupSection({required this.summary});

  final SessionClosingSummary summary;

  @override
  Widget build(BuildContext context) => _Section(
    title: AppLocalizations.of(context).closingCleanupTitle,
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 6,
      children: [
        ...summary.cleanup.map(
          (step) => _CleanupLine(step: step, accent: summary.accent),
        ),
      ],
    ),
  );
}

class _CleanupLine extends StatelessWidget {
  const _CleanupLine({required this.step, required this.accent});

  final MergedCleanupStep step;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final note = step.toNote(t);
    return Row(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        SizedBox(
          width: 16,
          child: Text(
            step.symbol,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: step.colorOn(accent),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                step.toLabel(t),
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.ink,
                ),
              ),
              if (note.isNotEmpty)
                Text(
                  note,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: AppColors.inkSoft,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// «Lo que se tuvo en cuenta»: agentes, skills, reglas, documentación y
/// herramientas, como fichas. Una fila sin nada no aparece.
class _ContextSection extends StatelessWidget {
  const _ContextSection({required this.summary});

  final SessionClosingSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _Section(
      title: t.closingContextTitle,
      hasBottomRule: false,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          if (summary.agents.isNotEmpty)
            _ContextRow(label: t.closingContextAgents, chips: summary.agents),
          if (summary.skills.isNotEmpty)
            _ContextRow(label: t.closingContextSkills, chips: summary.skills),
          if (summary.rules.isNotEmpty)
            _ContextRow(label: t.closingContextRules, chips: summary.rules),
          if (summary.documents.isNotEmpty)
            _ContextRow(
              label: t.closingContextDocuments,
              chips: summary.documents,
            ),
          if (summary.tools.isNotEmpty)
            _ContextRow(label: t.closingContextTools, chips: summary.tools),
        ],
      ),
    );
  }
}

class _ContextRow extends StatelessWidget {
  const _ContextRow({required this.label, required this.chips});

  final String label;
  final List<ClosingChip> chips;

  static const _labelWidth = 110.0;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: 10,
    children: [
      SizedBox(
        width: _labelWidth,
        child: Text(
          label,
          maxLines: 1,
          overflow: .ellipsis,
          style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
        ),
      ),
      Expanded(
        child: Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [...chips.map((chip) => _ContextChip(chip: chip))],
        ),
      ),
    ],
  );
}

/// Una ficha: el nombre y, apagado al lado, su detalle.
class _ContextChip extends StatelessWidget {
  const _ContextChip({required this.chip});

  final ClosingChip chip;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final detail = chip.toDetail(t);
    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.rule),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: chip.toLabel(t)),
            if (detail.isNotEmpty)
              TextSpan(
                text: '  $detail',
                style: const TextStyle(color: AppColors.inkFaint),
              ),
          ],
        ),
        maxLines: 1,
        overflow: .ellipsis,
        style: TextStyle(fontSize: 11, color: ClosingTones.chipText),
      ),
    );
  }
}
