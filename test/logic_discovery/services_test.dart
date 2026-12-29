import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/modules/logic_explorer/discovery.dart';
import 'package:keel_ui/src/modules/logic_explorer/logic_producer.dart'
    show LogicProducer;

void main() {
  late Directory tmp, project;
  late LogicDiscovery discovery;
  late File source;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('keel_logic_services_');
    project = Directory('${tmp.path}/app')..createSync();
    discovery = LogicDiscovery(
      workspaceId: 'one',
      projectId: 'app',
      root: project.path,
      adapterRoot: Directory('${tmp.path}/private'),
    );
    source = File('${project.path}/policy.dart')
      ..writeAsStringSync(
        'void approve(){if(amount > 5000){manager();}else{chief();}}',
      );
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  test(
    'module selector has independent history and cannot escape the checkout',
    () async {
      Directory('${project.path}/nested').createSync();
      File(
        '${project.path}/nested/flow.dart',
      ).writeAsStringSync('bool high(int x){if(x>7)return true;return false;}');
      LogicDiscovery select(String folder) => LogicDiscovery(
        workspaceId: 'one',
        projectId: 'app',
        root: project.path,
        folder: folder,
      );
      final sub = await select('nested').load();
      expect(sub.latest.nodes, isNotEmpty);
      expect(sub.latest.nodes.every((n) => n.file.startsWith('nested/')), true);
      expect(sub.latest.id, isNot((await discovery.load()).latest.id));
      expect(() => select('../private'), throwsArgumentError);
      Link('${project.path}/outside').createSync(tmp.path);
      await expectLater(select('outside').load(), throwsStateError);
    },
  );
  test(
    'local Git snapshots preserve the worktree and verify source identity',
    () async {
      String git(List<String> args) {
        final result = Process.runSync('git', [
          '-c',
          'user.email=test@example.invalid',
          '-c',
          'user.name=Fixture',
          '-c',
          'core.hooksPath=/dev/null',
          '-c',
          'commit.gpgsign=false',
          ...args,
        ], workingDirectory: project.path);
        expect(result.exitCode, 0, reason: result.stderr);
        return result.stdout;
      }

      git(['init', '-b', 'stable']);
      git(['add', 'policy.dart']);
      git(['commit', '-m', 'Initial']);
      git(['branch', 'review']);
      final before = (await discovery.load()).latest;
      source.writeAsStringSync(
        source.readAsStringSync().replaceAll('5000', '10000'),
      );
      final status = git(['status', '--porcelain']);
      final current = (await discovery.load()).latest;
      expect(await discovery.branches(), containsAll(['stable', 'review']));
      final branch = await discovery.branch('review');
      expect(branch.revision, before.revision);
      final node = branch.nodes.singleWhere(
        (n) => n.kind == LogicKind.condition,
      );
      expect(LogicDiff.between(branch, current).modified, {node.id});
      expect(await discovery.source(branch, node), contains('5000'));
      expect(await discovery.source(before, node), isNull);
      expect(await discovery.source(current, node), contains('10000'));
      expect(git(['status', '--porcelain']), status);
      expect(git(['branch', '--show-current']).trim(), 'stable');
      await expectLater(discovery.branch('--help'), throwsArgumentError);
    },
  );
  test(
    'preview does not edit source and verification compares refreshed evidence',
    () async {
      final graph = (await discovery.load()).latest;
      final n = graph.nodes.singleWhere((n) => n.kind == LogicKind.condition);
      final impact = discovery.preview(graph, n.id, 'amount>10000');
      expect(impact.graph.node(n.id)!.expression, 'amount > 10000');
      expect(impact.files, {'policy.dart'});
      expect(impact.impacted, containsAll(graph.nodes.map((n) => n.id)));
      expect(source.readAsStringSync(), contains('5000'));
      expect(
        (await discovery.verify(graph, n.id, 'amount>10000')).equivalent,
        isFalse,
      );
      source.writeAsStringSync(
        source.readAsStringSync().replaceAll('5000', '10000'),
      );
      expect(
        (await discovery.verify(graph, n.id, 'amount>10000')).equivalent,
        isTrue,
      );
      expect(
        (await discovery.verify(graph, n.id, 'change manager')).equivalent,
        isNull,
      );
    },
  );
  test(
    'local producer delivers validated traces and revision-bound hotspots',
    () async {
      final graph = (await discovery.load()).latest;
      final id = graph.nodes.first.id;
      expect(await discovery.instrumented(graph), isFalse);
      final path = await discovery.adapterPath(graph);
      final producer = await LogicProducer.connect(path);
      addTearDown(producer.close);
      expect(await discovery.instrumented(graph), isTrue);
      final event = discovery
          .watchTraces(graph)
          .first
          .timeout(const Duration(seconds: 5));
      await producer.trace('sessionA', [
        [id],
      ]);
      expect((await event).steps.single.nodeIds, [id]);
      expect((await discovery.traces(graph)).length, 1);
      await producer.trace(
        'sessionA',
        [
          [id],
          [graph.nodes.last.id],
        ],
        errors: {1},
      );
      final stream = (await discovery.traces(graph)).single;
      expect(stream.steps.length, 2);
      expect(stream.steps.last.error, isTrue);
      await expectLater(
        producer.trace('bad', [
          ['unknown'],
        ]),
        throwsArgumentError,
      );
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
      );
      await producer.capture(png, {
        id: [0, 0, 1, 1],
      });
      final image = await discovery.capture(graph);
      expect(image!.width, 1);
      expect(image.height, 1);
      expect(image.hotspots.single.nodeId, id);
      await expectLater(
        producer.capture(png, {
          id: [0, 0, 2, 1],
        }),
        throwsArgumentError,
      );
      source.writeAsStringSync(
        source.readAsStringSync().replaceAll('5000', '10000'),
      );
      final next = (await discovery.load()).latest;
      expect(await discovery.capture(next), isNull);
      expect(await discovery.instrumented(next), isFalse);
      expect(await discovery.traces(next), isEmpty);
      final other = LogicDiscovery(
        workspaceId: 'two',
        projectId: 'app',
        root: project.path,
      );
      await expectLater(other.capture(graph), throwsArgumentError);
    },
  );
  test(
    'large map reuses fragments, indexes stable IDs and detects one change',
    () async {
      for (var i = 0; i < 300; i++) {
        File('${project.path}/rule_$i.dart').writeAsStringSync(
          'void approve$i(){if(amount>$i){manager();}else{chief();}}',
        );
      }
      final time = Stopwatch()..start();
      final baseline = (await discovery.load()).latest;
      final cold = time.elapsedMilliseconds;
      expect(baseline.nodes.length, 1204);
      expect(baseline.partial, isFalse);
      time.reset();
      final loaded = (await discovery.load(refresh: true)).latest;
      final warm = time.elapsedMilliseconds;
      expect(loaded.revision, baseline.revision);
      time.reset();
      var found = 0;
      for (var i = 0; i < 100; i++) {
        for (final n in loaded.nodes) {
          if (loaded.node(n.id) != null) found++;
        }
      }
      expect(found, 120400);
      final lookup = time.elapsedMilliseconds;
      source.writeAsStringSync(
        source.readAsStringSync().replaceAll('5000', '10000'),
      );
      final next = await discovery.load();
      expect(next.compare(0, 1).modified.length, 1);
      // ignore: avoid_print
      print(
        'Logic map 1204 nodes / cold ${cold}ms / incremental ${warm}ms / 120400 lookups ${lookup}ms',
      );
    },
  );
}
