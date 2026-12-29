import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/modules/logic_explorer/discovery.dart';

void main() {
  late Directory root;
  late LogicDiscovery discovery;
  late File source;
  setUp(() {
    root = Directory.systemTemp.createTempSync('keel_logic');
    discovery = LogicDiscovery(
      workspaceId: 'a',
      projectId: 'pos',
      root: root.path,
    );
    source = File('${root.path}/rule.dart')
      ..writeAsStringSync('''
class Compra {
  Widget build() => Button(onPressed: approve);
  void approve() {
    if (amount > 5000) { manager(); } else { chief(); }
  }
}
''');
  });
  tearDown(() => root.deleteSync(recursive: true));
  test('demo changes are independent of the execution player', () {
    final h = LogicHistory.example();
    expect(h.latest.example, isTrue);
    expect(h.compare(1, 2).modified, {'limit'});
    expect(h.versions[1].node('limit')!.expression, 'amount > 5000');
    expect(h.latest.node('limit')!.expression, 'amount > 10000');
    expect(h.latest.edges.where((e) => e.from == 'notify').length, 2);
    expect(
      h.latest.nodes.every((n) => n.evidence == LogicEvidence.example),
      isTrue,
    );
  });
  test(
    'scoped incremental changes preserve IDs and suppress formatting and test edits',
    () async {
      final first = (await discovery.load()).latest;
      final condition = first.nodes.singleWhere(
        (n) => n.kind == LogicKind.condition,
      );
      expect(condition.expression, 'amount > 5000');
      expect(
        first.edges.where((e) => e.from == condition.id).map((e) => e.label),
        ['Sí', 'No'],
      );
      expect(
        first.edges.any(
          (e) =>
              e.evidence == LogicEvidence.inferred &&
              first.node(e.to)!.title == 'approve',
        ),
        isTrue,
      );
      File(
        '${root.path}/rule_test.dart',
      ).writeAsStringSync('void main(){ approve(); }');
      source.writeAsStringSync(
        '// comment\n${source.readAsStringSync().replaceAll("amount > 5000", "amount>5000")}',
      );
      final formatted = await discovery.load();
      expect(formatted.versions.length, 1);
      expect(formatted.latest.revision, first.revision);
      expect(formatted.latest.node(condition.id)!.line, condition.line! + 1);
      expect(formatted.latest.node(condition.id)!.tests, ['rule_test.dart']);
      source.writeAsStringSync(
        source.readAsStringSync().replaceAll('5000', '10000'),
      );
      final second = await discovery.load();
      expect(second.compare(0, 1).modified, {condition.id});
      expect(second.latest.node(condition.id)!.expression, 'amount > 10000');
      expect((await discovery.load(refresh: true)).versions.length, 2);
      final other = await LogicDiscovery(
        workspaceId: 'b',
        projectId: 'pos',
        root: root.path,
      ).load();
      expect(other.versions.length, 1);
      expect(other.latest.id, isNot(first.id));
      expect(() => LogicDiff.between(other.latest, first), throwsArgumentError);
      expect(jsonDecode(await discovery.query('10000'))['hits'], hasLength(1));
    },
  );
  test('does not import external files or quoted payloads', () async {
    final external = Directory.systemTemp.createTempSync('keel_unrelated');
    addTearDown(() => external.deleteSync(recursive: true));
    final file = File('${external.path}/other.dart')
      ..writeAsStringSync('bool other(int x)=>x>100;');
    Link('${root.path}/link.dart').createSync(file.path);
    source.writeAsStringSync(
      "void gate(){if(token == 'private-value') throw Error();}",
    );
    final g = (await discovery.load()).latest;
    expect(g.filesScanned, 1);
    expect(jsonEncode(g.toJson()), isNot(contains('private-value')));
    expect(g.nodes.any((n) => n.kind == LogicKind.error), isTrue);
    expect(g.nodes.any((n) => n.title == 'other'), isFalse);
  });
  test('live traces require known nodes and same scope and revision', () async {
    final g = (await discovery.load()).latest;
    LogicTrace trace(String node) => LogicTrace(
      id: 'test',
      revision: g.revision,
      steps: [
        LogicTraceStep(nodeIds: [node], sequence: 1),
      ],
    );
    final future = discovery.watchTraces(g).first;
    await discovery.recordTrace(g, trace(g.nodes.first.id));
    expect((await future).id, 'test');
    expect((await discovery.traces(g)).single.steps.single.nodeIds, [
      g.nodes.first.id,
    ]);
    await expectLater(
      discovery.recordTrace(g, trace('unknown')),
      throwsArgumentError,
    );
    await expectLater(
      LogicDiscovery(
        workspaceId: 'b',
        projectId: 'pos',
        root: root.path,
      ).traces(g),
      throwsArgumentError,
    );
    source.writeAsStringSync(
      source.readAsStringSync().replaceAll('5000', '6000'),
    );
    final latest = (await discovery.load()).latest;
    expect(await discovery.traces(latest), isEmpty);
    await expectLater(
      discovery.recordTrace(g, trace(g.nodes.first.id)),
      throwsArgumentError,
    );
  });

  test(
    'guard exits, branch outcome edits and transient parse errors',
    () async {
      source.writeAsStringSync(
        'void send(){ if (noFunds) return; manager(); }',
      );
      final graph = (await discovery.load()).latest;
      final node = graph.nodes.singleWhere(
        (n) => n.kind == LogicKind.condition,
      );
      final next = graph.edges.singleWhere(
        (e) => e.from == node.id && e.label == 'No',
      );
      expect(graph.node(next.to)!.title, 'manager');
      source.writeAsStringSync('void send(){ if (noFunds) return; ');
      final partial = await discovery.load(refresh: true);
      expect(partial.latest.partial, isTrue);
      expect(partial.versions.length, 1);
      expect(partial.latest.node(next.to)!.title, 'manager');
      source.writeAsStringSync('void send(){ if (noFunds) return; chief(); }');
      final changed = await discovery.load(refresh: true);
      expect(changed.latest.partial, isFalse);
      expect(changed.compare(0, 1).modified, {next.to});
      expect(changed.latest.node(next.to)!.title, 'chief');
    },
  );

  test(
    'TS and Rust guards exclude comments and have only inferred evidence',
    () async {
      File('${root.path}/approval.tsx').writeAsStringSync('''
      // if(amount > 17) return;
      const title = "if (amount > 100)";
      if (amount > 5001) submit();
    ''');
      File('${root.path}/price.rs').writeAsStringSync('''
      /* if discount > 300 { } */
      if discount >= 250 { process(); }
    ''');
      final g = (await discovery.load()).latest;
      final guards = g.nodes.where((n) => !n.file.endsWith('.dart'));
      expect(guards.map((n) => n.expression), [
        'amount > 5001',
        'discount >= 250',
      ]);
      expect(guards.every((n) => n.evidence == LogicEvidence.inferred), isTrue);
      expect(g.partial, isTrue);
    },
  );
}
