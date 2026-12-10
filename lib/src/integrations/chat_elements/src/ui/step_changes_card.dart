import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/file_diff.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/diff_minimap_painter.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/file_change_actions.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/file_change_view.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/file_edit_panel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// «✎ Cambios de este paso · 3 archivos +167 −1»: una fila por archivo con su
/// ruta, sus contadores y un minimapa de dónde cayó el cambio. Al abrir una
/// fila se ve el archivo completo ([FileChangeView]).
///
/// El primer archivo arranca abierto: lo que más importa de un paso que tocó
/// código es leer el cambio, no buscarlo. El diff de cada archivo se calcula
/// una vez al recibir los cambios, nunca al dibujar.
///
/// Con [actions], al pasar el mouse por una línea se puede preguntar sobre
/// ella, y por la fila de un archivo aparecen «Editar» (el editor en el
/// panel lateral) y «Abrir» (la ventana del editor).
class StepChangesCard extends StatefulWidget {
  const StepChangesCard({
    super.key,
    required this.changes,
    this.title = '',
    this.actions,
  });

  final List<ThreadFileChange> changes;

  /// El título del encabezado; vacío es «Cambios de este paso».
  final String title;

  /// Qué se puede hacer con un archivo. Null: la tarjeta solo se lee.
  final FileChangeActions? actions;

  @override
  State<StepChangesCard> createState() => _StepChangesCardState();
}

class _StepChangesCardState extends State<StepChangesCard> {
  List<FileDiff> _diffs = const [];
  final _openPaths = <String>{};

  @override
  void initState() {
    super.initState();
    _diffs = [for (final change in widget.changes) change.toFileDiff()];
    if (widget.changes.firstOrNull case final first?) {
      _openPaths.add(first.path);
    }
  }

  @override
  void didUpdateWidget(StepChangesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(oldWidget.changes, widget.changes)) return;
    _diffs = [for (final change in widget.changes) change.toFileDiff()];
    final paths = {for (final change in widget.changes) change.path};
    _openPaths.retainWhere(paths.contains);
  }

  void _toggle(String path) => setState(() {
    if (!_openPaths.remove(path)) _openPaths.add(path);
  });

  Future<void> _edit(ThreadFileChange change, FileChangeActions actions) =>
      showFormPanel<void>(
        context,
        width: 760,
        child: FileEditPanel(change: change, actions: actions),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final changes = widget.changes;
    return ThreadReportCard(
      icon: Icons.edit_outlined,
      title: widget.title.isEmpty ? t.threadChangesTitle : widget.title,
      details: [
        ReportHeaderText(t.threadChangesFileCount(changes.length)),
        _Count(text: changes.totalAdded.toAddedCount(), color: AppColors.added),
        _Count(
          text: changes.totalRemoved.toRemovedCount(),
          color: AppColors.errInk,
        ),
      ],
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          ...changes.indexed.map(
            (entry) => _FileEntry(
              change: entry.$2,
              diff: _diffs[entry.$1],
              isFirst: entry.$1 == 0,
              isOpen: _openPaths.contains(entry.$2.path),
              onToggle: () => _toggle(entry.$2.path),
              actions: widget.actions,
              onEdit: switch (widget.actions) {
                final FileChangeActions actions => () => _edit(
                  entry.$2,
                  actions,
                ),
                null => null,
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FileEntry extends StatelessWidget {
  const _FileEntry({
    required this.change,
    required this.diff,
    required this.isFirst,
    required this.isOpen,
    required this.onToggle,
    this.actions,
    this.onEdit,
  });

  final ThreadFileChange change;
  final FileDiff diff;
  final bool isFirst;
  final bool isOpen;
  final VoidCallback onToggle;
  final FileChangeActions? actions;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: isFirst
          ? null
          : const Border(top: BorderSide(color: AppColors.raise)),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _FileRow(
          change: change,
          diff: diff,
          isOpen: isOpen,
          onToggle: onToggle,
          onEdit: onEdit,
          onOpen: switch (actions) {
            final FileChangeActions actions when actions.canOpenInWindow =>
              () => actions.openInWindow(change),
            _ => null,
          },
        ),
        if (isOpen)
          FileChangeView(
            diff: diff,
            path: change.path,
            onAskAboutLine: switch (actions) {
              final FileChangeActions actions =>
                (line, question) => actions.askAboutLine(
                  change,
                  lineNumber: line.displayNumber,
                  lineContent: line.text,
                  question: question,
                ),
              null => null,
            },
          ),
      ],
    ),
  );
}

/// La fila de un archivo: flecha, carpeta y nombre, contadores y minimapa.
/// Bajo el mouse, al final, «Editar» y «Abrir»: la fila en reposo queda como
/// en el diseño.
class _FileRow extends StatefulWidget {
  const _FileRow({
    required this.change,
    required this.diff,
    required this.isOpen,
    required this.onToggle,
    this.onEdit,
    this.onOpen,
  });

  final ThreadFileChange change;
  final FileDiff diff;
  final bool isOpen;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onOpen;

  @override
  State<_FileRow> createState() => _FileRowState();
}

class _FileRowState extends State<_FileRow> {
  bool _hovering = false;

  bool get _hasActions => widget.onEdit != null || widget.onOpen != null;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: widget.isOpen ? AppColors.raise : Colors.transparent,
      child: InkWell(
        onTap: widget.onToggle,
        onHover: (hovering) => setState(() => _hovering = hovering),
        customBorder: AppRadius.control.smoothBorder(),
        hoverColor: AppColors.raise,
        child: _FileRowLine(
          change: widget.change,
          diff: widget.diff,
          isOpen: widget.isOpen,
          showsActions: _hasActions && _hovering,
          onEdit: widget.onEdit,
          onOpen: widget.onOpen,
        ),
      ),
    );
  }
}

/// El renglón de la fila: flecha, ruta, contadores, minimapa y, si las hay,
/// las acciones.
class _FileRowLine extends StatelessWidget {
  const _FileRowLine({
    required this.change,
    required this.diff,
    required this.isOpen,
    required this.showsActions,
    this.onEdit,
    this.onOpen,
  });

  final ThreadFileChange change;
  final FileDiff diff;
  final bool isOpen;
  final bool showsActions;
  final VoidCallback? onEdit;
  final VoidCallback? onOpen;

  static const _minimapSize = Size(90, 8);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: Row(
      spacing: 10,
      children: [
        Icon(
          isOpen ? Icons.arrow_drop_down : Icons.arrow_right,
          size: 16,
          color: AppColors.inkSoft,
        ),
        Expanded(child: _FilePath(change: change)),
        Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            _Count(text: change.added.toAddedCount(), color: AppColors.added),
            _Count(
              text: change.removed.toRemovedCount(),
              color: AppColors.errInk,
            ),
          ],
        ),
        SizedBox.fromSize(
          size: _minimapSize,
          child: CustomPaint(painter: DiffMinimapPainter(marks: diff.marks)),
        ),
        if (showsActions) _FileActions(onEdit: onEdit, onOpen: onOpen),
      ],
    ),
  );
}

/// «Editar» y «Abrir» de un archivo.
class _FileActions extends StatelessWidget {
  const _FileActions({this.onEdit, this.onOpen});

  final VoidCallback? onEdit;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      mainAxisSize: .min,
      spacing: 4,
      children: [
        if (onEdit case final edit?)
          _FileActionButton(
            icon: Icons.edit_outlined,
            label: t.buttonEdit,
            onPressed: edit,
          ),
        if (onOpen case final open?)
          _FileActionButton(
            icon: Icons.open_in_new,
            label: t.buttonOpen,
            onPressed: open,
          ),
      ],
    );
  }
}

class _FileActionButton extends StatelessWidget {
  const _FileActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 12),
    label: Text(label, maxLines: 1),
    style: OutlinedButton.styleFrom(
      visualDensity: .compact,
      minimumSize: const Size(0, 22),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      tapTargetSize: .shrinkWrap,
      foregroundColor: AppColors.ink,
      side: const BorderSide(color: AppColors.rule),
      textStyle: const TextStyle(fontFamily: AppFonts.mono, fontSize: 11),
    ),
  );
}

/// «src/order/form/» en tono suave y el nombre del archivo resaltado.
class _FilePath extends StatelessWidget {
  const _FilePath({required this.change});

  final ThreadFileChange change;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: change.directory),
        TextSpan(
          text: change.fileName,
          style: const TextStyle(color: AppColors.ink, fontWeight: .w500),
        ),
      ],
    ),
    maxLines: 1,
    overflow: .ellipsis,
    style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
  );
}

class _Count extends StatelessWidget {
  const _Count({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 12, color: color));
}
