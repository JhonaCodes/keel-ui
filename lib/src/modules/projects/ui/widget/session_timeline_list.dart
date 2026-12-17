import 'dart:async';

import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/agents/model/keel_outcome_summary.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/fade_in_entrance.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/keel_outcome_panel.dart';
import 'package:keel_ui/src/modules/projects/model/closing/session_closing_summary.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_row.dart';
import 'package:keel_ui/src/modules/projects/model/review/pr_review_watch_state.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/closing/session_closing_card.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/closing/session_closing_presentation.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/pr_review_watch_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_message_bubble.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/agent_question_card.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/plan_notice_card.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/timeline_row_frame.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/thread/timeline_step_head.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// La columna de lectura del hilo de una sesión: más ancha que la del chat
/// (la línea de tiempo lleva riel, tarjetas de cambios y grafos), centrada,
/// con su margen.
abstract final class TimelineColumn {
  static const double maxWidth = 900;
  static const double sidePadding = 20;

  /// El margen lateral de la lista: va en el padding y no en un `Center`,
  /// así la rueda desplaza el hilo desde cualquier punto de la ventana.
  static double sideInset(double availableWidth) {
    final centered = (availableWidth - maxWidth) / 2 + sidePadding;
    return centered > sidePadding ? centered : sidePadding;
  }
}

/// El hilo como línea de tiempo por paso: una fila por cabeza de paso,
/// mensaje, subagente, cambios, veredicto o aviso, armadas a demanda. La
/// lista va invertida: el hilo se ancla abajo, donde llega lo nuevo.
///
/// Con [focusedStepKey] (lo pide «Ir al paso en el hilo» del plan) la lista
/// se desplaza hasta la cabeza de ese paso y la resalta un momento.
class SessionTimelineList extends StatefulWidget {
  const SessionTimelineList({
    super.key,
    required this.projectId,
    required this.sessionId,
    required this.rows,
    this.focusedStepKey,
    this.closing,
    this.references,
  });

  final String projectId;
  final String sessionId;

  /// Del más nuevo al más viejo.
  final List<SessionTimelineRow> rows;

  /// El paso ([ThreadStep.key]) al que hay que llevar el hilo.
  final String? focusedStepKey;

  /// La tarjeta de cierre de una sesión que terminó: la última fila del
  /// hilo, justo arriba del compositor.
  final SessionClosingSummary? closing;

  /// Contra qué se abren los archivos y símbolos que nombran los mensajes.
  final CodeReferenceContext? references;

  @override
  State<SessionTimelineList> createState() => _SessionTimelineListState();
}

class _SessionTimelineListState extends State<SessionTimelineList> {
  final _scroll = ScrollController();
  final _focusKey = GlobalKey();

  /// La cabeza resaltada ahora mismo; se apaga sola.
  String? _highlightedStep;
  Timer? _highlightTimer;

  /// Las filas se arman a demanda y miden distinto: la primera vez el paso
  /// puede no estar armado. Se salta a su altura estimada y se reintenta
  /// hasta que exista, con este tope.
  static const _maxRevealAttempts = 8;
  static const _highlightFor = Duration(milliseconds: 2400);

  @override
  void initState() {
    super.initState();
    _revealFocused();
  }

  @override
  void didUpdateWidget(SessionTimelineList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusedStepKey != widget.focusedStepKey) _revealFocused();
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _revealFocused() {
    final stepKey = widget.focusedStepKey;
    if (stepKey == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(stepKey, 0));
  }

  void _reveal(String stepKey, int attempt) {
    if (!mounted) return;
    final threads = SessionThreadService.instance.notifier;
    if (_focusKey.currentContext case final target?) {
      unawaited(
        Scrollable.ensureVisible(
          target,
          alignment: 0.85,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        ),
      );
      _highlightTimer?.cancel();
      setState(() => _highlightedStep = stepKey);
      _highlightTimer = Timer(_highlightFor, () {
        if (mounted) setState(() => _highlightedStep = null);
      });
      threads.clearFocus(widget.sessionId);
      return;
    }
    final index = widget.rows.indexWhere(
      (row) => row.key == TimelineStepHeadRow.keyOf(stepKey),
    );
    if (index < 0 || attempt >= _maxRevealAttempts || !_scroll.hasClients) {
      threads.clearFocus(widget.sessionId);
      return;
    }
    final position = _scroll.position;
    position.jumpTo(
      (position.maxScrollExtent * index / widget.rows.length).clamp(
        0,
        position.maxScrollExtent,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reveal(stepKey, attempt + 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.focusedStepKey ?? _highlightedStep;
    final closing = widget.closing;
    // La lista va invertida: la tarjeta de cierre es la fila 0, la de abajo.
    final offset = closing == null ? 0 : 1;
    // Selection lives in each row, never around the list: Flutter's
    // selection delegate for a scrollable loses track of a live, lazy list's
    // children under a selection and crashes every frame.
    return CodeReferenceScope(
      context: widget.references,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView.builder(
          controller: _scroll,
          reverse: true,
          padding: EdgeInsets.symmetric(
            horizontal: TimelineColumn.sideInset(constraints.maxWidth),
            vertical: 18,
          ),
          itemCount: widget.rows.length + offset,
          itemBuilder: (context, index) {
            if (closing != null && index == 0) {
              return SelectionArea(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: _WatchedClosingCard(
                    summary: closing,
                    projectId: widget.projectId,
                    sessionId: widget.sessionId,
                  ),
                ),
              );
            }
            final row = widget.rows[index - offset];
            return SelectionArea(
              key: ValueKey(row.key),
              child: _TimelineRow(
                anchorKey: row.isHeadOf(target) ? _focusKey : null,
                projectId: widget.projectId,
                sessionId: widget.sessionId,
                row: row,
                isHighlighted: row.isHeadOf(_highlightedStep),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// La tarjeta de cierre con lo que sabe el vigilante del PR de la sesión:
/// violeta y la limpieza del worktree cuando el PR se mergeó.
class _WatchedClosingCard extends StatelessWidget {
  const _WatchedClosingCard({
    required this.summary,
    required this.projectId,
    required this.sessionId,
  });

  final SessionClosingSummary summary;
  final String projectId;
  final String sessionId;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<PrReviewWatchViewModel, PrReviewWatchState>(
        viewmodel: PrReviewWatchService.instance.notifier,
        build: (state, viewmodel, keep) => SessionClosingCard(
          summary: summary.withWatch(state.watchOf(sessionId)),
          projectId: projectId,
          sessionId: sessionId,
        ),
      );
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.projectId,
    required this.sessionId,
    required this.row,
    this.anchorKey,
    this.isHighlighted = false,
  });

  final String projectId;
  final String sessionId;
  final SessionTimelineRow row;

  /// La clave con la que la lista encuentra la cabeza del paso pedido para
  /// desplazarse hasta ella; null en las demás filas.
  final GlobalKey? anchorKey;

  /// La cabeza del paso al que se acaba de llegar desde el plan.
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) => FadeInEntrance(
    child: _FocusGlow(
      key: anchorKey,
      isOn: isHighlighted,
      child: TimelineRowFrame(
        rail: row.rail,
        child: switch (row) {
          final TimelineStepHeadRow head => TimelineStepHead(row: head),
          final TimelineMessageRow message => SessionMessageBubble(
            row: message,
            projectId: projectId,
            sessionId: sessionId,
          ),
          TimelineSubagentRow(:final view) => SubagentBranchCard(view: view),
          final TimelineReportsRow reports => _StepReports(
            projectId: projectId,
            row: reports,
          ),
          final TimelineVerdictRow verdict => _StepVerdict(
            projectId: projectId,
            sessionId: sessionId,
            row: verdict,
          ),
          TimelineNoticeRow(plan: final plan?) => PlanNoticeCard(plan: plan),
          TimelineNoticeRow(question: final question?) => AgentQuestionCard(
            asker: question.asker,
            askerName: question.askerName,
            body: question.body,
            meta: question.toMeta(AppLocalizations.of(context)),
          ),
          TimelineNoticeRow(:final message) => ThreadNoticeBox(
            text: message.text,
          ),
        },
      ),
    ),
  );
}

/// El resalte de la cabeza de un paso al llegar desde el plan: el fondo
/// levantado con el filo dorado a la izquierda, como la tarea elegida en la
/// lista del plan. Se apaga con un fundido.
class _FocusGlow extends StatelessWidget {
  const _FocusGlow({super.key, required this.isOn, required this.child});

  final bool isOn;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 420),
    decoration: ShapeDecoration(
      color: isOn ? AppColors.raise : Colors.transparent,
      shape: AppRadius.control.smoothBorder(),
      shadows: [
        if (isOn)
          const BoxShadow(
            color: AppColors.brass,
            offset: Offset(-2, 0),
            spreadRadius: -0.5,
          ),
      ],
    ),
    child: child,
  );
}

/// «Cambios de este paso» siempre que el paso tocó código, y «Dónde
/// impacta» si hay grafo.
class _StepReports extends StatelessWidget {
  const _StepReports({required this.projectId, required this.row});

  final String projectId;
  final TimelineReportsRow row;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    spacing: 8,
    children: [
      StepChangesCard(
        changes: row.changes,
        actions: SessionThreadService.instance.notifier.fileActionsOf(
          projectId,
        ),
      ),
      if (!row.impact.isEmpty) ImpactGraphCard(graph: row.impact),
    ],
  );
}

/// El GO / NO-GO del paso: «Seguir» retoma el flujo parado, «Ver evidencia»
/// abre el bloque `keel-outcome` que lo dio.
class _StepVerdict extends StatelessWidget {
  const _StepVerdict({
    required this.projectId,
    required this.sessionId,
    required this.row,
  });

  final String projectId;
  final String sessionId;
  final TimelineVerdictRow row;

  Future<void> _openEvidence(BuildContext context) => showFormPanel<void>(
    context,
    width: 720,
    child: KeelOutcomePanel(
      summary: KeelOutcomeSummary.from(row.outcomeSource),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 4),
      child: VerdictEvent(
        verdict: row.verdict,
        nextLabel: row.nextTitle.isEmpty
            ? null
            : t.threadVerdictNextTo(row.nextTitle),
        onNext: row.canContinue
            ? () => ProjectsService.instance.notifier.resumeWorkflow(
                projectId,
                sessionId,
              )
            : null,
        onEvidence: row.outcomeSource.isEmpty
            ? null
            : () => _openEvidence(context),
      ),
    );
  }
}
