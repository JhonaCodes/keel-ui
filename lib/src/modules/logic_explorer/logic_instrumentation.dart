part of 'discovery.dart';

class LogicCapture {
  const LogicCapture(this.png, this.width, this.height, this.hotspots);
  final Uint8List png;
  final int width, height;
  final List<LogicHotspot> hotspots;
}

class LogicHotspot {
  const LogicHotspot(this.nodeId, this.x, this.y, this.width, this.height);
  final String nodeId;
  final double x, y, width, height;
}

extension LogicInstrumentation on LogicDiscovery {
  Directory _inbox(LogicGraph graph) {
    _traceKey(graph);
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(graph.revision)) {
      throw ArgumentError('Invalid graph revision');
    }
    final home =
        Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
    if (home == null && adapterRoot == null) {
      throw StateError('No private user directory');
    }
    return Directory(
      p.join(
        adapterRoot?.path ?? p.join(home!, '.keel', 'logic-adapters'),
        _scope,
        graph.revision,
      ),
    );
  }

  Future<String> adapterPath(LogicGraph graph) async {
    final folder = _inbox(graph);
    final cache = await _get(_key);
    if (cache?['versions']?.last['revision'] != graph.revision ||
        graph.commit.isNotEmpty) {
      throw StateError('Current snapshot required');
    }
    await folder.create(recursive: true);
    if (!Platform.isWindows) {
      final result = await Process.run('chmod', ['700', folder.path]);
      if (result.exitCode != 0) {
        throw StateError('Unable to secure adapter directory');
      }
    }
    final file = File(p.join(folder.path, 'manifest.json'));
    final tmp = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await tmp.create(exclusive: true);
    await tmp.writeAsString(
      jsonEncode({
        'schema': 1,
        'scope': _scope,
        'revision': graph.revision,
        'nodes': [for (final n in graph.nodes) n.id],
      }),
      flush: true,
    );
    await tmp.rename(file.path);
    return folder.path;
  }

  Future<Map<String, dynamic>?> _packet(
    LogicGraph g,
    String name,
    int max,
  ) async {
    final folder = _inbox(g);
    final f = File(p.join(folder.path, name));
    if (await FileSystemEntity.type(f.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await f.length() > max) {
      return null;
    }
    final data = jsonDecode(await f.readAsString());
    if (data is! Map<String, dynamic> ||
        data['schema'] != 1 ||
        data['scope'] != _scope ||
        data['revision'] != g.revision) {
      return null;
    }
    return data;
  }

  Future<bool> instrumented(LogicGraph graph) async {
    if (graph.example || graph.commit.isNotEmpty) return false;
    try {
      final msg = await _packet(graph, 'heartbeat.json', 1024);
      final time = DateTime.tryParse(msg?['time'] ?? '');
      if (time == null) return false;
      final age = DateTime.now().difference(time);
      return !age.isNegative && age < const Duration(seconds: 30);
    } on FormatException {
      return false;
    } on FileSystemException {
      return false;
    }
  }

  Future<LogicCapture?> capture(LogicGraph graph) async {
    if (graph.example || graph.commit.isNotEmpty) return null;
    final msg = await _packet(graph, 'capture.json', 12 * 1024 * 1024);
    if (msg == null) return null;
    final bytes = base64Decode(msg['png']);
    if (bytes.length < 33 ||
        bytes.length > 8 * 1024 * 1024 ||
        base64Encode(bytes.sublist(0, 8)) != 'iVBORw0KGgo=' ||
        ascii.decode(bytes.sublist(12, 16)) != 'IHDR') {
      throw const FormatException('Invalid PNG');
    }
    final header = ByteData.sublistView(bytes);
    final w = header.getUint32(16), h = header.getUint32(20);
    if (w == 0 || h == 0 || w * h > 16000000 || w > 8192 || h > 8192) {
      throw const FormatException('Invalid image dimensions');
    }
    final boxes = msg['boxes'] as Map;
    if (boxes.length > 512) throw const FormatException('Too many hotspots');
    final hotspots = <LogicHotspot>[];
    for (final entry in boxes.entries) {
      final b = [for (final v in entry.value) (v as num).toDouble()];
      if (graph.node(entry.key) == null ||
          b.length != 4 ||
          b.any((v) => !v.isFinite || v < 0 || v > 1) ||
          b[2] <= 0 ||
          b[3] <= 0 ||
          b[0] + b[2] > 1 ||
          b[1] + b[3] > 1) {
        throw const FormatException('Invalid hotspot');
      }
      hotspots.add(LogicHotspot(entry.key, b[0], b[1], b[2], b[3]));
    }
    return LogicCapture(bytes, w, h, hotspots);
  }

  Future<void> _syncAdapter(LogicGraph graph) async {
    final dir = _inbox(graph);
    if (!await dir.exists()) return;
    await _serial('${_traceKey(graph)}.adapter', () async {
      var count = 0;
      await for (final f in dir.list(followLinks: false)) {
        final name = p.basename(f.path);
        if (f is! File ||
            !RegExp(
              r'^trace-[a-zA-Z0-9_-]{1,80}\.\d{1,3}\.json$',
            ).hasMatch(name)) {
          continue;
        }
        if (++count > 32) break;
        if (count == 1) {
          final cache = await _get(_key);
          if (cache?['versions']?.last['revision'] != graph.revision) return;
        }
        try {
          final msg = await _packet(graph, name, 8 * 1024 * 1024);
          if (msg == null ||
              msg['steps'] is! List ||
              name != 'trace-${msg['id']}.${msg['steps'].length}.json') {
            continue;
          }
          final trace = LogicTrace.fromJson(msg);
          final prior = await _get(_traceKey(graph));
          if (!(prior?['items'] ?? []).any(
            (item) =>
                item['revision'] == trace.revision &&
                item['id'] == trace.id &&
                item['steps'].length >= trace.steps.length,
          )) {
            await recordTrace(graph, trace);
          }
          await f.delete();
        } on FormatException {
          continue;
        } on TypeError {
          continue;
        } on ArgumentError {
          continue;
        } on FileSystemException {
          continue;
        }
      }
    });
  }

  Stream<LogicTrace> _observe(LogicGraph graph, String key) {
    late StreamController<LogicTrace> controller;
    StreamSubscription<(String, LogicTrace)>? sub;
    Timer? timer;
    var busy = false;
    Future<void> poll() async {
      if (busy) return;
      busy = true;
      try {
        await _syncAdapter(graph);
      } catch (e) {
        if (controller.hasListener) controller.addError(e);
      } finally {
        busy = false;
      }
    }

    controller = StreamController<LogicTrace>(
      onListen: () {
        sub = LogicDiscovery._events.stream.listen((item) {
          if (item.$1 == key && item.$2.revision == graph.revision) {
            controller.add(item.$2);
          }
        });
        timer = Timer.periodic(const Duration(seconds: 1), (_) => poll());
        unawaited(poll());
      },
      onCancel: () async {
        timer?.cancel();
        await sub?.cancel();
      },
    );
    return controller.stream;
  }
}
