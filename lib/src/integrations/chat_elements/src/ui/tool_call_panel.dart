import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/chat_elements_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/tool_icon.dart';

/// Una llamada entera, en el panel lateral: el nombre crudo, sobre qué
/// actuó completo (el comando, la ruta, la búsqueda), cómo terminó con su
/// resumen, cuándo empezó y cuánto tardó.
class ToolCallPanel extends StatelessWidget {
  const ToolCallPanel({super.key, required this.row});

  final ThreadToolRow row;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final call = row.call;
    return Scaffold(
      backgroundColor: AppColors.panel,
      appBar: AppBar(
        backgroundColor: AppColors.panel,
        titleSpacing: 0,
        title: Row(
          spacing: 10,
          children: [
            ToolIcon(name: call.name, server: call.server, size: 20),
            Flexible(child: Text(row.title, maxLines: 1, overflow: .ellipsis)),
          ],
        ),
      ),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          children: [
            _PanelField(label: t.threadToolPanelName, value: call.name),
            if (call.target.isNotEmpty)
              _PanelField(
                label: t.threadToolPanelTarget,
                value: call.target,
                isCode: true,
              ),
            _PanelField(
              label: t.threadToolPanelStatus,
              value: row.toStatusLabel(t),
              ink: row.outcomeInk,
            ),
            _PanelField(
              label: t.threadToolPanelResult,
              value: call.resultSummary.isEmpty
                  ? t.threadToolPanelNoResult
                  : call.resultSummary,
              isCode: call.resultSummary.isNotEmpty,
            ),
            _PanelField(
              label: t.threadToolPanelStarted,
              value: row.toStartedLabel(t),
            ),
            if (call.durationMs case final durationMs?)
              _PanelField(
                label: t.threadToolPanelDuration,
                value: durationMs.toToolDuration(t),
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
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: .start,
      spacing: 6,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: .w600,
            color: AppColors.inkSoft,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: ink,
            fontFamily: isCode ? AppFonts.mono : null,
          ),
        ),
      ],
    ),
  );
}
