import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/chat_elements_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Una llamada entera, desplegada debajo de su fila: sobre qué actuó
/// completo (el comando, la ruta, la búsqueda), cómo terminó con su resumen,
/// cuándo empezó y cuánto tardó. Se abre y se cierra con un clic en la fila,
/// sin panel lateral: lo que se lee queda junto a lo demás del hilo.
class ToolCallDetails extends StatelessWidget {
  const ToolCallDetails({super.key, required this.row});

  final ThreadToolRow row;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final call = row.call;
    return Container(
      margin: const EdgeInsets.fromLTRB(30, 2, 4, 8),
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
      decoration: ShapeDecoration(
        color: AppColors.panel,
        shape: AppRadius.control.smoothBorder(
          side: const BorderSide(color: AppColors.rule),
        ),
      ),
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (call.target.isNotEmpty)
              _PanelField(
                label: t.threadToolPanelTarget,
                value: call.target,
                isCode: true,
              ),
            _PanelField(
              label: t.threadToolPanelResult,
              value: call.resultSummary.isEmpty
                  ? t.threadToolPanelNoResult
                  : call.resultSummary,
              isCode: call.resultSummary.isNotEmpty,
              ink: call.resultSummary.isEmpty
                  ? AppColors.inkSoft
                  : AppColors.ink,
            ),
            _PanelField(
              label: t.threadToolPanelStatus,
              value: [
                row.toStatusLabel(t),
                row.toStartedLabel(t),
                if (call.durationMs case final durationMs?)
                  durationMs.toToolDuration(t),
              ].join(' · '),
              ink: row.outcomeInk,
            ),
          ],
        ),
      ),
    );
  }
}

/// Una etiqueta y su valor; el valor en monoespaciada si es lo que la
/// herramienta recibió o devolvió.
class _PanelField extends StatelessWidget {
  const _PanelField({
    required this.label,
    required this.value,
    this.isCode = false,
    this.ink = AppColors.ink,
  });

  final String label;
  final String value;
  final bool isCode;
  final Color ink;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Column(
      crossAxisAlignment: .start,
      spacing: 4,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: .w600,
            color: AppColors.inkSoft,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: ink,
            fontFamily: isCode ? AppFonts.mono : null,
          ),
        ),
      ],
    ),
  );
}
