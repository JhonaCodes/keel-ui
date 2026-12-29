/// Standalone Dart instrumentation adapter. Copy into a local integration-test
/// harness or import it directly. No Keel, Flutter, or network dependencies.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

class LogicProducer {
  LogicProducer._(this.folder, this._manifest);
  final Directory folder;
  final Map<String, dynamic> _manifest;
  late final Set<String> nodeIds = Set<String>.from(_manifest['nodes']);
  Timer? _timer;
  static Future<LogicProducer> connect(String path) async {
    final folder = Directory(path);
    final manifest = jsonDecode(
      await File('${folder.path}/manifest.json').readAsString(),
    );
    if (manifest['schema'] != 1) {
      throw const FormatException('Unsupported adapter');
    }
    final adapter = LogicProducer._(folder, manifest);
    await adapter.heartbeat();
    return adapter;
  }

  Future<void> _write(String name, Map<String, dynamic> item) async {
    final path = '${folder.path}/$name.json';
    final tmp = File('$path.$pid.${DateTime.now().microsecondsSinceEpoch}.tmp');
    await tmp.create(exclusive: true);
    try {
      await tmp.writeAsString(
        jsonEncode({
          'schema': 1,
          'scope': _manifest['scope'],
          'revision': _manifest['revision'],
          ...item,
        }),
        flush: true,
      );
      await tmp.rename(path);
    } finally {
      if (await tmp.exists()) await tmp.delete();
    }
  }

  Future<void> heartbeat() =>
      _write('heartbeat', {'time': DateTime.now().toUtc().toIso8601String()});
  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 10), (timer) async {
      try {
        await heartbeat();
      } on FileSystemException {
        timer.cancel();
      }
    });
  }

  void close() {
    _timer?.cancel();
    _timer = null;
  }

  /// Publish one real execution, with simultaneous node IDs in the same frame.
  Future<void> trace(
    String id,
    List<List<String>> frames, {
    Set<int> errors = const {},
  }) async {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(id) ||
        frames.isEmpty ||
        frames.length > 512 ||
        frames.any(
          (f) => f.isEmpty || f.length > 32 || !f.every(nodeIds.contains),
        ) ||
        errors.any((i) => i < 0 || i >= frames.length)) {
      throw ArgumentError('Invalid trace');
    }
    await heartbeat();
    await _write('trace-$id.${frames.length}', {
      'id': id,
      'steps': [
        for (var i = 0; i < frames.length; i++)
          {'sequence': i, 'nodeIds': frames[i], 'error': errors.contains(i)},
      ],
    });
  }

  /// Normalized image coordinates, origin top left. Use redacted test fixtures.
  Future<void> capture(List<int> png, Map<String, List<double>> boxes) async {
    if (png.length > 8 * 1024 * 1024 ||
        boxes.length > 512 ||
        !boxes.keys.every(nodeIds.contains) ||
        boxes.values.any(
          (b) =>
              b.length != 4 ||
              !b.every((v) => v.isFinite && v >= 0 && v <= 1) ||
              b[2] <= 0 ||
              b[3] <= 0 ||
              b[0] + b[2] > 1 ||
              b[1] + b[3] > 1,
        )) {
      throw ArgumentError('Invalid capture');
    }
    await _write('capture', {'png': base64Encode(png), 'boxes': boxes});
  }
}

/// stdin JSON allows a test runner in another language to use the same adapter.
Future<void> main(List<String> args) async {
  if (args.length != 1) throw ArgumentError('Expected one adapter directory');
  final adapter = await LogicProducer.connect(args.single);
  adapter.start();
  try {
    await for (final line
        in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
      final m = jsonDecode(line);
      switch (m['type']) {
        case 'trace':
          await adapter.trace(m['id'], [
            for (final frame in m['frames']) List<String>.from(frame),
          ], errors: Set<int>.from(m['errors'] ?? []));
        case 'capture':
          await adapter.capture(base64Decode(m['png']), {
            for (final item in (m['boxes'] as Map).entries)
              item.key: [for (final v in item.value) (v as num).toDouble()],
          });
        default:
          throw const FormatException('Expected trace or capture');
      }
    }
  } finally {
    adapter.close();
  }
}
