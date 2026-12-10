import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_fold_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_run.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/test_run_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/tool_call_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/thread_fold_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Una tanda de llamadas seguidas: colgadas de una línea fina a la
/// izquierda, una fila por llamada. Plegada muestra solo las que importan y
/// una línea «+N herramientas más» que la abre; si nada se plegó, todas. Una
/// llamada que corrió tests nunca se pliega, y lleva su corrida debajo.
class ToolCallRun extends StatelessWidget {
  const ToolCallRun({super.key, required this.run});

  final ThreadToolRun run;

  @override
  Widget build(BuildContext context) {
    if (!run.isFoldable) return _RunFrame(rows: run.rows);
    return ReactiveViewModelBuilder<ThreadFoldViewModel, ThreadFoldState>(
      viewmodel: ThreadFoldService.instance.notifier,
      build: (folds, foldViewModel, keep) =>
          switch (folds.isOpen(run.foldKey)) {
            true => _RunFrame(rows: run.rows),
            false => _RunFrame(
              rows: run.foldedRows,
              hiddenCount: run.hiddenCount,
              onUnfold: () => foldViewModel.toggle(run.foldKey),
            ),
          },
    );
  }
}

class _RunFrame extends StatelessWidget {
  const _RunFrame({required this.rows, this.hiddenCount = 0, this.onUnfold});

  final List<ThreadToolRow> rows;
  final int hiddenCount;
  final VoidCallback? onUnfold;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(2, 2, 0, 8),
    padding: const EdgeInsets.only(left: 8),
    decoration: const BoxDecoration(
      border: Border(left: BorderSide(color: AppColors.rule)),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 1,
      children: [
        ...rows.map((row) => _ToolCallEntry(row: row)),
        if (onUnfold case final onUnfold? when hiddenCount > 0)
          _MoreLine(count: hiddenCount, onTap: onUnfold),
      ],
    ),
  );
}

/// Una llamada y, si corrió tests, su corrida colgada debajo: en vivo
/// mientras corre, con lo que falló a la vista al terminar.
class _ToolCallEntry extends StatelessWidget {
  const _ToolCallEntry({required this.row});

  final ThreadToolRow row;

  /// Lo que corre la corrida a la derecha: el ícono de la fila y su aire,
  /// para que quede alineada con el nombre del comando.
  static const _runIndent = 26.0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    children: [
      ToolCallRow(row: row),
      if (row.call.testRun case final run?)
        Padding(
          padding: const EdgeInsets.fromLTRB(_runIndent, 6, 0, 4),
          child: TestRunCard(key: ValueKey(run.id), run: run),
        ),
    ],
  );
}

/// «+14 herramientas más»: abre la tanda (y todas las del paso).
class _MoreLine extends StatelessWidget {
  const _MoreLine({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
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
            AppLocalizations.of(context).threadToolsMore(count),
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
          ),
        ),
      ),
    ),
  );
}
