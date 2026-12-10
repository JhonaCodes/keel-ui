import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/chat_elements_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/test_run_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/tool_call_details.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/thread_fold_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_fold_state.dart';
import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/tool_icon.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Una llamada a herramienta en el hilo: el ícono de su familia, el nombre
/// en negrita («Bash», «linear · get_issue»), sobre qué actuó en tono suave,
/// la etiqueta MCP o skill y, a la derecha, cómo terminó. Un clic despliega
/// la llamada completa debajo de la fila; otro la pliega.
///
/// Si corrió tests, a la derecha va su reloj: «● corriendo · 0:42» en vivo,
/// «✗ 2 fallan · 1:58» o «✓ 1627 pasan · 1:58» al terminar.
///
/// La misma fila en el hilo de una sesión, en el chat 1:1 y en Keel AI.
class ToolCallRow extends StatelessWidget {
  const ToolCallRow({super.key, required this.row});

  final ThreadToolRow row;

  /// Lo más que se lleva cada lado de la fila, para que en la columna
  /// angosta de Keel AI el nombre y el resultado no empujen a los argumentos
  /// fuera de la fila.
  static const _titleShare = 0.4;
  static const _outcomeShare = 0.32;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<ThreadFoldViewModel, ThreadFoldState>(
        viewmodel: ThreadFoldService.instance.notifier,
        build: (folds, viewmodel, keep) => Column(
          crossAxisAlignment: .stretch,
          children: [
            _ToolCallLine(
              row: row,
              isOpen: folds.isOpen(row.detailKey),
              onTap: () => viewmodel.toggle(row.detailKey),
            ),
            if (folds.isOpen(row.detailKey)) ToolCallDetails(row: row),
          ],
        ),
      );
}

/// La línea de la llamada; su flecha gira cuando está desplegada.
class _ToolCallLine extends StatelessWidget {
  const _ToolCallLine({
    required this.row,
    required this.isOpen,
    required this.onTap,
  });

  final ThreadToolRow row;
  final bool isOpen;
  final VoidCallback onTap;

  static const _titleShare = ToolCallRow._titleShare;
  static const _outcomeShare = ToolCallRow._outcomeShare;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final outcome = row.toOutcomeLabel(t);
    return Material(
      type: .transparency,
      color: isOpen ? AppColors.raise : null,
      child: InkWell(
        onTap: onTap,
        customBorder: AppRadius.control.smoothBorder(),
        hoverColor: AppColors.raise,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              spacing: 8,
              children: [
                ToolIcon(name: row.call.name, server: row.call.server),
                // El nombre, los argumentos y la etiqueta van juntos; el
                // resultado queda contra el borde derecho.
                Expanded(
                  child: Row(
                    spacing: 8,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * _titleShare,
                        ),
                        child: Text(
                          row.title,
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: .w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          row.argsLine,
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.inkSoft,
                            fontWeight: AppWeights.secondary,
                          ),
                        ),
                      ),
                      if (row.tag case final tag?) ToolTagPill(tag: tag),
                    ],
                  ),
                ),
                if (row.call.testRun case final run?)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * _outcomeShare,
                    ),
                    child: TestRunClock(run: run, face: .toolRow),
                  )
                else if (outcome.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * _outcomeShare,
                    ),
                    child: Text(
                      outcome,
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: TextStyle(fontSize: 11, color: row.outcomeInk),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «MCP» o «skill», como pastilla: informa de dónde viene, no se pulsa.
class ToolTagPill extends StatelessWidget {
  const ToolTagPill({super.key, required this.tag});

  final ToolRowTag tag;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: ShapeDecoration(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: tag.border),
      ),
    ),
    child: Text(
      tag.toLabel(AppLocalizations.of(context)),
      style: TextStyle(fontSize: 10, color: tag.ink),
    ),
  );
}
