import 'package:flutter/material.dart';

import 'package:keel_core/modules/agents/model/code_block_presentation.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence.dart';
import 'package:keel_ui/src/modules/agents/ui/report_fence_presentation.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/collapsible_code_block.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';

/// Un bloque de reporte o declaración de un mensaje (```agente, ```plan,
/// ```regla…) como tarjeta: su título, el nombre de lo que declara, y sus
/// campos en una grilla de etiqueta y valor. «Ver» abre el bloque entero en
/// el panel lateral, el mismo que usa un bloque de código.
///
/// Antes se dibujaba como un bloque de código cerrado —«Plan · 4 lines ·
/// View · Close»—, que escondía justo lo que el mensaje quería mostrar.
class ReportFenceCard extends StatelessWidget {
  const ReportFenceCard({super.key, required this.fence, required this.source});

  final ReportFence fence;

  /// El cuerpo crudo del bloque, para leerlo entero desde «Ver».
  final String source;

  Future<void> _openFull(BuildContext context) => showFormPanel<void>(
    context,
    width: 720,
    child: CodeBlockPanel(
      presentation: CodeBlockPresentation.from(
        fenceName: fence.kind.fence,
        source: source,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ThreadReportCard(
        icon: fence.kind.icon,
        title: fence.kind.toTitle(t),
        details: [
          if (fence.identity.isNotEmpty) ReportHeaderText(fence.identity),
        ],
        trailing: TextButton(
          onPressed: () => _openFull(context),
          style: TextButton.styleFrom(
            visualDensity: .compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: Size.zero,
            tapTargetSize: .shrinkWrap,
            textStyle: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 11.5,
            ),
          ),
          child: Text(t.buttonView),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            spacing: 6,
            children: [...fence.fields.map((field) => _FieldRow(field: field))],
          ),
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.field});

  final ReportFenceField field;

  static const _labelWidth = 150.0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lines = field.previewValueLines;
    return Row(
      crossAxisAlignment: .start,
      spacing: 10,
      children: [
        SizedBox(
          width: _labelWidth,
          child: Text(
            field.toLabel(t),
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.5,
              color: AppColors.inkFaint,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              if (lines.isEmpty)
                _FieldValue(
                  text: t.reportFieldEmpty,
                  color: AppColors.inkFaint,
                ),
              ...lines.map((line) => _FieldValue(text: line)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldValue extends StatelessWidget {
  const _FieldValue({required this.text, this.color = AppColors.ink});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 2,
    overflow: .ellipsis,
    style: TextStyle(fontSize: 12, height: 1.5, color: color),
  );
}
