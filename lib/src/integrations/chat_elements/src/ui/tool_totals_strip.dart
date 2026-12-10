import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_fold_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_total.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/chat_elements_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/thread_fold_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// «Bash 7 · Edit 3 · Read 9 · rea 2 MCP»: cuántas llamadas hubo de cada
/// cosa, en pastillas. Con [foldKey], la última pastilla abre o pliega las
/// tandas del paso (o del mensaje).
class ToolTotalsStrip extends StatelessWidget {
  const ToolTotalsStrip({
    super.key,
    required this.totals,
    required this.count,
    this.foldKey = '',
  });

  final List<ThreadToolTotal> totals;

  /// Todas las llamadas, para «ver las 41».
  final int count;
  final String foldKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2, bottom: 8),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: .center,
      children: [
        ...totals.map((total) => _TotalPill(total: total)),
        if (foldKey.isNotEmpty) _FoldToggle(foldKey: foldKey, count: count),
      ],
    ),
  );
}

class _TotalPill extends StatelessWidget {
  const _TotalPill({required this.total});

  final ThreadToolTotal total;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: ShapeDecoration(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          side: const BorderSide(color: AppColors.rule),
        ),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: total.key,
              style: const TextStyle(fontWeight: .w600, color: AppColors.ink),
            ),
            TextSpan(text: ' ${total.count}'),
            if (total.isMcp)
              TextSpan(
                text: ' ${t.threadToolTagMcp}',
                style: const TextStyle(fontSize: 9.5),
              ),
          ],
        ),
        style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
      ),
    );
  }
}

/// «ver las 41» / «plegar».
class _FoldToggle extends StatelessWidget {
  const _FoldToggle({required this.foldKey, required this.count});

  final String foldKey;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<ThreadFoldViewModel, ThreadFoldState>(
      viewmodel: ThreadFoldService.instance.notifier,
      build: (folds, foldViewModel, keep) => Material(
        type: .transparency,
        child: InkWell(
          onTap: () => foldViewModel.toggle(foldKey),
          customBorder: AppRadius.control.smoothBorder(),
          hoverColor: AppColors.raise,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            child: Text(
              folds.isOpen(foldKey)
                  ? t.threadToolsFold
                  : t.threadToolsShowAll(count),
              style: const TextStyle(fontSize: 11, color: AppColors.brass),
            ),
          ),
        ),
      ),
    );
  }
}
