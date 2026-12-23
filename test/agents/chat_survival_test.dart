import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/integrations/llm/src/cli_run_folder.dart';
import 'package:path/path.dart' as p;

/// A `claude` that takes about a second to answer. The one of a chat stays
/// for the next message, as the real one does; the one of a step exits.
const _fakeClaude = r'''
#!/usr/bin/env python3
import json, os, sys, time
log = os.environ["HOST_DATA"]
def note(name, text):
    with open(os.path.join(log, name), "a") as file:
        file.write(text + "\n")
def say(event):
    print(json.dumps(dict(event, session_id="fake-session")), flush=True)
def text(piece):
    say({"type": "assistant", "message": {"id": "m%d" % time.time_ns(), "model": "fake",
         "content": [{"type": "text", "text": piece}]}})
note("launches", str(os.getpid()))
turn = len(open(os.path.join(log, "launches")).readlines())
for line in sys.stdin:
    note("messages", line.strip())
    say({"type": "system", "subtype": "init"})
    for part in range(1, 6):
        time.sleep(float(os.environ.get("FAKE_PAUSE", "0.2")))
        text("[t%d-p%d]" % (turn, part))
    text("\n```keel-outcome\nstatus: done\nsummary: closed\n```")
    say({"type": "result", "subtype": "success", "is_error": False, "duration_ms": 1000,
         "total_cost_usd": 0.01, "result": "done",
         "usage": {"input_tokens": 10, "output_tokens": 5}})
    note("results", str(turn))
    if "FAKE_STAYS" not in os.environ:
        break
''';

void main() {
  late Directory build;
  late String host;
  late Directory data;

  setUpAll(() async {
    build = await Directory.systemTemp.createTemp('keel_survival_build_');
    host = await _compileHost(build);
  });

  tearDownAll(() => build.delete(recursive: true));

  setUp(() async {
    data = await Directory.systemTemp.createTemp('keel_survival_test_');
    await Directory(p.join(data.path, 'bin')).create();
    final claude = File(p.join(data.path, 'bin', 'claude'));
    await claude.writeAsString(_fakeClaude.trimLeft());
    await Process.run('chmod', ['755', claude.path]);
    // The runner takes the PATH of the login shell.
    await File(
      p.join(data.path, '.profile'),
    ).writeAsString('export PATH="${data.path}/bin:\$PATH"\n');
  });

  Future<List<CliRunFolder>> leftFolders() =>
      CliRunFolder.all(p.join(data.path, 'survival', 'runs'));

  tearDown(() async {
    // Only what this test started: it is found through its own folders.
    for (final folder in await leftFolders()) {
      await folder.stop();
    }
    await data.delete(recursive: true);
  });

  var launches = 0;
  Future<_Launch> launch(
    String mode, {
    String? quitAt,
    Map<String, String> environment = const {},
  }) => _Launch.start(
    host,
    File(p.join(data.path, 'launch-${launches++}.jsonl')),
    {
      'HOME': data.path,
      'SHELL': '/bin/sh',
      'HOST_DATA': data.path,
      'HOST_MODE': mode,
      'HOST_QUIT_AT': ?quitAt,
      ...environment,
    },
  );

  Future<List<String>> logged(String name) async {
    final file = File(p.join(data.path, name));
    return await file.exists() ? file.readAsLines() : const [];
  }

  /// The CLIs this test started that are still there.
  Future<List<String>> alive() async => [
    for (final pid in await logged('launches'))
      if ((await Process.run('/bin/kill', ['-0', pid])).exitCode == 0) pid,
  ];

  Future<void> untilNoneAlive() async {
    final patience = DateTime.now().add(const Duration(seconds: 10));
    while ((await alive()).isNotEmpty && DateTime.now().isBefore(patience)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(await alive(), isEmpty);
  }

  Future<void> untilAnswered() async {
    while ((await logged('results')).isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  const whole = ['[t1-p1]', '[t1-p2]', '[t1-p3]', '[t1-p4]', '[t1-p5]'];
  List<String> pieces(String thread) => [
    for (final match in RegExp(r'\[t\d-p\d\]').allMatches(thread))
      match.group(0)!,
  ];

  for (final (mode, thread, running, isOpen, lens, stays) in [
    (
      'chat',
      'chat',
      'isChatRunning',
      'isChatOpen',
      'agent',
      const {'FAKE_STAYS': '1'},
    ),
    (
      'project',
      'session',
      'isSessionRunning',
      'isSessionOpen',
      'session',
      const <String, String>{},
    ),
  ]) {
    group('a $mode turn', () {
      test('goes on when Keel quits, and is picked up in the same place when '
          'it opens again', () async {
        // Slow enough to still be answering when the second launch opens.
        final environment = {...stays, 'FAKE_PAUSE': '1'};
        final first = await launch(
          mode,
          quitAt: '[t1-p1]',
          environment: environment,
        );
        await first.exited;
        expect(await alive(), hasLength(1));

        final second = await launch('again', environment: environment);
        await second.exited;

        expect(second.lines.first['lens'], lens);
        expect(second.lines.first[isOpen], isTrue);
        expect(second.lines.first[running], isTrue);
        expect(pieces(second.last(thread)), whole);
        expect(second.requests(thread), 1);
        expect(second.last(thread), isNot(contains('cortó')));
        expect(second.lines.last[running], isFalse);
        expect(second.lines.last['ledger'], 1);
        expect(await logged('launches'), hasLength(1));
        expect(await logged('messages'), hasLength(1));
        await untilNoneAlive();
      });

      test('that ended with Keel closed shows its answer once, however many '
          'times it opens', () async {
        final first = await launch(mode, quitAt: '[t1-p2]', environment: stays);
        await first.exited;
        await untilAnswered();

        final second = await launch('again', environment: stays);
        await second.exited;
        final third = await launch('again', environment: stays);
        await third.exited;

        for (final reopened in [second, third]) {
          expect(pieces(reopened.last(thread)), whole);
          expect(reopened.requests(thread), 1);
          expect(reopened.lines.last[running], isFalse);
          expect(reopened.lines.last['ledger'], 1);
        }
        // Once its answer is kept there is nothing left to go back to.
        expect(third.lines.first[running], isFalse);
        expect(await logged('messages'), hasLength(1));
      });

      test('stopped after being picked up leaves no process', () async {
        final environment = {...stays, 'FAKE_PAUSE': '1'};
        final first = await launch(
          mode,
          quitAt: '[t1-p1]',
          environment: environment,
        );
        await first.exited;

        final second = await launch('again-stop', environment: environment);
        await second.exited;

        expect(second.last(thread), contains('Detenido por el usuario.'));
        expect(second.lines.last[running], isFalse);
        expect(await logged('launches'), hasLength(1));
        await untilNoneAlive();
        // It was ended, it did not get to finish by itself.
        expect(await logged('results'), isEmpty);
      });
    });
  }

  Future<void> killLeft() async {
    for (final folder in await leftFolders()) {
      await folder.stop();
    }
    await untilNoneAlive();
  }

  test('a chat whose process died with Keel closed says so and stops '
      'running', () async {
    const stays = {'FAKE_STAYS': '1'};
    final first = await launch('chat', quitAt: '[t1-p2]', environment: stays);
    await first.exited;
    await killLeft();

    final second = await launch('again', environment: stays);
    await second.exited;

    expect(second.last('chat'), contains('no llegó a terminar'));
    expect(second.lines.last['isChatRunning'], isFalse);
    expect(second.requests('chat'), 1);
    // What it had said stays, and nothing was asked again on its own.
    expect(pieces(second.last('chat')), containsAll(['[t1-p1]', '[t1-p2]']));
    expect(await logged('messages'), hasLength(1));
  });

  test('a step whose process died with Keel closed runs again', () async {
    final first = await launch('project', quitAt: '[t1-p2]');
    await first.exited;
    await killLeft();

    final second = await launch('again');
    await second.exited;

    expect(second.lines.last['nodes'], {'build': startsWith('done')});
    expect(second.lines.last['isSessionRunning'], isFalse);
    expect(await logged('launches'), hasLength(2));
  });

  test('quitting with nothing running leaves no process', () async {
    final only = await launch(
      'idle-chat',
      quitAt: 'idle-process',
      environment: const {'FAKE_STAYS': '1'},
    );
    await only.exited;

    // The chat had its process, and it was asked nothing.
    expect(await logged('launches'), hasLength(1));
    expect(await logged('messages'), isEmpty);
    await untilNoneAlive();
  });

  test('a CLI that cannot go on without Keel is ended with it', () async {
    final only = await launch('other-cli');
    await only.exited;

    expect(await logged('launches'), hasLength(1));
    await untilNoneAlive();
  });
}

/// The engine `flutter test` runs this file on: a launch of Keel runs on it
/// too, without a second `flutter` that would share the `build` folder.
final _engine = Platform.resolvedExecutable;

Future<String> _compileHost(Directory build) async {
  final cache = p.normalize(p.join(p.dirname(_engine), '..', '..', '..'));
  final dart = p.join(cache, 'dart-sdk', 'bin');
  final host = p.join(build.path, 'host.dill');
  final compiled = await Process.run(p.join(dart, 'dartaotruntime'), [
    p.join(dart, 'snapshots', 'frontend_server_aot.dart.snapshot'),
    '--sdk-root',
    '${p.join(cache, 'artifacts', 'engine', 'common', 'flutter_patched_sdk')}/',
    '--target=flutter',
    '--packages',
    p.absolute('.dart_tool', 'package_config.json'),
    '--output-dill',
    host,
    p.absolute('test', 'agents', 'support', 'chat_survival_host.dart'),
  ]);
  expect(compiled.exitCode, 0, reason: '${compiled.stdout}${compiled.stderr}');
  return host;
}

/// One launch of Keel, in a process of its own.
class _Launch {
  _Launch._(this._process, this._log);

  static Future<_Launch> start(
    String host,
    File log,
    Map<String, String> environment,
  ) async {
    final process = await Process.start(
      _engine,
      [
        '--disable-vm-service',
        '--enable-software-rendering',
        '--non-interactive',
        '--packages=${p.absolute('.dart_tool', 'package_config.json')}',
        host,
      ],
      environment: {...environment, 'LAUNCH_LOG': log.path},
    );
    process.stdout.transform(utf8.decoder).listen(printOnFailure);
    process.stderr.transform(utf8.decoder).listen(printOnFailure);
    // One that never got to quit does not outlive a test that failed.
    addTearDown(process.kill);
    return _Launch._(process, log);
  }

  final Process _process;
  final File _log;

  late final List<Map<String, dynamic>> lines = [
    for (final line in _log.readAsLinesSync())
      jsonDecode(line) as Map<String, dynamic>,
  ];

  /// It quit by itself, once it had nothing else to do.
  Future<void> get exited async {
    expect(await _process.exitCode, 0);
    expect(lines.last['moment'], 'quitting');
  }

  /// What [thread] says at the end, all of it together.
  String last(String thread) => [
    for (final message in lines.last[thread] as List)
      if ((message as Map)['role'] != 'user') message['text'],
  ].join('\n');

  int requests(String thread) => [
    for (final message in lines.last[thread] as List)
      if ((message as Map)['role'] == 'user') message,
  ].length;
}
