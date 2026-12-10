import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_fold_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_subagent_view.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_subagent_activity.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/chat_elements_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/tool_call_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/thread_fold_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Un subagente como rama del paso: borde izquierdo en el color (aclarado)
/// de quien lo abrió, «Subagente Explore», si corrió en paralelo, cuánto
/// tardó y cuántas herramientas usó, qué se le preguntó y qué devolvió. Sus
/// herramientas y el resto de la respuesta se abren con su línea.
class SubagentBranchCard extends StatelessWidget {
  const SubagentBranchCard({super.key, required this.view});

  final ThreadSubagentView view;

  static const _foldedResultLines = 4;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<ThreadFoldViewModel, ThreadFoldState>(
        viewmodel: ThreadFoldService.instance.notifier,
        build: (folds, foldViewModel, keep) => _BranchBody(
          view: view,
          isOpen: folds.isOpen(view.tools.foldKey),
          onToggle: () => foldViewModel.toggle(view.tools.foldKey),
        ),
      );
}

class _BranchBody extends StatelessWidget {
  const _BranchBody({
    required this.view,
    required this.isOpen,
    required this.onToggle,
  });

  final ThreadSubagentView view;
  final bool isOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final subagent = view.subagent;
    final result = subagent.result.trim();
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      clipBehavior: .antiAlias,
      decoration: ShapeDecoration(
        color: AppColors.panel,
        shape: AppRadius.control.smoothBorder(
          side: const BorderSide(color: AppColors.rule),
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: view.color, width: 2)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            spacing: 6,
            children: [
              _BranchHeader(view: view),
              if (subagent.ask.trim().isNotEmpty)
                Text(
                  AppLocalizations.of(
                    context,
                  ).threadSubagentAsk(subagent.ask.trim()),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              if (result.isNotEmpty)
                _BranchResult(text: result, isOpen: isOpen),
              if (isOpen && view.tools.rows.isNotEmpty)
                Column(
                  crossAxisAlignment: .stretch,
                  mainAxisSize: .min,
                  children: [
                    ...view.tools.rows.map((row) => ToolCallRow(row: row)),
                  ],
                ),
              if (view.canUnfold)
                _BranchToggle(view: view, isOpen: isOpen, onTap: onToggle),
            ],
          ),
        ),
      ),
    );
  }
}

class _BranchHeader extends StatelessWidget {
  const _BranchHeader({required this.view});

  final ThreadSubagentView view;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final subagent = view.subagent;
    return Row(
      spacing: 8,
      children: [
        Container(
          width: 18,
          height: 18,
          alignment: .center,
          decoration: ShapeDecoration(
            color: view.wash,
            shape: 4.smoothBorder(),
          ),
          child: Icon(
            Icons.subdirectory_arrow_right,
            size: 12,
            color: view.color,
          ),
        ),
        Expanded(
          child: Row(
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  t.threadSubagentTitle(subagent.agentType),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: .w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (view.isParallel) const _ParallelTag(),
            ],
          ),
        ),
        if (subagent.isRunning)
          Flexible(child: SessionSubagentActivity(subagent: subagent))
        else
          Text(
            view.toMeta(t),
            style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
          ),
      ],
    );
  }
}

class _ParallelTag extends StatelessWidget {
  const _ParallelTag();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: ShapeDecoration(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: const BorderSide(color: AppColors.rule),
      ),
    ),
    child: Text(
      AppLocalizations.of(context).threadSubagentParallel,
      style: const TextStyle(fontSize: 10, color: AppColors.inkFaint),
    ),
  );
}

/// Lo que devolvió, bajo una línea: plegado a unas pocas líneas.
class _BranchResult extends StatelessWidget {
  const _BranchResult({required this.text, required this.isOpen});

  final String text;
  final bool isOpen;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: 6),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.rule)),
    ),
    child: Text(
      text,
      maxLines: isOpen ? null : SubagentBranchCard._foldedResultLines,
      overflow: isOpen ? null : .ellipsis,
      style: const TextStyle(fontSize: 12, height: 1.55, color: AppColors.ink),
    ),
  );
}

/// «▸ ver sus 18 herramientas» / «▾ plegar».
class _BranchToggle extends StatelessWidget {
  const _BranchToggle({
    required this.view,
    required this.isOpen,
    required this.onTap,
  });

  final ThreadSubagentView view;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Align(
      alignment: .centerLeft,
      child: Material(
        type: .transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: AppRadius.control.smoothBorder(),
          hoverColor: AppColors.raise,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              isOpen ? t.threadSubagentFold : view.toUnfoldLabel(t),
              style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
            ),
          ),
        ),
      ),
    );
  }
}
