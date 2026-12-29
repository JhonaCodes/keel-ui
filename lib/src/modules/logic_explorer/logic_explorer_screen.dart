import 'dart:async';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import '../workspaces/runtime.dart';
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
part 'explorer_evidence.dart';
part 'explorer_proposal.dart';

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
    this.folder = '',
  });
  final String workspaceId, projectId, root, projectName, folder;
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
  ({String revision, LogicRun run})? lastSimulation;
  void Function(LogicTrace)? traceSelected;
  void change(VoidCallback fn) => setState(fn);
  String get projectName => widget.projectName;
  String get projectRoot => widget.root;
  String get projectKey => widget.projectId;
  String get spaceKey => widget.workspaceId;
  Timer? watch, heartbeat;
  _Request? pending;
  LogicImpact? verification;
  int sendStamp = 0, gitStamp = 0, captureStamp = 0;
  bool sending = false, verifying = false, gitBusy = false, connected = false;
  LogicGraph? gitBase;
  LogicGraph get baseline => gitBase ?? history!.versions[base];
  String gitFrom = '', gitTo = '', adapter = '';
  LogicCapture? capture;
  List<String> branches = [];
  Timer? polling;
  int generation = 0, traceGeneration = 0;
  LogicDiscovery get discovery => LogicDiscovery(
    workspaceId: widget.workspaceId,
    projectId: widget.projectId,
    root: widget.root,
    folder: widget.folder,
  );
  LogicHistory? history;
  late LogicGraph graph;
  late LogicDiff diff;
  int index = 0, base = 0;
  String scope = "", selected = '', isolate = '', query = '', notice = '';
  final previous = <({String id, String scope, Matrix4 camera})>[];
  final multi = <String>{}, folded = <String>{};
  bool listView = false;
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
  LogicNode? get node => graph.node(selected) ?? baseline.node(selected);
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
    if (old.folder != widget.folder ||
        old.root != widget.root ||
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
    _remember();
    heartbeat?.cancel();
    watch?.cancel();
    gitStamp++;
    captureStamp++;
    sendStamp++;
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
      _remember();
      _closeGit();
      captureStamp++;
      capture = null;
      sendStamp++;
      sending = false;
      watch?.cancel();
      pending = null;
      verification = null;
      verifying = false;
      inputs = {};
      lastSimulation = null;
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
          if (mode == _Mode.live) {
            _stopTrace();
            _pause();
          }
          notice = 'Nueva revisión disponible';
        } else {
          history = LogicHistory(
            versions: [...old.versions.take(old.versions.length - 1), h.latest],
          );
          if (gitBase == null && index == old.versions.length - 1) {
            graph = h.latest;
            diff = history!.compare(base, index);
          }
        }
      } else {
        history = h;
        _version(h.versions.length - 1);
        await _restore(ticket);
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
        (event.inputs['folder'] ?? '') != widget.folder ||
        history == null ||
        graph.example) {
      return;
    }
    if (event.revision != graph.revision) {
      setState(() {
        notice =
            'La conversación consulta otra revisión. Volvé al mapa vigente para enfocar su selección.';
      });
      return;
    }
    if (event.id.isNotEmpty && graph.node(event.id) == null) return;
    if (event.id.isNotEmpty) _select(event.id, focus: true);
    if (event.action == 'isolate') _isolate(event.id);
    if (event.action == 'compare') {
      _mode(_Mode.compare);
      final a = event.inputs['leftRef'], b = event.inputs['rightRef'];
      if (a != null || b != null) _compareGit(a ?? '', b ?? '');
    }
    if (event.action == 'simulate') {
      parameters.text = jsonEncode(event.inputs);
      _mode(_Mode.simulate);
    }
  }

  void _version(int v) {
    _pause();
    _stopTrace();
    _closeGit();
    captureStamp++;
    capture = null;
    index = v;
    base = math.max(v - 1, 0);
    graph = history!.versions[v];
    diff = history!.compare(base, v);
    if (preview) _getCapture();
    if (mode == _Mode.compare) _refs();
    if (node == null) {
      selected = changes.firstOrNull ?? graph.nodes.firstOrNull?.id ?? '';
    }
    notice = '';
    editing = false;
    proposal.clear();
    player.reset(LogicRun());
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
      if (mode == _Mode.compare) {
        mode = _Mode.explore;
        _version(index);
      }
      mode = next;
      if (next == _Mode.compare) _refs();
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
    heartbeat?.cancel();
    live?.cancel();
    live = null;
    traces = [];
    connected = false;
    adapter = "";
  }

  Future<void> _traces() async {
    if (mode == _Mode.history && lastSimulation?.revision == graph.revision) {
      player.reset(lastSimulation!.run);
      notice = 'Simulación local guardada';
    }
    if (graph.example) {
      if (player.run.frames.isEmpty) {
        notice = 'El ejemplo no recibe trazas reales';
      }
      return;
    }
    final stamp = ++traceGeneration;
    if (player.run.frames.isEmpty) {
      notice = 'Sin trazas compatibles para esta revisión';
    }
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
          final parents = run.frames.lastOrNull;
          if (parents != null) {
            for (final e in graph.edges) {
              if (parents.contains(e.from) &&
                  step.nodeIds.contains(e.to) &&
                  [
                    LogicEvidence.code,
                    LogicEvidence.observed,
                  ].contains(e.evidence)) {
                run.taken.add(e.key);
              }
            }
          }
          run.frames.add(step.nodeIds);
          if (step.error) run.errors.addAll(step.nodeIds);
        }
        player.reset(run);
        if (mode == _Mode.live) {
          player.seek(player.last);
          connected = true;
          _getCapture();
        }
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
        if (index != history!.versions.length - 1) {
          notice = 'En vivo requiere la revisión vigente';
          return;
        }

        live = discovery.watchTraces(graph).listen((event) async {
          if (!mounted || stamp != traceGeneration) return;
          final verified = await discovery
              .instrumented(graph)
              .catchError((_) => false);
          if (verified) receive(event);
        }, onError: failed);
        heartbeat = Timer.periodic(const Duration(seconds: 5), (_) async {
          if (stamp != traceGeneration || !mounted) return;
          final now = await discovery
              .instrumented(graph)
              .catchError((_) => false);
          if (stamp != traceGeneration || !mounted) return;
          if (now != connected) {
            setState(() {
              connected = now;
              notice = now
                  ? 'Instrumentación verificada · esperando eventos'
                  : 'Productor desconectado · última traza en pausa';
              if (!now) _pause();
            });
          }
          if (now && preview) _getCapture();
        });
        final ready = await discovery.instrumented(graph);
        if (!mounted || stamp != traceGeneration || connected) return;
        setState(() {
          connected = ready;
          notice = ready
              ? 'Instrumentación verificada · esperando eventos'
              : 'Sin instrumentación compatible. Vinculá el productor local para esta revisión.';
        });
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
      if (player.run.frames.isNotEmpty) {
        lastSimulation = (revision: graph.revision, run: player.run);
      }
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
      if (selected != player.current.first) {
        editing = false;
        proposal.clear();
      }
      selected = player.current.first;
      _focus(selected);
    }
  }

  void _next() {
    setState(() {
      final more = player.advance();
      _follow();
      playing = more;
      if (more) pulse.forward(from: 0);
    });
  }

  void _play() {
    if (playing) {
      setState(_pause);
      return;
    }
    if (player.last == 0) return;
    if (player.data >= player.last) player.seek(0);
    setState(() {
      playing = true;
      pulse.forward(from: 0);
    });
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
      if (selected != id) {
        editing = false;
        proposal.clear();
      }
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
      editing = false;
      proposal.clear();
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
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyL, alt: true): () =>
              setState(() {
                listView = !listView;
              }),
          if (history != null) ...{
            const SingleActivator(LogicalKeyboardKey.digit0, alt: true): () =>
                setState(() {
                  listView = false;
                  fitPending = true;
                }),
            if (playback && player.run.frames.isNotEmpty) ...{
              const SingleActivator(LogicalKeyboardKey.space, alt: true): _play,
              const SingleActivator(
                LogicalKeyboardKey.arrowLeft,
                alt: true,
              ): () =>
                  _seek(player.data - 1),
              const SingleActivator(
                LogicalKeyboardKey.arrowRight,
                alt: true,
              ): () =>
                  _seek(player.data + 1),
            },
          },
        },
        child: Focus(
          autofocus: true,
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
                  'Lista de reglas · Alt+L',
                  Icons.view_list_outlined,
                  () => setState(() {
                    listView = !listView;
                  }),
                  listView,
                ),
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
                if (!widget.example)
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
                  if (mode == _Mode.compare) ..._gitControls(),
                  if (mode == _Mode.live) ..._liveControls(),
                  if (mode == _Mode.simulate) ..._parameters(),
                  if (mode == _Mode.history && traces.isNotEmpty)
                    _tracePicker(),
                  if (mode == _Mode.history &&
                      lastSimulation?.revision == graph.revision)
                    TextButton(
                      onPressed: () => setState(() {
                        _pause();
                        player.reset(lastSimulation!.run);
                        notice = 'Simulación local guardada';
                      }),
                      child: const Text('Última simulación'),
                    ),
                ]),
                _changes(),
                if (pending != null) _status(),
              ],
              if (notice.isNotEmpty)
                _strip([
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.brass,
                  ),
                  Text('  $notice'),
                ]),
              if (history != null)
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final showRight =
                          !full && right && node != null && c.maxWidth >= 525;
                      final showTree =
                          !full &&
                          tree &&
                          c.maxWidth >= (showRight ? 850 : 550);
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
      ),
    ),
  );
}
