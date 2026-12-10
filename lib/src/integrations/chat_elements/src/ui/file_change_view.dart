import 'package:flutter/material.dart';
import 'package:keel_core/modules/agents/model/code_language.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/diff_line.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/diff_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/file_diff.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';
import 'package:keel_ui/src/modules/agents/model/highlighted_line.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El archivo completo de un cambio: lo sumado con fondo verde, lo quitado
/// en rojo y tachado, el número de línea en el canal, y las corridas largas
/// sin cambios plegadas en «… N líneas sin cambios · mostrar», que se abren
/// con un clic.
///
/// Tiene su propio scroll con techo de [FileDiffMetrics.maxHeight]: un
/// archivo de miles de líneas no estira el hilo. Las filas tienen alto fijo y
/// se construyen a demanda, así que abrir un pliegue de mil líneas no arma
/// mil widgets de golpe.
///
/// Con [onAskAboutLine], al pasar el mouse por una línea aparece al final
/// de su texto «preguntar»: abre debajo del archivo el campo para escribir
/// la pregunta sobre esa línea.
class FileChangeView extends StatefulWidget {
  const FileChangeView({
    super.key,
    required this.diff,
    required this.path,
    this.onAskAboutLine,
  });

  /// El diff ya calculado ([ThreadFileChangePath.toFileDiff]): la vista no
  /// lo recalcula.
  final FileDiff diff;

  /// The file's path: its extension picks the colors of the code.
  final String path;

  /// Manda la pregunta sobre una línea. Null: la superficie no pregunta.
  final Future<void> Function(DiffLine line, String question)? onAskAboutLine;

  @override
  State<FileChangeView> createState() => _FileChangeViewState();
}

class _FileChangeViewState extends State<FileChangeView> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();
  final _question = TextEditingController();
  final _unfolded = <int>{};
  List<DiffRow> _rows = const [];
  late CodeLineHighlighter _highlighter;

  /// La línea sobre la que se está escribiendo una pregunta.
  DiffLine? _askedLine;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _rows = widget.diff.rows(_unfolded);
    _highlighter = CodeLineHighlighter(codeLanguageForPath(widget.path));
  }

  @override
  void didUpdateWidget(FileChangeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _highlighter = CodeLineHighlighter(codeLanguageForPath(widget.path));
    }
    if (oldWidget.diff == widget.diff) return;
    _unfolded.clear();
    _rows = widget.diff.rows(_unfolded);
    _askedLine = null;
  }

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    _question.dispose();
    super.dispose();
  }

  void _unfold(int start) => setState(() {
    _unfolded.add(start);
    _rows = widget.diff.rows(_unfolded);
  });

  void _startAsking(DiffLine line) => setState(() => _askedLine = line);

  void _stopAsking() => setState(() {
    _askedLine = null;
    _question.clear();
  });

  Future<void> _send() async {
    final line = _askedLine;
    final ask = widget.onAskAboutLine;
    final question = _question.text.trim();
    if (line == null || ask == null || question.isEmpty || _sending) return;
    setState(() => _sending = true);
    await ask(line, question);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _askedLine = null;
      _question.clear();
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    children: [
      _CodeViewport(
        diff: widget.diff,
        rows: _rows,
        highlighter: _highlighter,
        vertical: _vertical,
        horizontal: _horizontal,
        askedLine: _askedLine,
        onUnfold: _unfold,
        onAsk: widget.onAskAboutLine == null ? null : _startAsking,
      ),
      if (_askedLine case final line?)
        _LineQuestionBar(
          line: line,
          controller: _question,
          isSending: _sending,
          onSend: _send,
          onCancel: _stopAsking,
        ),
    ],
  );
}

/// El código con su scroll propio, en las dos direcciones.
class _CodeViewport extends StatelessWidget {
  const _CodeViewport({
    required this.diff,
    required this.rows,
    required this.highlighter,
    required this.vertical,
    required this.horizontal,
    required this.onUnfold,
    this.askedLine,
    this.onAsk,
  });

  final FileDiff diff;
  final List<DiffRow> rows;
  final CodeLineHighlighter highlighter;
  final ScrollController vertical;
  final ScrollController horizontal;
  final ValueChanged<int> onUnfold;
  final DiffLine? askedLine;
  final ValueChanged<DiffLine>? onAsk;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: diff.viewHeight(rows.length),
      child: LayoutBuilder(
        builder: (context, constraints) => Scrollbar(
          controller: horizontal,
          child: SingleChildScrollView(
            controller: horizontal,
            scrollDirection: .horizontal,
            child: SizedBox(
              width: diff.contentWidth(constraints.maxWidth),
              child: ListView.builder(
                controller: vertical,
                itemExtent: FileDiffMetrics.rowHeight,
                itemCount: rows.length,
                itemBuilder: (context, index) => switch (rows[index]) {
                  DiffLineRow(:final line) => _CodeLine(
                    line: line,
                    spans: highlighter.spansOf(line.displayText),
                    gutterWidth: diff.gutterWidth,
                    askOffset: diff.lineEndOf(line),
                    isAsked: line == askedLine,
                    onAsk: onAsk,
                  ),
                  final DiffFoldRow fold => _FoldLine(
                    fold: fold,
                    gutterWidth: diff.gutterWidth,
                    onUnfold: () => onUnfold(fold.start),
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

/// Una línea del archivo: el canal con su número y el código. Bajo el mouse,
/// y si la superficie pregunta, «preguntar» al final del texto.
class _CodeLine extends StatefulWidget {
  const _CodeLine({
    required this.line,
    required this.spans,
    required this.gutterWidth,
    required this.askOffset,
    required this.isAsked,
    this.onAsk,
  });

  final DiffLine line;

  /// The line's tokens, already colored by language.
  final List<HlSpan> spans;
  final double gutterWidth;

  /// Dónde termina el texto: ahí va «preguntar».
  final double askOffset;

  /// Es la línea sobre la que se está escribiendo la pregunta.
  final bool isAsked;
  final ValueChanged<DiffLine>? onAsk;

  @override
  State<_CodeLine> createState() => _CodeLineState();
}

class _CodeLineState extends State<_CodeLine> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovering = true),
    onExit: (_) => setState(() => _hovering = false),
    child: Stack(
      children: [
        Positioned.fill(
          child: _CodeLineBody(
            line: widget.line,
            spans: widget.spans,
            gutterWidth: widget.gutterWidth,
            isAsked: widget.isAsked,
          ),
        ),
        if (widget.onAsk case final onAsk? when _hovering || widget.isAsked)
          Positioned(
            left: widget.askOffset + 8,
            top: 1,
            bottom: 1,
            child: _AskLineChip(onTap: () => onAsk(widget.line)),
          ),
      ],
    ),
  );
}

class _CodeLineBody extends StatelessWidget {
  const _CodeLineBody({
    required this.line,
    required this.spans,
    required this.gutterWidth,
    required this.isAsked,
  });

  final DiffLine line;
  final List<HlSpan> spans;
  final double gutterWidth;
  final bool isAsked;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: isAsked ? ThreadTones.brassFill : line.kind.background,
    ),
    child: Row(
      children: [
        _Gutter(
          width: gutterWidth,
          number: line.displayNumber,
          color: line.kind.gutterInk,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text.rich(
              TextSpan(
                children: renderHighlightedLine(spans, darculaCodeTheme),
              ),
              maxLines: 1,
              softWrap: false,
              overflow: .clip,
              style: TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: FileDiffMetrics.fontSize,
                height: 1.55,
                color: AppColors.codePlain,
                decoration: line.kind.decoration,
                decorationColor: line.kind.codeInk,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// «preguntar», chiquito, al final de la línea bajo el mouse.
class _AskLineChip extends StatelessWidget {
  const _AskLineChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.raise,
    shape: AppRadius.control.smoothBorder(
      side: const BorderSide(color: AppColors.rule),
    ),
    child: InkWell(
      onTap: onTap,
      customBorder: AppRadius.control.smoothBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisSize: .min,
          spacing: 4,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 10,
              color: AppColors.brass,
            ),
            Text(
              AppLocalizations.of(context).threadAskLine,
              maxLines: 1,
              style: const TextStyle(fontSize: 10.5, color: AppColors.ink),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Debajo del archivo: «línea 121 · [Pregunta sobre esta línea…] Preguntar
/// ×». Enter manda.
class _LineQuestionBar extends StatelessWidget {
  const _LineQuestionBar({
    required this.line,
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.onCancel,
  });

  final DiffLine line;
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        border: Border(top: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        spacing: 8,
        children: [
          Text(
            t.threadAskLineNumber(line.displayNumber),
            maxLines: 1,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              enabled: !isSending,
              onSubmitted: (_) => onSend(),
              style: const TextStyle(fontSize: 12, color: AppColors.ink),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: t.hintAskAboutThisLine,
                hintStyle: const TextStyle(
                  fontSize: 12,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
          ),
          FilledButton(
            onPressed: isSending ? null : onSend,
            style: FilledButton.styleFrom(
              visualDensity: .compact,
              textStyle: const TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 11.5,
                fontWeight: .w700,
              ),
            ),
            child: Text(t.threadAskLineSend, maxLines: 1),
          ),
          IconButton(
            tooltip: t.tooltipDismiss,
            visualDensity: .compact,
            iconSize: 14,
            color: AppColors.inkSoft,
            icon: const Icon(Icons.close),
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

/// «… 118 líneas sin cambios · mostrar»: se abre al hacer clic.
class _FoldLine extends StatelessWidget {
  const _FoldLine({
    required this.fold,
    required this.gutterWidth,
    required this.onUnfold,
  });

  final DiffFoldRow fold;
  final double gutterWidth;
  final VoidCallback onUnfold;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.bg,
    child: InkWell(
      onTap: onUnfold,
      customBorder: AppRadius.control.smoothBorder(),
      hoverColor: AppColors.raise,
      child: Row(
        children: [
          _Gutter(
            width: gutterWidth,
            number: fold.firstNumber,
            color: AppColors.inkFaint,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                AppLocalizations.of(context).threadDiffFolded(fold.count),
                maxLines: 1,
                softWrap: false,
                overflow: .clip,
                style: const TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: FileDiffMetrics.fontSize,
                  height: 1.55,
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

/// El número de línea, alineado a la derecha y separado del código por una
/// línea.
class _Gutter extends StatelessWidget {
  const _Gutter({
    required this.width,
    required this.number,
    required this.color,
  });

  final double width;
  final int number;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: double.infinity,
    alignment: .centerRight,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: const BoxDecoration(
      border: Border(right: BorderSide(color: AppColors.rule)),
    ),
    child: Text(
      '$number',
      maxLines: 1,
      style: TextStyle(
        fontFamily: AppFonts.mono,
        fontSize: FileDiffMetrics.fontSize,
        height: 1.55,
        color: color,
      ),
    ),
  );
}
