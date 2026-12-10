import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/test_run/test_case.dart';
import 'package:keel_core/modules/agents/model/test_run/test_case_status.dart';
import 'package:keel_core/modules/agents/model/test_run/test_run.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_scaffold.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_file_group.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_filter.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_view.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/test_run_view_state.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/test_run_view_viewmodel.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/report_elements_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Los tests que corrió un comando, colgados de la fila del `Bash` que los
/// lanzó.
///
/// Mientras corre: la ruedita, una barra que se llena (verde pasan, rojo
/// fallan, latón corriendo), los contadores y la lista por archivo con cada
/// test cargando, pasando o fallando. Al terminar: «2 fallan de 1627» o
/// «✓ 1627 pasan», la barra, y todos los tests por archivo con los que
/// fallan primero y abiertos con su error.
///
/// El filtro «Todos · Fallan N · Pasan N», los archivos abiertos y el «ver
/// más» viven en [TestRunViewViewModel], por corrida: el hilo es una lista
/// virtualizada y la tarjeta tiene que volver como la dejaron.
class TestRunCard extends StatelessWidget {
  const TestRunCard({super.key, required this.run});

  final TestRun run;

  static const radius = 10.0;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<TestRunViewViewModel, TestRunViewState>(
        viewmodel: TestRunViewService.instance.notifier,
        build: (view, viewmodel, keep) => Container(
          clipBehavior: .antiAlias,
          decoration: ShapeDecoration(
            color: AppColors.panel,
            shape: radius.smoothBorder(
              side: BorderSide(
                color: run.isRunning ? AppColors.brassDeep : AppColors.rule,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              _RunHeader(run: run),
              _FilterChips(
                run: run,
                selected: view.filterOf(run.id),
                onSelect: (filter) => viewmodel.selectFilter(run.id, filter),
              ),
              _SegmentBar(run: run),
              if (run.isRunning) _LiveCounts(run: run),
              _FileList(run: run, view: view, viewmodel: viewmodel),
            ],
          ),
        ),
      );
}

/// La cabeza: en vivo, «Corriendo tests · test/order · 1627» con su reloj;
/// terminada, el número grande de lo que falló (o de lo que pasó).
class _RunHeader extends StatelessWidget {
  const _RunHeader({required this.run});

  final TestRun run;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
    child: Row(
      spacing: 10,
      children: [
        Expanded(
          child: switch (run) {
            TestRun(isRunning: true) => _LiveHeadline(run: run),
            TestRun(failedCount: > 0) => _FailedHeadline(run: run),
            _ => _PassedHeadline(run: run),
          },
        ),
        TestRunClock(run: run, face: .header),
      ],
    ),
  );
}

class _LiveHeadline extends StatelessWidget {
  const _LiveHeadline({required this.run});

  final TestRun run;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    crossAxisAlignment: .center,
    children: [
      const SizedBox.square(
        dimension: 11,
        child: CircularProgressIndicator(
          strokeWidth: 1.6,
          color: AppColors.brass,
          backgroundColor: AppColors.brassDeep,
        ),
      ),
      Text(
        AppLocalizations.of(context).testRunRunningTitle,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: .w600,
          color: AppColors.ink,
        ),
      ),
      Text(
        run.liveSubtitle,
        style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
      ),
    ],
  );
}

class _FailedHeadline extends StatelessWidget {
  const _FailedHeadline({required this.run});

  final TestRun run;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Wrap(
      spacing: 10,
      crossAxisAlignment: .center,
      children: [
        _BigNumber(text: '${run.failedCount}', color: AppColors.errInk),
        Text(
          t.testRunFailedOfTotal(run.failedCount, run.knownTotal),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: .w600,
            color: AppColors.ink,
          ),
        ),
        Text(
          run.toFinishedSubtitle(t),
          style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
        ),
      ],
    );
  }
}

class _PassedHeadline extends StatelessWidget {
  const _PassedHeadline({required this.run});

  final TestRun run;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      crossAxisAlignment: .center,
      children: [
        const Icon(Icons.check, size: 16, color: AppColors.added),
        _BigNumber(text: '${run.passedCount}', color: AppColors.added),
        Text(
          t.testRunPassedWord(run.passedCount),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: .w600,
            color: AppColors.ink,
          ),
        ),
        if (run.skippedCount > 0)
          Text(
            t.testRunSkippedCount(run.skippedCount),
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
          ),
      ],
    );
  }
}

class _BigNumber extends StatelessWidget {
  const _BigNumber({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: 18, fontWeight: .w700, color: color),
  );
}

/// Dónde se muestra el reloj de una corrida.
enum TestRunClockFace {
  /// A la derecha de la cabeza de la tarjeta: «0:42».
  header,

  /// A la derecha de la fila del `Bash` que la lanzó: «● corriendo · 0:42»,
  /// «✗ 2 fallan · 1:58», «✓ 1627 pasan · 1:58».
  toolRow,
}

/// Cuánto lleva (o cuánto tardó) una corrida, en «m:ss». Mientras corre se
/// refresca cada segundo.
class TestRunClock extends StatefulWidget {
  const TestRunClock({super.key, required this.run, required this.face});

  final TestRun run;
  final TestRunClockFace face;

  @override
  State<TestRunClock> createState() => _TestRunClockState();
}

class _TestRunClockState extends State<TestRunClock> {
  Timer? _ticker;

  static const _tick = Duration(seconds: 1);

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(TestRunClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  void _syncTicker() {
    if (!widget.run.isRunning) {
      _ticker?.cancel();
      _ticker = null;
      return;
    }
    _ticker ??= Timer.periodic(_tick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final clock = widget.run.elapsedMs(DateTime.now()).toRunClock();
    return switch (widget.face) {
      TestRunClockFace.header => Text(
        clock,
        style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
      ),
      TestRunClockFace.toolRow => Text(
        widget.run.toRowOutcome(t, clock),
        maxLines: 1,
        overflow: .ellipsis,
        style: TextStyle(fontSize: 11, color: widget.run.rowOutcomeInk),
      ),
    };
  }
}

/// «Todos · Fallan N · Pasan N».
class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.run,
    required this.selected,
    required this.onSelect,
  });

  final TestRun run;
  final TestRunFilter selected;
  final ValueChanged<TestRunFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          ...TestRunFilter.values.map(
            (filter) => CatalogFilterChip(
              label: filter.toLabel(t, run),
              selected: filter == selected,
              onTap: () => onSelect(filter),
            ),
          ),
        ],
      ),
    );
  }
}

/// La barra de 6 px: verde lo que pasa, rojo lo que falla (al menos 3 px,
/// para que una falla en 1600 se vea) y latón lo que corre.
class _SegmentBar extends StatelessWidget {
  const _SegmentBar({required this.run});

  final TestRun run;

  static const _height = 6.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(_height / 2),
      child: Container(
        height: _height,
        color: AppColors.raise,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final widths = run.barWidths(constraints.maxWidth);
            return Row(
              crossAxisAlignment: .stretch,
              children: [
                _Segment(width: widths.passed, color: AppColors.added),
                _Segment(width: widths.failed, color: AppColors.removed),
                _Segment(width: widths.running, color: AppColors.brass),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _Segment extends StatelessWidget {
  const _Segment({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: ColoredBox(color: color),
  );
}

/// «552 pasan · 2 fallan · 3 corriendo · 1070 en cola», con el número
/// resaltado en el color de cada uno.
class _LiveCounts extends StatelessWidget {
  const _LiveCounts({required this.run});

  final TestRun run;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Wrap(
        spacing: 14,
        runSpacing: 2,
        children: [
          _Count(
            label: t.testRunPassedCount(run.passedCount),
            count: run.passedCount,
            color: AppColors.added,
          ),
          _Count(
            label: t.testRunFailedCount(run.failedCount),
            count: run.failedCount,
            color: AppColors.errInk,
          ),
          _Count(
            label: t.testRunRunningCount(run.runningCount),
            count: run.runningCount,
            color: AppColors.brass,
          ),
          if (run.queuedCount case final queued?)
            _Count(
              label: t.testRunQueuedCount(queued),
              count: queued,
              color: AppColors.inkSoft,
            ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.count, required this.color});

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final parts = label.splitAroundCount(count);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: parts.before),
          TextSpan(
            text: parts.number,
            style: TextStyle(fontWeight: .w700, color: color),
          ),
          TextSpan(text: parts.after),
        ],
      ),
      style: const TextStyle(
        fontSize: 11.5,
        color: AppColors.inkSoft,
        fontWeight: AppWeights.secondary,
      ),
    );
  }
}

/// Los archivos de la corrida según el filtro, con «+ N archivos más».
class _FileList extends StatelessWidget {
  const _FileList({
    required this.run,
    required this.view,
    required this.viewmodel,
  });

  final TestRun run;
  final TestRunViewState view;
  final TestRunViewViewModel viewmodel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final groups = run.fileGroups(view.filterOf(run.id));
    final showAll = view.isShowingAllFiles(run.id);
    final hidden = groups.hiddenCount(showAll: showAll);
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        if (groups.isEmpty)
          _QuietLine(
            text: run.tests.isEmpty ? t.testRunEmpty : t.testRunFilterEmpty,
          ),
        ...groups
            .visible(showAll: showAll)
            .map(
              (group) => _FileGroupView(
                run: run,
                group: group,
                isOpen: group.isOpen(
                  toggled: view.isToggled(run.id, group.file),
                  groupCount: groups.length,
                ),
                showAllTests: view.isShowingAllTests(run.id, group.file),
                viewmodel: viewmodel,
              ),
            ),
        if (hidden > 0)
          _MoreLink(
            label: t.testRunMoreFiles(hidden),
            indent: 12,
            onTap: () => viewmodel.showAllFiles(run.id),
          ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _QuietLine extends StatelessWidget {
  const _QuietLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.raise)),
    ),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
    ),
  );
}

/// Un archivo: su cabecera plegable y, abierto, sus tests.
class _FileGroupView extends StatelessWidget {
  const _FileGroupView({
    required this.run,
    required this.group,
    required this.isOpen,
    required this.showAllTests,
    required this.viewmodel,
  });

  final TestRun run;
  final TestFileGroup group;
  final bool isOpen;
  final bool showAllTests;
  final TestRunViewViewModel viewmodel;

  @override
  Widget build(BuildContext context) {
    final hidden = group.hiddenTestCount(showAll: showAllTests);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.raise)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          _FileHeader(
            run: run,
            group: group,
            isOpen: isOpen,
            onTap: () => viewmodel.toggleFile(run.id, group.file),
          ),
          if (isOpen) ...[
            ...group
                .visibleTests(showAll: showAllTests)
                .map((test) => _TestEntry(test: test)),
            if (hidden > 0)
              _MoreLink(
                label: AppLocalizations.of(context).testRunMoreTests(hidden),
                indent: 40,
                onTap: () => viewmodel.showAllTests(run.id, group.file),
              ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _FileHeader extends StatelessWidget {
  const _FileHeader({
    required this.run,
    required this.group,
    required this.isOpen,
    required this.onTap,
  });

  final TestRun run;
  final TestFileGroup group;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return InkWell(
      onTap: onTap,
      customBorder: AppRadius.control.smoothBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          spacing: 8,
          children: [
            Icon(
              isOpen ? Icons.expand_more : Icons.chevron_right,
              size: 14,
              color: AppColors.inkSoft,
            ),
            Expanded(
              child: Row(
                spacing: 8,
                children: [
                  Flexible(
                    child: Text(
                      group.toFileLabel(run),
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: .w500,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  _FileStatus(
                    text: group.toStatusLabel(t),
                    color: group.statusColor,
                  ),
                ],
              ),
            ),
            _FileStatus(
              text: group.toTrailingLabel(t),
              color: AppColors.inkSoft,
            ),
          ],
        ),
      ),
    );
  }
}

class _FileStatus extends StatelessWidget {
  const _FileStatus({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 11.5, color: color));
}

/// Un test y, si falló, su caja de error abierta.
class _TestEntry extends StatelessWidget {
  const _TestEntry({required this.test});

  final TestCase test;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    children: [
      _TestRow(test: test),
      if (test.status == TestCaseStatus.failed) _FailureBox(test: test),
    ],
  );
}

class _TestRow extends StatelessWidget {
  const _TestRow({required this.test});

  final TestCase test;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 12, 0),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 4,
        children: [
          Row(
            crossAxisAlignment: .start,
            spacing: 8,
            children: [
              SizedBox(
                width: 18,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: _TestMarker(status: test.status),
                ),
              ),
              Expanded(
                child: Text(
                  test.name,
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                test.toDurationLabel(t),
                style: TextStyle(fontSize: 11, color: test.durationColor),
              ),
            ],
          ),
          LinearProgressIndicator(
            minHeight: 1,
            value: test.status.progressValue,
            color: test.status.progressColor,
            backgroundColor: AppColors.raise,
          ),
        ],
      ),
    );
  }
}

class _TestMarker extends StatelessWidget {
  const _TestMarker({required this.status});

  final TestCaseStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    TestCaseStatus.running => const Align(
      alignment: .centerLeft,
      child: SizedBox.square(
        dimension: 11,
        child: CircularProgressIndicator(
          strokeWidth: 1.6,
          color: AppColors.brass,
          backgroundColor: AppColors.brassDeep,
        ),
      ),
    ),
    _ => Icon(status.icon, size: 13, color: status.color),
  };
}

/// La caja de un test que falló: `archivo:línea` · el error, y debajo el
/// primer marco de la pila que es del proyecto. El botón copia el fallo
/// entero, con la pila completa.
class _FailureBox extends StatelessWidget {
  const _FailureBox({required this.test});

  final TestCase test;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(40, 4, 12, 8),
    padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
    decoration: ShapeDecoration(
      color: AppColors.removed.withValues(alpha: 0.07),
      shape: AppRadius.control.smoothBorder(
        side: BorderSide(color: AppColors.removed.withValues(alpha: 0.5)),
      ),
    ),
    child: Row(
      crossAxisAlignment: .start,
      spacing: 4,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            spacing: 6,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    if (test.location.isNotEmpty)
                      TextSpan(
                        text: test.location,
                        style: const TextStyle(color: AppColors.brass),
                      ),
                    if (test.location.isNotEmpty && test.error.isNotEmpty)
                      const TextSpan(text: ' · '),
                    TextSpan(text: test.error),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.55,
                  color: AppColors.ink,
                ),
              ),
              if (test.firstFrame.isNotEmpty)
                Text(
                  test.firstFrame,
                  style: const TextStyle(
                    fontFamily: AppFonts.mono,
                    fontSize: 11.5,
                    height: 1.55,
                    color: AppColors.errInk,
                  ),
                ),
            ],
          ),
        ),
        _CopyFailureButton(report: test.toFailureReport()),
      ],
    ),
  );
}

/// Copia el fallo entero. Al copiar, el ícono pasa a ✓ un momento.
class _CopyFailureButton extends StatefulWidget {
  const _CopyFailureButton({required this.report});

  final String report;

  @override
  State<_CopyFailureButton> createState() => _CopyFailureButtonState();
}

class _CopyFailureButtonState extends State<_CopyFailureButton> {
  bool _copied = false;
  Timer? _reset;

  static const _checkFor = Duration(milliseconds: 1500);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.report));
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
    return IconButton(
      tooltip: _copied ? t.testRunCopied : t.testRunCopyFailure,
      visualDensity: .compact,
      iconSize: 14,
      style: IconButton.styleFrom(shape: AppRadius.control.smoothBorder()),
      color: _copied ? AppColors.added : AppColors.inkSoft,
      icon: Icon(_copied ? Icons.check : Icons.copy_rounded),
      onPressed: _copy,
    );
  }
}

/// «+ N archivos más», «+ N tests más».
class _MoreLink extends StatelessWidget {
  const _MoreLink({
    required this.label,
    required this.indent,
    required this.onTap,
  });

  final String label;
  final double indent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(indent - 6, 2, 12, 6),
    child: Align(
      alignment: .centerLeft,
      child: InkWell(
        onTap: onTap,
        customBorder: AppRadius.control.smoothBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.brass),
          ),
        ),
      ),
    ),
  );
}
