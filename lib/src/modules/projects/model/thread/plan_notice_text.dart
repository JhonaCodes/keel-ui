import 'package:keel_ui/src/modules/projects/model/plan/plan_task_status.dart';
import 'package:keel_ui/src/modules/projects/model/thread/plan_notice.dart';

/// One point as the notice writes it: «✓  Decidir el mensaje — implementador».
typedef PlanNoticeLine = ({PlanTaskStatus status, String text, String role});

/// What a plan notice says, before matching it to the session's plan.
typedef PlanNoticeDraft = ({
  int? done,
  int total,
  List<PlanNoticeLine> lines,
  String trailing,
});

/// What Keel's own notices say, read back. Pure: same text, same result.
extension PlanNoticeText on String {
  static final _fullHead = RegExp(
    r'^PLAN (?:DE TRABAJO|REPLANIFICADO) · (\d+) puntos',
  );
  static final _progressHead = RegExp(r'^PLAN · (\d+) de (\d+)');
  static final _line = RegExp(r'^([✓○–])\s+(.+?)(?:\s+—\s+([^\s—]+))?$');
  static final _question = RegExp(r'^@(\S+) necesita tu respuesta: ([\s\S]+)$');

  /// Backticks, a camelCase or snake_case name, or a file name.
  static final _code = RegExp(
    r'`([^`]+)`|\b[a-z]+[A-Z][A-Za-z0-9]*\b|\b\w+_\w+\b|\b[\w-]+\.[a-z]{1,5}\b',
  );

  /// Where the verb ends when the planner wrote «Verbo: resto».
  static final _leadEdge = RegExp(r':\s|\s—\s|\s-\s');

  /// The plan notice's points and counts; null if this is not one.
  PlanNoticeDraft? toPlanNoticeDraft() {
    final full = _fullHead.firstMatch(this);
    final progress = _progressHead.firstMatch(this);
    if (full == null && progress == null) return null;
    final blank = indexOf('\n\n');
    final head = blank < 0 ? this : substring(0, blank);
    final lines = <PlanNoticeLine>[
      for (final raw in head.split('\n').skip(1))
        if (_line.firstMatch(raw.trim()) case final match?)
          (
            status: switch (match.group(1)) {
              '✓' => PlanTaskStatus.done,
              '–' => PlanTaskStatus.discarded,
              _ => PlanTaskStatus.pending,
            },
            text: match.group(2) ?? '',
            role: match.group(3) ?? '',
          ),
    ];
    return (
      done: int.tryParse(progress?.group(1) ?? ''),
      total:
          int.tryParse(full?.group(1) ?? progress?.group(2) ?? '') ??
          lines.length,
      lines: lines,
      trailing: blank < 0 ? '' : substring(blank).trim(),
    );
  }

  /// «@maestro-builder necesita tu respuesta: …» → who asks and what.
  ({String handle, String body})? toAgentQuestion() {
    final match = _question.firstMatch(trim());
    if (match == null) return null;
    return (handle: match.group(1) ?? '', body: (match.group(2) ?? '').trim());
  }

  /// The verb in bold: up to «:» or « — » when the planner wrote one, else
  /// the first word.
  ({String lead, String rest}) toPlanLead() {
    final line = trim();
    final edge = _leadEdge.firstMatch(line);
    if (edge != null && edge.start > 0 && edge.start <= 40) {
      return (
        lead: line.substring(0, edge.start),
        rest: line.substring(edge.end),
      );
    }
    final space = line.indexOf(' ');
    if (space < 0) return (lead: line, rest: '');
    return (lead: line.substring(0, space), rest: line.substring(space + 1));
  }

  /// The text with its code names split out as chips.
  List<PlanNoticeSegment> toPlanSegments() {
    final segments = <PlanNoticeSegment>[];
    var cursor = 0;
    for (final match in _code.allMatches(this)) {
      if (match.start > cursor) {
        segments.add(PlanNoticeSegment(text: substring(cursor, match.start)));
      }
      segments.add(
        PlanNoticeSegment(
          text: match.group(1) ?? match.group(0) ?? '',
          isCode: true,
        ),
      );
      cursor = match.end;
    }
    if (cursor < length) {
      segments.add(PlanNoticeSegment(text: substring(cursor)));
    }
    return segments;
  }
}
