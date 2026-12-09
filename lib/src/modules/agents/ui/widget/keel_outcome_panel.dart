import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:keel_core/modules/projects/model/turn_outcome_report.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/model/keel_outcome_summary.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/syntax_highlighted_code_view.dart';

/// El cierre de un paso abierto en el panel lateral: no como código, sino
/// como resultado. Veredicto y estado arriba, el resumen como texto con su
/// código en línea, y los archivos en lista. El bloque original se puede
/// copiar entero.
class KeelOutcomePanel extends StatelessWidget {
  const KeelOutcomePanel({super.key, required this.summary});

  final KeelOutcomeSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.panel,
      appBar: AppBar(
        backgroundColor: AppColors.panel,
        title: Text(t.outcomePanelTitle),
        actions: [_CopyBlockButton(raw: summary.raw)],
      ),
      body: switch (summary.report) {
        final TurnOutcomeReport report => _OutcomeBody(
          summary: summary,
          report: report,
        ),
        null => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: SyntaxHighlightedCodeView(
            language: 'yaml',
            source: summary.raw,
          ),
        ),
      },
    );
  }
}

class _OutcomeBody extends StatelessWidget {
  const _OutcomeBody({required this.summary, required this.report});

  final KeelOutcomeSummary summary;
  final TurnOutcomeReport report;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SelectionArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (report.verdict case final TurnVerdict verdict)
                _Tag(
                  label: verdict.toLabel(t),
                  tone: summary.tone,
                  filled: true,
                ),
              _Tag(label: report.status.toLabel(t), tone: summary.tone),
              if (report.next.trim().isNotEmpty)
                _Tag(
                  label: t.outcomeNext(report.next.trim()),
                  tone: KeelOutcomeTone.attention,
                ),
            ],
          ),
          if (report.summary.trim().isNotEmpty) ...[
            _SectionTitle(label: t.outcomeSummary),
            MarkdownText(
              report.summary.trim(),
              color: AppColors.ink,
              fontSize: 15,
            ),
          ],
          if (report.question.trim().isNotEmpty) ...[
            _SectionTitle(label: t.outcomeQuestion),
            _QuestionBox(text: report.question.trim()),
          ],
          if (summary.files.isNotEmpty) ...[
            _SectionTitle(label: t.outcomeFiles),
            ...summary.files.map((path) => _PathRow(path: path)),
          ],
          if (summary.artifacts.isNotEmpty) ...[
            _SectionTitle(label: t.outcomeArtifacts),
            ...summary.artifacts.map((path) => _PathRow(path: path)),
          ],
        ],
      ),
    );
  }
}

extension on TurnVerdict {
  String toLabel(AppLocalizations t) => switch (this) {
    TurnVerdict.go => t.chatOutcomeGo,
    TurnVerdict.noGo => t.chatOutcomeNoGo,
  };
}

extension on TurnOutcomeStatus {
  String toLabel(AppLocalizations t) => switch (this) {
    TurnOutcomeStatus.done => t.chatOutcomeDone,
    TurnOutcomeStatus.failed => t.chatOutcomeFailed,
    TurnOutcomeStatus.blocked => t.chatOutcomeBlocked,
    TurnOutcomeStatus.needsUser => t.chatOutcomeNeedsUser,
    TurnOutcomeStatus.needsPermission => t.chatOutcomeNeedsPermission,
    TurnOutcomeStatus.inProgress => t.chatOutcomeInProgress,
  };
}

extension on KeelOutcomeTone {
  Color get color => switch (this) {
    KeelOutcomeTone.positive => AppColors.added,
    KeelOutcomeTone.negative => AppColors.removed,
    KeelOutcomeTone.attention => AppColors.brass,
    KeelOutcomeTone.neutral => AppColors.inkSoft,
  };
}

/// Una etiqueta del encabezado: el veredicto lleno, lo demás con borde.
class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.tone, this.filled = false});

  final String label;
  final KeelOutcomeTone tone;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: filled
            ? Color.alphaBlend(color.withValues(alpha: 0.18), AppColors.panel)
            : null,
        border: Border.all(color: filled ? color : AppColors.rule),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: filled ? .w700 : .w500,
          color: filled ? color : AppColors.inkSoft,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: .w600,
        color: AppColors.inkSoft,
      ),
    ),
  );
}

class _QuestionBox extends StatelessWidget {
  const _QuestionBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Color.alphaBlend(
        AppColors.brass.withValues(alpha: 0.10),
        AppColors.panel,
      ),
      border: Border.all(color: AppColors.brass),
      borderRadius: BorderRadius.circular(10),
    ),
    child: MarkdownText(text, color: AppColors.ink),
  );
}

/// Una ruta de archivo: ícono y el camino en monoespaciada.
class _PathRow extends StatelessWidget {
  const _PathRow({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        const Icon(
          Icons.description_outlined,
          size: 15,
          color: AppColors.inkSoft,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            path,
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 13,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class _CopyBlockButton extends StatelessWidget {
  const _CopyBlockButton({required this.raw});

  final String raw;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return TextButton.icon(
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: raw));
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.outcomeCopied)));
      },
      icon: const Icon(Icons.copy_outlined, size: 16),
      label: Text(t.outcomeCopyBlock),
      style: TextButton.styleFrom(foregroundColor: AppColors.brass),
    );
  }
}
