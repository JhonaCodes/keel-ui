import 'dart:async';
import 'dart:io';
import 'package:path/path.dart' as path;
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat, DateFormat;
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'discovery.dart';
import 'logic_actions.dart';
import 'logic_canvas.dart';
import 'logic_playback.dart';
import 'simulation.dart';

part 'explorer_panels.dart';
part 'explorer_map.dart';

enum _Mode {
  explore('Explorar'),
  simulate('Simular'),
  live('En vivo'),
  history('Historial'),
  compare('Comparar');

  const _Mode(this.label);
  final String label;
}

class LogicExplorerScreen extends StatefulWidget {
  const LogicExplorerScreen({
    super.key,
    required this.workspaceId,
    required this.projectId,
    required this.root,
    required this.projectName,
    this.example = false,
  });
  final String workspaceId, projectId, root, projectName;
  final bool example;
  @override
  State<LogicExplorerScreen> createState() => _ExplorerState();
}

class _ExplorerState extends State<LogicExplorerScreen>
    with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  final camera = TransformationController();
  final player = LogicPlayback();
  final proposal = TextEditingController();
  final amount = TextEditingController(text: '8400');
  final parameters = TextEditingController(text: '{}');
  late final StreamSubscription<LogicIntent> intent;
  StreamSubscription<LogicTrace>? live;
  List<LogicTrace> traces = [];
  void Function(LogicTrace)? traceSelected;
  void change(VoidCallback fn) => setState(fn);
  String get projectName => widget.projectName;
  String get projectRoot => widget.root;
  Timer? polling;
  int generation = 0, traceGeneration = 0;
  LogicDiscovery get discovery => LogicDiscovery(
    workspaceId: widget.workspaceId,
    projectId: widget.projectId,
    root: widget.root,
  );
  LogicHistory? history;
  late LogicGraph graph;
  late LogicDiff diff;
  int index = 0, base = 0;
  String scope = "", selected = '', isolate = '', query = '', notice = '';
  final previous = <({String id, String scope, Matrix4 camera})>[];
  final multi = <String>{}, folded = <String>{};
  bool loading = false,
      tree = true,
      right = true,
      full = false,
      technical = false,
      preview = false,
      follow = false,
      playing = false,
      fitPending = true,
      budget = true,
      editing = false;
  double leftWidth = 220, rightWidth = 290, speed = 1;
  _Mode mode = _Mode.explore;
  Size viewport = Size.zero;
  late GraphLayout layout;
  Map<String, dynamic> inputs = {};
  LogicNode? get node =>
      graph.node(selected) ?? history!.versions[base].node(selected);
  Set<String> get changes => {
    ...diff.modified,
    ...diff.added,
    ...diff.removed,
    for (final e in [...diff.addedEdges, ...diff.removedEdges]) ...{
      e.from,
      e.to,
    },
  };
  bool get playback =>
      mode == _Mode.simulate || mode == _Mode.history || mode == _Mode.live;
  String money(num v) => '\$${NumberFormat('#,##0', 'es_CO').format(v)}';

  @override
  void initState() {
    super.initState();
    intent = logicIntents.listen(_receive);
    pulse.addStatusListener((s) {
      if (s == AnimationStatus.completed && playing) _next();
    });
    _load(example: widget.example);
    polling = Timer.periodic(const Duration(minutes: 2), (_) {
      if (!loading && history != null && !graph.example) _load(refresh: true);
    });
  }

  @override
  void didUpdateWidget(LogicExplorerScreen old) {
    super.didUpdateWidget(old);
    if (old.root != widget.root ||
        old.projectId != widget.projectId ||
        old.workspaceId != widget.workspaceId ||
        old.example != widget.example) {
      proposal.clear();
      parameters.text = '{}';
      amount.text = '8400';
      budget = true;
      _load(example: widget.example);
    }
  }

  @override
  void dispose() {
    generation++;
    traceGeneration++;
    polling?.cancel();
    live?.cancel();
    intent.cancel();
    pulse.dispose();
    camera.dispose();
    player.dispose();
    proposal.dispose();
    parameters.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> _load({bool example = false, bool refresh = false}) async {
    final ticket = ++generation;
    if (!refresh) {
      history = null;
      _pause();
      _stopTrace();
      mode = _Mode.explore;
      previous.clear();
      folded.clear();
      multi.clear();
      player.breaks.clear();
      player.reset(LogicRun());
      scope = isolate = selected = query = '';
      fitPending = true;
      editing = false;
      proposal.clear();
    }
    setState(() {
      loading = true;
      if (!refresh) notice = '';
    });
    try {
      final h = example
          ? LogicHistory.example()
          : await discovery.load(refresh: refresh);
      if (!mounted || generation != ticket) return;
      final old = history;
      if (refresh && old != null) {
        if (h.latest.revision != old.latest.revision) {
          final merged = [...old.versions];
          for (final g in h.versions) {
            if (!merged.any((v) => v.revision == g.revision)) merged.add(g);
          }
          if (merged.last.revision != h.latest.revision) merged.add(h.latest);
          history = LogicHistory(versions: merged);
          notice = 'Nueva revisión disponible';
        } else {
          history = LogicHistory(
            versions: [...old.versions.take(old.versions.length - 1), h.latest],
          );
          if (index == old.versions.length - 1) {
            graph = h.latest;
            diff = history!.compare(base, index);
          }
        }
      } else {
        history = h;
        _version(h.versions.length - 1);
      }
    } catch (_) {
      if (mounted && generation == ticket) {
        notice = 'No se pudo leer el proyecto. Revisá la ruta y los permisos.';
      }
    } finally {
      if (mounted && generation == ticket) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  void _receive(LogicIntent event) {
    if (event.workspaceId != widget.workspaceId ||
        event.projectId != widget.projectId ||
        event.root != widget.root ||
        history == null ||
        graph.example) {
      return;
    }
    if (event.id.isNotEmpty && graph.node(event.id) == null) return;
    if (event.id.isNotEmpty) _select(event.id, focus: true);
    if (event.action == 'isolate') _isolate(event.id);
    if (event.action == 'compare') _mode(_Mode.compare);
    if (event.action == 'simulate') {
      parameters.text = jsonEncode(event.inputs);
      _mode(_Mode.simulate);
    }
  }

  void _version(int v) {
    _pause();
    _stopTrace();
    index = v;
    base = math.max(v - 1, 0);
    graph = history!.versions[v];
    diff = history!.compare(base, v);
    if (node == null) {
      selected = changes.firstOrNull ?? graph.nodes.firstOrNull?.id ?? '';
    }
    notice = '';
    editing = false;
    proposal.clear();
    if (mode == _Mode.simulate) {
      _simulate();
    } else if (playback) {
      _traces();
    } else {
      player.reset(LogicRun());
    }
  }

  void _mode(_Mode next) {
    _pause();
    _stopTrace();
    setState(() {
      mode = next;
      notice = '';
      player.reset(LogicRun());
      if (mode == _Mode.simulate) {
        _simulate();
      } else if (playback) {
        _traces();
      }
    });
  }

  void _stopTrace() {
    traceGeneration++;
    live?.cancel();
    live = null;
    traces = [];
  }

  Future<void> _traces() async {
    if (graph.example) {
      notice = 'El ejemplo no recibe trazas reales';
      return;
    }
    final stamp = ++traceGeneration;
    notice = 'Sin trazas compatibles para esta revisión';
    void receive(LogicTrace trace) {
      if (stamp != traceGeneration ||
          !mounted ||
          trace.revision != graph.revision ||
          trace.steps.isEmpty) {
        return;
      }
      setState(() {
        _pause();
        final run = LogicRun();
        for (final step in trace.steps) {
          run.frames.add(step.nodeIds);
          if (step.error) run.errors.addAll(step.nodeIds);
        }
        player.reset(run);
        if (mode == _Mode.live) player.seek(player.last);
        notice = 'Traza observada · ${trace.id}';
      });
    }

    void failed(Object e) {
      if (stamp == traceGeneration && mounted) {
        setState(() {
          notice = 'No se pudo cargar la instrumentación';
        });
      }
    }

    try {
      if (mode == _Mode.live) {
        live = discovery.watchTraces(graph).listen(receive, onError: failed);
      } else {
        final t = await discovery.traces(graph);
        if (stamp != traceGeneration || !mounted) return;
        traces = t;
        traceSelected = receive;
        if (t.isNotEmpty) receive(t.first);
      }
    } catch (e) {
      failed(e);
    }
  }

  void _simulate() {
    _pause();
    notice = '';
    try {
      inputs = graph.example
          ? {'amount': int.parse(amount.text), 'hasBudget': budget}
          : Map<String, dynamic>.from(jsonDecode(parameters.text));

      player.reset(LogicRun.simulate(graph, inputs, start: selected));
      notice = player.run.warning;
    } catch (_) {
      player.reset(LogicRun());
      notice = graph.example
          ? 'Ingresá un monto entero'
          : 'Ingresá un objeto JSON válido';
    }
  }

  void _pause() {
    playing = false;
    pulse.stop();
  }

  void _seek(int step) {
    setState(() {
      _pause();
      player.seek(step);
      _follow();
    });
  }

  void _follow() {
    if (follow && player.current.isNotEmpty) {
      selected = player.current.first;
      _focus(selected);
    }
  }

  void _next() {
    setState(() {
      final more = player.advance();
      _follow();
      if (more) {
        pulse.forward(from: 0);
      } else {
        playing = false;
        pulse.forward(from: 0);
      }
    });
  }

  void _play() {
    if (playing) {
      setState(_pause);
      return;
    }
    if (player.data >= player.last) player.seek(0);
    playing = true;
    _next();
  }

  void _select(String id, {bool focus = false}) {
    setState(() {
      if (HardwareKeyboard.instance.isShiftPressed) {
        multi.add(selected);
        if (!multi.add(id)) multi.remove(id);
      } else {
        multi.clear();
      }
      if (selected != id) {
        editing = false;
        proposal.clear();
      }
      selected = id;
      right = true;
      if (focus) _focus(id);
    });
  }

  void _isolate(String id) {
    setState(() {
      previous.add((
        id: selected,
        scope: isolate,
        camera: camera.value.clone(),
      ));
      selected = isolate = id;
      folded.remove(id);
      fitPending = true;
    });
  }

  void _back() {
    if (previous.isEmpty) {
      Navigator.maybePop(context);
      return;
    }
    final p = previous.removeLast();
    setState(() {
      selected = p.id;
      isolate = p.scope;
      camera.value = p.camera;
      fitPending = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    body: SafeArea(
      child: Column(
        children: [
          _strip([
            _icon('Volver', Icons.arrow_back, _back),
            _icon(
              'Árbol',
              Icons.account_tree_outlined,
              () => setState(() {
                tree = !tree;
                full = false;
              }),
              tree && !full,
            ),
            Text(
              'Logic Explorer  /  ${widget.projectName}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (history != null && graph.example)
              const Text(
                '  /  EJEMPLO · Compras',
                style: TextStyle(color: AppColors.brass),
              ),
            if (isolate != '')
              Text('  /  ${graph.node(isolate)?.title ?? isolate}'),
            _icon(
              'Inspector',
              Icons.view_sidebar_outlined,
              () => setState(() {
                right = !right;
                full = false;
              }),
              right && !full,
            ),
            _icon(
              'Pantalla completa',
              full ? Icons.fullscreen_exit : Icons.fullscreen,
              () => setState(() {
                full = !full;
                fitPending = true;
              }),
            ),
            _icon(
              'Redescubrir',
              Icons.refresh,
              loading
                  ? null
                  : () => _load(
                      refresh: history != null && !graph.example,
                      example: history != null && graph.example,
                    ),
            ),
            TextButton(
              onPressed: () =>
                  _load(example: history == null || !graph.example),
              child: Text(
                history != null && graph.example
                    ? 'Volver al proyecto'
                    : 'Ejemplo de compras',
              ),
            ),
          ]),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (history != null) ...[
            _strip([
              for (final m in _Mode.values)
                _choice(m.label, mode == m, () => _mode(m)),
              if (mode == _Mode.simulate) ..._parameters(),
              if (mode == _Mode.history && traces.isNotEmpty) _tracePicker(),
            ]),
            _changes(),
          ],
          if (notice.isNotEmpty)
            _strip([
              const Icon(Icons.info_outline, size: 16, color: AppColors.brass),
              Text('  $notice'),
            ]),
          if (history != null)
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final showRight =
                      !full && right && node != null && c.maxWidth >= 525;
                  final showTree =
                      !full && tree && c.maxWidth >= (showRight ? 850 : 550);
                  final rw = math.min(rightWidth, c.maxWidth * .36);
                  final lw = math.min(leftWidth, c.maxWidth * .27);
                  return Row(
                    children: [
                      if (showTree) ...[
                        SizedBox(width: lw, child: _tree()),
                        _grip(true),
                      ],
                      Expanded(child: _map()),
                      if (showRight) ...[
                        _grip(false),
                        SizedBox(width: rw, child: _inspector()),
                      ],
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    ),
  );
}
