import 'package:path/path.dart' as p;

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_tool_activity.dart';
import 'package:keel_core/modules/agents/model/chat_message.dart';
import 'package:keel_core/modules/agents/model/file_edit.dart';
import 'package:keel_core/modules/agents/model/line_diff.dart';
import 'package:keel_core/modules/agents/model/message_block.dart';
import 'package:keel_core/modules/agents/model/tool_call_status.dart';
import 'package:keel_core/modules/projects/model/session_subagent.dart';
import 'package:keel_core/modules/projects/model/turn_outcome_report.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/message_body_part.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_agent_badge.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_report.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_subagent_view.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_run.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_total.dart';

/// Lee la actividad guardada de un hilo —llamadas a herramienta y archivos
/// cambiados— y la convierte en lo que dibujan los widgets del hilo. La usan
/// el hilo de una sesión y el chat 1:1 / Keel AI, para que los dos muestren
/// lo mismo de la misma forma.
///
/// Guarda un solo estado: el conteo de líneas de cada par antes/después ya
/// medido. El hilo se rearma en cada chunk del turno en vivo, y un diff de
/// líneas por archivo en cada rearmado se nota.
class ThreadActivityReader {
  final Map<(String?, String), ({int added, int removed})> _lineCounts = {};

  static const _maxCachedCounts = 400;

  /// Tope de archivos cambiados en el grafo de impacto: más que esto no se
  /// lee.
  static const _maxImpactNodes = 8;

  /// Tope de archivos que lo usan y de tests en el grafo: con más, las
  /// líneas se enredan. Los archivos que sobran van en «+N archivos más».
  static const _maxImpactUses = 3;
  static const _maxImpactTests = 3;

  /// Con más llamadas que esto, un paso (o un mensaje) muestra el resumen
  /// «Bash 7 · Edit 3» y pliega sus tandas a lo que importa.
  static const foldAbove = 6;

  /// Lo que se ve de la respuesta de un subagente plegado.
  static const _subagentResultChars = 280;
  static const _subagentResultLines = 4;

  /// Un bloque ```keel-outcome entero, con su cuerpo en el grupo 1.
  static final _outcomeFence = RegExp(
    r'```keel-outcome[^\n]*\n([\s\S]*?)\n?```',
  );

  /// Un `Bash` que corre tests, por su comando.
  static final _testCommand = RegExp(
    r'\b(flutter|dart)\s+test\b'
    r'|\b(yarn|npm|pnpm|bun)\s+(run\s+)?test\b'
    r'|\b(jest|vitest|mocha|pytest|phpunit)\b'
    r'|\bpython3?\s+-m\s+(pytest|unittest)\b'
    r'|\bcargo\s+(test|nextest)\b'
    r'|\bgo\s+test\b'
    r'|\b(gradlew?|mvn|swift)\s+test\b'
    r'|\bxcodebuild\b.*\btest\b',
  );

  /// Una línea de chequeo del resumen de un veredicto: «✓ paridad»,
  /// «✗ 2 tests fallan», «○ dispositivo», «- [x] alcance».
  static final _checkLine = RegExp(
    r'^\s*(?:[-*]\s+)?(?:(✓|✔|☑|\[x\])|(✗|✘|×|❌|\[ \])|(○|◌|⏳))\s*(.+)$',
  );

  /// La sigla y el color de [profile] en el hilo.
  ThreadAgentBadge badgeOf(AgentProfile profile, List<String> memberIds) =>
      ThreadAgentBadge(
        profileId: profile.id,
        name: profile.name,
        initials: _initialsOf(profile.name),
        paletteIndex: authorPaletteIndex(profile.id, memberIds),
        role: profile.role.trim(),
      );

  /// Las llamadas de [message], clasificadas, en orden.
  List<ThreadToolRow> toolRowsOf(ChatMessage message) => [
    for (final call in message.toolCalls) rowOf(call),
  ];

  ThreadToolRow rowOf(MessageToolBlock call) => ThreadToolRow(
    call: call,
    category: _categoryOf(call),
    isTestRun:
        call.kind == AgentToolKind.bash && _testCommand.hasMatch(call.target),
  );

  /// El cuerpo de [message] en el orden en que el modelo lo emitió: texto y
  /// tandas de llamadas seguidas. Con [foldKey], las tandas se pliegan a lo
  /// que importa ([ThreadToolRun.foldedRows]).
  ///
  /// [hiddenCallIds] saca las llamadas que el hilo ya dibuja de otra forma
  /// (el `Task` de un subagente, que va como rama). Con [withoutVerdict], el
  /// bloque `keel-outcome` que trae veredicto sale del texto: el veredicto
  /// va como evento del paso, no como píldora dentro del mensaje.
  List<MessageBodyPart> partsOf(
    ChatMessage message, {
    String foldKey = '',
    Set<String> hiddenCallIds = const {},
    bool withoutVerdict = false,
  }) {
    final parts = <MessageBodyPart>[];
    final pending = <ThreadToolRow>[];
    void flushTools() {
      if (pending.isEmpty) return;
      parts.add(MessageToolRunPart(runOf([...pending], foldKey: foldKey)));
      pending.clear();
    }

    for (final block in message.blocks) {
      switch (block) {
        case MessageTextBlock(:final text):
          final shown = withoutVerdict ? _withoutVerdictOutcome(text) : text;
          if (shown.trim().isEmpty) continue;
          flushTools();
          parts.add(MessageTextPart(shown));
        case MessageToolBlock(:final id) when hiddenCallIds.contains(id):
          break;
        case MessageToolBlock():
          pending.add(rowOf(block));
        case MessageFileEditBlock():
          break;
      }
    }
    flushTools();
    return parts;
  }

  /// Una tanda de llamadas, plegable si trae [foldKey].
  ThreadToolRun runOf(List<ThreadToolRow> rows, {String foldKey = ''}) =>
      ThreadToolRun(
        rows: rows,
        foldKey: foldKey,
        foldedRows: foldKey.isEmpty
            ? const []
            : rows.where(_isNotable).toList(),
      );

  /// Lo que no se esconde al plegar: lo que falló, lo que sigue corriendo,
  /// los tests (por el comando o porque trae su corrida) y lo que escribió
  /// en un archivo.
  static bool _isNotable(ThreadToolRow row) =>
      row.isTestRun ||
      row.call.testRun != null ||
      row.call.status != ToolCallStatus.ok ||
      switch (row.call.kind) {
        AgentToolKind.edit ||
        AgentToolKind.multiEdit ||
        AgentToolKind.write ||
        AgentToolKind.notebookEdit => true,
        _ => false,
      };

  /// El cuerpo del último bloque `keel-outcome` de [text], para abrirlo
  /// como evidencia. Vacío si no hay.
  String outcomeSourceOf(String text) =>
      _outcomeFence.allMatches(text).lastOrNull?.group(1)?.trim() ?? '';

  String _withoutVerdictOutcome(String text) =>
      text.replaceAllMapped(_outcomeFence, (match) {
        final report = parseKeelOutcome(match.group(0) ?? '');
        return report?.verdict == null ? match.group(0) ?? '' : '';
      });

  /// Un subagente como rama del paso: [siblings] son los otros del mismo
  /// paso, para saber si corrió a la par de alguno.
  ThreadSubagentView subagentViewOf(
    SessionSubagent subagent, {
    required int parentPaletteIndex,
    required Iterable<SessionSubagent> siblings,
    required DateTime now,
  }) {
    final end = subagent.finishedAt ?? now;
    final result = subagent.result.trim();
    final lastIndex = subagent.tools.length - 1;
    return ThreadSubagentView(
      subagent: subagent,
      parentPaletteIndex: parentPaletteIndex,
      durationMs: end.difference(subagent.startedAt).inMilliseconds,
      isParallel: siblings.any(
        (other) =>
            other.id != subagent.id &&
            other.startedAt.isBefore(end) &&
            subagent.startedAt.isBefore(other.finishedAt ?? now),
      ),
      hasLongResult:
          result.length > _subagentResultChars ||
          '\n'.allMatches(result).length >= _subagentResultLines,
      tools: runOf([
        for (final (index, activity) in subagent.tools.indexed)
          ThreadToolRow(
            call: MessageToolBlock(
              name: _toolNameOf(activity.kind),
              kind: activity.kind,
              label: activity.label,
              target: activity.label,
              startedAt: subagent.startedAt,
              status: subagent.isRunning && index == lastIndex
                  ? ToolCallStatus.running
                  : ToolCallStatus.ok,
            ),
            category: ThreadToolCategory.internal,
          ),
      ], foldKey: 'subagent:${subagent.id}'),
    );
  }

  /// El nombre con el que la CLI llama a cada tipo de herramienta: los
  /// subagentes guardan el tipo y la etiqueta, no el nombre.
  static String _toolNameOf(AgentToolKind kind) => switch (kind) {
    AgentToolKind.bash => 'Bash',
    AgentToolKind.read => 'Read',
    AgentToolKind.write => 'Write',
    AgentToolKind.edit => 'Edit',
    AgentToolKind.multiEdit => 'MultiEdit',
    AgentToolKind.grep => 'Grep',
    AgentToolKind.glob => 'Glob',
    AgentToolKind.webFetch => 'WebFetch',
    AgentToolKind.webSearch => 'WebSearch',
    AgentToolKind.task => 'Task',
    AgentToolKind.todoWrite => 'TodoWrite',
    AgentToolKind.notebookEdit => 'NotebookEdit',
    AgentToolKind.bashOutput => 'BashOutput',
    AgentToolKind.killShell => 'KillShell',
    AgentToolKind.exitPlanMode => 'ExitPlanMode',
    AgentToolKind.other => 'Tool',
  };

  /// Cuántas llamadas hubo de cada cosa, de más a menos.
  List<ThreadToolTotal> totalsOf(Iterable<ThreadToolRow> rows) {
    final counts = <(ThreadToolCategory, String), int>{};
    for (final row in rows) {
      final key = (row.category, _totalKeyOf(row));
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return [
      for (final MapEntry(key: (category, key), value: count) in counts.entries)
        ThreadToolTotal(category: category, key: key, count: count),
    ]..sort((a, b) => b.count.compareTo(a.count));
  }

  /// Un cambio por archivo: el primer «antes» y el último «después», con las
  /// líneas sumadas y quitadas. Un archivo que terminó igual que empezó no
  /// cambió.
  List<ThreadFileChange> fileChangesOf(Iterable<FileEdit> edits) {
    final firstBefore = <String, String?>{};
    final lastAfter = <String, String>{};
    for (final edit in edits) {
      final path = p.normalize(edit.path);
      if (!firstBefore.containsKey(path)) {
        firstBefore[path] = edit.beforeContent;
      }
      lastAfter[path] = edit.afterContent;
    }
    return [
      for (final MapEntry(key: path, value: before) in firstBefore.entries)
        if (lastAfter[path] case final after? when after != before)
          _changeOf(path, before, after),
    ];
  }

  /// Del archivo cambiado a quien lo usa y a los tests, con lo que el paso
  /// editó, leyó y corrió.
  ///
  /// «Lo usa» es lo que el paso leyó (`Read`) o buscó en un archivo puntual
  /// (`Grep`/`Glob` con ruta de archivo) y no cambió. Los tests son sus
  /// `Bash` de tests terminados; de un mismo comando cuenta la última
  /// corrida.
  ///
  /// Se dibuja limpio, sin aristas cruzadas: entran los [_maxImpactUses]
  /// archivos más cercanos a lo cambiado (misma carpeta primero, después los
  /// más leídos) y el resto va en un nodo «+N archivos más»; entran hasta
  /// [_maxImpactTests] tests. Cada archivo que lo usa cuelga de UN cambiado
  /// (el más cercano) y cada test de UN archivo, y las columnas se ordenan
  /// por de quién cuelgan: así ninguna línea pasa por encima de otra. La
  /// línea roja de una falla sale solo del archivo que lleva a ese test; si
  /// no se sabe cuál es, del cambiado.
  ImpactGraph impactOf({
    required List<ThreadToolRow> rows,
    required List<ThreadFileChange> changes,
  }) {
    final changedPaths = {for (final change in changes) change.path};
    final shownChanges = changes.take(_maxImpactNodes).toList();
    final changed = [
      for (final change in shownChanges)
        ImpactNode(
          id: 'changed:${change.path}',
          label: p.basename(change.path),
          detail: change.toCountsLabel(),
          kind: ImpactNodeKind.changed,
        ),
    ];

    final readsByPath = <String, int>{};
    for (final row in rows) {
      final path = _usedFileOf(row.call);
      if (path == null || changedPaths.contains(path)) continue;
      readsByPath[path] = (readsByPath[path] ?? 0) + 1;
    }
    final ranked = _rankedUses(readsByPath, shownChanges);
    final closest = ranked.take(_maxImpactUses).toList();
    // Agrupados por el cambiado del que cuelgan, en su orden: las líneas de
    // la primera columna a la segunda salen paralelas.
    final shownUses = [
      for (final (index, _) in shownChanges.indexed)
        ...closest.where((use) => use.sourceIndex == index),
    ];
    final hiddenUses = ranked.length - shownUses.length;
    final uses = [
      for (final use in shownUses)
        ImpactNode(
          id: 'uses:${use.path}',
          label: p.basename(use.path),
          kind: ImpactNodeKind.uses,
        ),
    ];
    final moreUses = hiddenUses > 0 && changed.isNotEmpty
        ? ImpactNode(
            id: 'uses:+',
            label: '',
            kind: ImpactNodeKind.moreUses,
            hiddenCount: hiddenUses,
          )
        : null;

    final lastRunByCommand = <String, ThreadToolRow>{};
    for (final row in rows) {
      if (!row.isTestRun || row.call.status == ToolCallStatus.running) {
        continue;
      }
      lastRunByCommand
        ..remove(row.call.target)
        ..[row.call.target] = row;
    }
    final runs = lastRunByCommand.values.take(_maxImpactTests).toList();
    if (changed.isEmpty && runs.isEmpty) return const ImpactGraph();

    final tests =
        [
          for (final (index, row) in runs.indexed)
            _testLinkOf(
              row: row,
              index: index,
              runCount: runs.length,
              uses: uses,
              changed: changed,
            ),
        ]..sort(
          (a, b) => switch (a.order.compareTo(b.order)) {
            0 => a.index.compareTo(b.index),
            final byOrder => byOrder,
          },
        );

    return ImpactGraph(
      nodes: [
        ...changed,
        ...uses,
        ?moreUses,
        for (final test in tests) test.node,
      ],
      edges: [
        for (final (index, use) in uses.indexed)
          ImpactEdge(
            from: changed[shownUses[index].sourceIndex].id,
            to: use.id,
          ),
        if ((moreUses, changed.lastOrNull) case (
          final ImpactNode more,
          final ImpactNode last,
        ))
          ImpactEdge(from: last.id, to: more.id),
        for (final test in tests)
          if (test.sourceId case final sourceId?)
            ImpactEdge(
              from: sourceId,
              to: test.node.id,
              failing: test.node.kind == ImpactNodeKind.testFail,
            ),
      ],
    );
  }

  /// Los archivos que lo usan, del más cercano a lo cambiado al más lejano:
  /// primero los que comparten más carpeta con un cambiado, después los más
  /// leídos, después en el orden en que se leyeron. Cada uno con el índice
  /// del cambiado del que cuelga.
  List<({String path, int sourceIndex})> _rankedUses(
    Map<String, int> readsByPath,
    List<ThreadFileChange> changes,
  ) {
    final scored =
        [
          for (final (order, MapEntry(key: path, value: reads))
              in readsByPath.entries.indexed)
            _closestChangeOf(path, changes, order: order, reads: reads),
        ]..sort(
          (a, b) => switch (b.depth.compareTo(a.depth)) {
            0 => switch (b.reads.compareTo(a.reads)) {
              0 => a.order.compareTo(b.order),
              final byReads => byReads,
            },
            final byDepth => byDepth,
          },
        );
    return [
      for (final use in scored) (path: use.path, sourceIndex: use.sourceIndex),
    ];
  }

  /// El cambiado con el que [path] comparte más carpetas, y cuántas.
  ({String path, int sourceIndex, int depth, int reads, int order})
  _closestChangeOf(
    String path,
    List<ThreadFileChange> changes, {
    required int order,
    required int reads,
  }) {
    final folders = p.split(p.dirname(path));
    var best = (sourceIndex: 0, depth: -1);
    for (final (index, change) in changes.indexed) {
      final other = p.split(p.dirname(change.path));
      final shared = folders.indexed
          .takeWhile(
            (entry) => entry.$1 < other.length && other[entry.$1] == entry.$2,
          )
          .length;
      if (shared > best.depth) best = (sourceIndex: index, depth: shared);
    }
    return (
      path: path,
      sourceIndex: best.sourceIndex,
      depth: best.depth,
      reads: reads,
      order: order,
    );
  }

  /// Un test del grafo y de dónde le llega la línea.
  ///
  /// Cuelga del archivo que lo usa cuyo nombre aparece en el comando o en
  /// el resultado; si ninguno aparece, uno que falla cuelga del cambiado
  /// (no se sabe por dónde llega la falla) y uno que pasa se reparte en
  /// orden entre los archivos que lo usan, para no cruzar líneas.
  ({ImpactNode node, String? sourceId, int order, int index}) _testLinkOf({
    required ThreadToolRow row,
    required int index,
    required int runCount,
    required List<ImpactNode> uses,
    required List<ImpactNode> changed,
  }) {
    final failing = row.call.status == ToolCallStatus.error;
    final node = ImpactNode(
      id: 'test:$index',
      label: _commandLabelOf(row.call.target),
      detail: row.call.resultSummary,
      kind: failing ? ImpactNodeKind.testFail : ImpactNodeKind.testPass,
    );
    final evidence = '${row.call.target}\n${row.call.resultSummary}'
        .toLowerCase();
    bool isNamedIn(ImpactNode file) {
      final stem = p.basenameWithoutExtension(file.label).toLowerCase();
      return stem.isNotEmpty && evidence.contains(stem);
    }

    final namedUse = uses.indexed.where((entry) => isNamedIn(entry.$2));
    if (namedUse.firstOrNull case (final useIndex, final use)?) {
      return (node: node, sourceId: use.id, order: useIndex, index: index);
    }
    final namedChange = changed.where(isNamedIn).firstOrNull;
    if (failing || uses.isEmpty) {
      final source = namedChange ?? changed.firstOrNull;
      return (node: node, sourceId: source?.id, order: -1, index: index);
    }
    final useIndex = index * uses.length ~/ runCount;
    return (
      node: node,
      sourceId: uses[useIndex].id,
      order: useIndex,
      index: index,
    );
  }

  /// El GO / NO-GO del último bloque `keel-outcome` de [messages] que trae
  /// veredicto. Null si ninguno lo trae.
  ///
  /// Los chequeos salen de las líneas marcadas del resumen (✓, ✗, ○); el
  /// resto del resumen queda como [StepVerdict.summary].
  StepVerdict? verdictOf({
    required Iterable<ChatMessage> messages,
    required String title,
    required String authorName,
  }) {
    for (final message in messages.toList().reversed) {
      if (message.role != ChatRole.assistant) continue;
      final report = parseKeelOutcome(message.text);
      final verdict = report?.verdict;
      if (report == null || verdict == null) continue;
      final checks = <VerdictCheck>[];
      final prose = <String>[];
      for (final line in report.summary.split('\n')) {
        final check = _checkOf(line);
        if (check == null) {
          prose.add(line);
        } else {
          checks.add(check);
        }
      }
      return StepVerdict(
        go: verdict == TurnVerdict.go,
        title: title,
        authorName: authorName,
        at: message.timestamp,
        summary: prose.join('\n').trim(),
        checks: checks,
      );
    }
    return null;
  }

  VerdictCheck? _checkOf(String line) {
    final match = _checkLine.firstMatch(line);
    final label = match?.group(4)?.trim() ?? '';
    if (match == null || label.isEmpty) return null;
    final state = switch ((match.group(1), match.group(2))) {
      (final String _, _) => VerdictCheckState.ok,
      (null, final String _) => VerdictCheckState.failed,
      (null, null) => VerdictCheckState.pending,
    };
    return VerdictCheck(label: label, state: state);
  }

  ThreadToolCategory _categoryOf(MessageToolBlock call) => switch (call) {
    MessageToolBlock(name: 'Skill') => ThreadToolCategory.skill,
    MessageToolBlock(server: final server) when server.startsWith('keel') =>
      ThreadToolCategory.keel,
    MessageToolBlock(isMcp: true) => ThreadToolCategory.mcp,
    _ => ThreadToolCategory.internal,
  };

  String _totalKeyOf(ThreadToolRow row) => switch (row.category) {
    ThreadToolCategory.internal => row.call.name,
    ThreadToolCategory.skill => switch (row.call.target) {
      '' => row.call.name,
      final skill => skill,
    },
    ThreadToolCategory.mcp => row.call.server,
    ThreadToolCategory.keel => row.call.tool,
  };

  /// El archivo que una lectura o búsqueda puntual usó, o null.
  String? _usedFileOf(MessageToolBlock call) {
    final target = call.target.trim();
    if (target.isEmpty) return null;
    return switch (call.kind) {
      AgentToolKind.read => p.normalize(target),
      AgentToolKind.grep || AgentToolKind.glob
          when p.extension(target).isNotEmpty =>
        p.normalize(target),
      _ => null,
    };
  }

  /// El comando de tests en una línea corta: sin el `cd … &&` del principio.
  String _commandLabelOf(String command) {
    final firstLine = command.split('\n').first;
    final parts = firstLine.split('&&');
    return parts.last.trim();
  }

  ThreadFileChange _changeOf(String path, String? before, String after) {
    final counts = _lineCounts.putIfAbsent((
      before,
      after,
    ), () => _countLines(before ?? '', after));
    if (_lineCounts.length > _maxCachedCounts) _lineCounts.clear();
    return ThreadFileChange(
      path: path,
      before: before,
      after: after,
      added: counts.added,
      removed: counts.removed,
    );
  }

  /// Líneas sumadas y quitadas. Con el diff exacto cuando el archivo entra
  /// en [kMaxDiffLines]; más grande, contando líneas que sobran de cada lado
  /// (no ve líneas movidas, pero no traba el hilo).
  static ({int added, int removed}) _countLines(String before, String after) {
    final diff = computeLineDiff(before, after);
    if (diff != null) {
      return (
        added: diff.where((line) => line.type == LineDiffType.added).length,
        removed: diff.where((line) => line.type == LineDiffType.removed).length,
      );
    }
    final remaining = <String, int>{};
    for (final line in before.split('\n')) {
      remaining[line] = (remaining[line] ?? 0) + 1;
    }
    var added = 0;
    for (final line in after.split('\n')) {
      final left = remaining[line] ?? 0;
      if (left > 0) {
        remaining[line] = left - 1;
      } else {
        added++;
      }
    }
    final removed = remaining.values.fold(0, (sum, left) => sum + left);
    return (added: added, removed: removed);
  }

  /// Las dos letras de un handle, del ÚLTIMO tramo (una familia de agentes
  /// comparte prefijo: `i18n-analista`, `i18n-auditor`).
  static String _initialsOf(String handle) {
    final parts = handle
        .trim()
        .toUpperCase()
        .split(RegExp(r'[^A-ZÁÉÍÓÚÑ0-9]+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final last = parts.lastOrNull ?? '';
    return switch (last.length) {
      0 => '··',
      1 => '$last·',
      _ => last.substring(0, 2),
    };
  }
}

/// El «+49 −1» de un archivo cambiado.
extension ThreadFileChangeCounts on ThreadFileChange {
  String toCountsLabel() => '+$added −$removed';
}
