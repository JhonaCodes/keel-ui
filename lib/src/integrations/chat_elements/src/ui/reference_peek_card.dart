import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:keel_core/modules/agents/model/code_language.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_folder_entry.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_peek_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/reference_target.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/reference_peek_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/reference_presentation.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';
import 'package:keel_ui/src/modules/agents/model/highlighted_line.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Una referencia abierta ahí mismo, debajo del párrafo que la nombra: la
/// zona del archivo con la línea resaltada y lo demás plegado («162 líneas
/// antes · mostrar»), copiar, «todo el archivo» y cerrar; y al pie, de qué
/// repo es, que es el archivo como está ahora y qué le hizo la sesión a esa
/// línea. Una carpeta muestra un nivel de su árbol; varias coincidencias,
/// primero la lista para elegir.
class ReferencePeekCard extends StatelessWidget {
  const ReferencePeekCard({super.key, required this.peek});

  final ReferencePeek peek;

  static const radius = 10.0;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 4, bottom: 2),
    clipBehavior: .antiAlias,
    decoration: ShapeDecoration(
      color: AppColors.panel,
      shape: radius.smoothBorder(
        side: BorderSide(color: ThreadTones.brassEdge),
      ),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        _PeekHeader(peek: peek),
        switch (peek) {
          ReferencePeek(isPicking: true) => _PickList(peek: peek),
          ReferencePeek(resolution: final folder) when folder.isFolder =>
            _FolderTree(entries: folder.entries),
          ReferencePeek(isLoading: true) => const LinearProgressIndicator(
            minHeight: 2,
            color: AppColors.brass,
            backgroundColor: AppColors.raise,
          ),
          _ => _PeekBody(peek: peek),
        },
        _PeekFooter(text: peek.toFooter(AppLocalizations.of(context))),
      ],
    ),
  );
}

/// «≡ lib/src/…/form_context.dart · línea 170» y las acciones.
class _PeekHeader extends StatelessWidget {
  const _PeekHeader({required this.peek});

  final ReferencePeek peek;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = ReferencePeekService.instance.notifier;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 6, 5),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(
            peek.resolution.isFolder
                ? Icons.folder_outlined
                : Icons.subject_rounded,
            size: 13,
            color: AppColors.inkSoft,
          ),
          Expanded(
            child: switch (peek) {
              ReferencePeek(target: final target?) => _TargetLabel(
                target: target,
              ),
              ReferencePeek(resolution: final folder) when folder.isFolder =>
                _PlainHeader(
                  title: folder.folderPath,
                  detail: t.referencePeekEntries(folder.entries.length),
                ),
              _ => _PlainHeader(
                title: peek.reference.raw,
                detail: t.referencePeekMatches(peek.resolution.targets.length),
              ),
            },
          ),
          if (!peek.isPicking && !peek.isLoading)
            _CopyAction(text: peek.copyText),
          if (peek.hasFolds)
            _PeekAction(
              label: t.referencePeekWholeFile,
              onTap: () => viewmodel.showWholeFile(peek.key),
            ),
          _PeekAction(
            label: '×',
            tooltip: t.referencePeekClose,
            onTap: () => viewmodel.close(peek.key),
          ),
        ],
      ),
    );
  }
}

/// La carpeta en tono suave, el archivo en negrita y la línea. Si no
/// entra, se corta primero la carpeta: el archivo es lo que se busca.
class _TargetLabel extends StatelessWidget {
  const _TargetLabel({required this.target});

  final ReferenceTarget target;

  static const _style = TextStyle(fontSize: 11.5, color: AppColors.inkSoft);

  @override
  Widget build(BuildContext context) {
    final parts = target.pathParts;
    final line = target.toLineLabel(AppLocalizations.of(context));
    return Row(
      children: [
        Flexible(
          child: Text(
            parts.folder,
            maxLines: 1,
            overflow: .ellipsis,
            style: _style,
          ),
        ),
        Flexible(
          flex: 4,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: parts.file,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: .w500,
                  ),
                ),
                if (line.isNotEmpty) TextSpan(text: ' · $line'),
              ],
            ),
            maxLines: 1,
            overflow: .ellipsis,
            style: _style,
          ),
        ),
      ],
    );
  }
}

class _PlainHeader extends StatelessWidget {
  const _PlainHeader({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: title,
          style: const TextStyle(color: AppColors.ink, fontWeight: .w500),
        ),
        TextSpan(text: ' · $detail'),
      ],
    ),
    maxLines: 1,
    overflow: .ellipsis,
    style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
  );
}

/// Una acción del encabezado: chica, con borde, en una línea.
class _PeekAction extends StatelessWidget {
  const _PeekAction({required this.label, required this.onTap, this.tooltip});

  final String label;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip ?? '',
    child: Material(
      type: .transparency,
      shape: AppRadius.control.smoothBorder(
        side: BorderSide(color: ReferenceTones.actionEdge),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: AppRadius.control.smoothBorder(),
        hoverColor: AppColors.raise,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
          ),
        ),
      ),
    ),
  );
}

/// «⧉ copiar», que pasa a «✓ copiado» un momento.
class _CopyAction extends StatefulWidget {
  const _CopyAction({required this.text});

  final String text;

  @override
  State<_CopyAction> createState() => _CopyActionState();
}

class _CopyActionState extends State<_CopyAction> {
  bool _copied = false;
  Timer? _reset;

  static const _checkFor = Duration(milliseconds: 1500);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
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
    return _PeekAction(
      label: _copied ? t.referencePeekCopied : t.referencePeekCopy,
      onTap: () => unawaited(_copy()),
    );
  }
}

/// La zona del archivo: hasta 220 de alto con desplazamiento, y de costado
/// si una línea no entra.
class _PeekBody extends StatefulWidget {
  const _PeekBody({required this.peek});

  final ReferencePeek peek;

  @override
  State<_PeekBody> createState() => _PeekBodyState();
}

class _PeekBodyState extends State<_PeekBody> {
  late CodeLineHighlighter _highlighter;

  String get _path => widget.peek.target?.path ?? '';

  @override
  void initState() {
    super.initState();
    _highlighter = CodeLineHighlighter(codeLanguageForPath(_path));
  }

  @override
  void didUpdateWidget(_PeekBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.peek.target?.path != _path) {
      _highlighter = CodeLineHighlighter(codeLanguageForPath(_path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final peek = widget.peek;
    final rows = peek.rows;
    return SizedBox(
      height: peek.bodyHeight(rows.length),
      child: LayoutBuilder(
        builder: (context, constraints) => Scrollbar(
          child: SingleChildScrollView(
            scrollDirection: .horizontal,
            child: SizedBox(
              width: peek.contentWidth(constraints.maxWidth),
              child: ListView.builder(
                primary: false,
                itemExtent: ReferencePeekMetrics.rowHeight,
                itemCount: rows.length,
                itemBuilder: (context, index) => switch (rows[index]) {
                  final ReferencePeekLine line => _PeekLineRow(
                    line: line,
                    spans: _highlighter.spansOf(line.text),
                    gutterWidth: peek.gutterWidth,
                  ),
                  final ReferencePeekFold fold => _PeekFoldRow(
                    fold: fold,
                    gutterWidth: peek.gutterWidth,
                    peekKey: peek.key,
                  ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PeekLineRow extends StatelessWidget {
  const _PeekLineRow({
    required this.line,
    required this.spans,
    required this.gutterWidth,
  });

  final ReferencePeekLine line;

  /// The line's tokens, already colored by language.
  final List<HlSpan> spans;
  final double gutterWidth;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: line.isHit ? ReferenceTones.hitWash : Colors.transparent,
    child: Row(
      children: [
        _Gutter(
          width: gutterWidth,
          text: '${line.number}',
          color: line.isHit ? AppColors.brass : AppColors.inkFaint,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text.rich(
              TextSpan(
                children: renderHighlightedLine(spans, darculaCodeTheme),
              ),
              maxLines: 1,
              softWrap: false,
              overflow: .clip,
              style: const TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: ReferencePeekMetrics.fontSize,
                height: 1.6,
                color: AppColors.codePlain,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// «162 líneas antes · mostrar»: un clic lo despliega.
class _PeekFoldRow extends StatelessWidget {
  const _PeekFoldRow({
    required this.fold,
    required this.gutterWidth,
    required this.peekKey,
  });

  final ReferencePeekFold fold;
  final double gutterWidth;
  final String peekKey;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = ReferencePeekService.instance.notifier;
    return Material(
      color: ReferenceTones.foldWash,
      child: InkWell(
        onTap: fold.isBefore
            ? () => viewmodel.showBefore(peekKey)
            : () => viewmodel.showAfter(peekKey),
        hoverColor: AppColors.raise,
        child: Row(
          children: [
            _Gutter(width: gutterWidth, text: '…', color: AppColors.inkFaint),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  fold.isBefore
                      ? t.referencePeekLinesBefore(fold.count)
                      : t.referencePeekLinesAfter(fold.count),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(
                    fontSize: ReferencePeekMetrics.fontSize,
                    fontStyle: .italic,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El número de línea, contra la derecha, con su raya.
class _Gutter extends StatelessWidget {
  const _Gutter({required this.width, required this.text, required this.color});

  final double width;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    alignment: .centerRight,
    padding: const EdgeInsets.only(right: 10),
    decoration: const BoxDecoration(
      border: Border(right: BorderSide(color: AppColors.rule)),
    ),
    child: Text(
      text,
      maxLines: 1,
      style: TextStyle(
        fontFamily: AppFonts.mono,
        fontSize: ReferencePeekMetrics.fontSize,
        color: color,
      ),
    ),
  );
}

/// Varias coincidencias: cuál abrir.
class _PickList extends StatelessWidget {
  const _PickList({required this.peek});

  final ReferencePeek peek;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    children: [
      ...peek.resolution.targets.map(
        (target) => InkWell(
          onTap: () =>
              ReferencePeekService.instance.notifier.choose(peek.key, target),
          hoverColor: AppColors.raise,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            child: Row(
              spacing: 8,
              children: [
                const Icon(
                  Icons.subject_rounded,
                  size: 13,
                  color: AppColors.inkFaint,
                ),
                Expanded(child: _TargetLabel(target: target)),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

/// Un nivel de la carpeta: primero las carpetas.
class _FolderTree extends StatelessWidget {
  const _FolderTree({required this.entries});

  final List<ReferenceFolderEntry> entries;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      maxHeight: ReferencePeekMetrics.maxHeight,
    ),
    child: ListView.builder(
      shrinkWrap: true,
      primary: false,
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemExtent: ReferencePeekMetrics.rowHeight,
      itemCount: entries.length,
      itemBuilder: (context, index) => _FolderEntryRow(entry: entries[index]),
    ),
  );
}

class _FolderEntryRow extends StatelessWidget {
  const _FolderEntryRow({required this.entry});

  final ReferenceFolderEntry entry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      spacing: 8,
      children: [
        Icon(
          entry.isDirectory
              ? Icons.folder_outlined
              : Icons.insert_drive_file_outlined,
          size: 13,
          color: entry.isDirectory ? AppColors.brass : AppColors.inkFaint,
        ),
        Expanded(
          child: Text(
            entry.displayName,
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: ReferencePeekMetrics.fontSize,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PeekFooter extends StatelessWidget {
  const _PeekFooter({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.rule)),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: .ellipsis,
      style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
    ),
  );
}
