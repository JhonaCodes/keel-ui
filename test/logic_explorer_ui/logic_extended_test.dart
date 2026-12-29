import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/modules/logic_explorer/graph.dart';
import 'package:keel_ui/src/modules/logic_explorer/logic_actions.dart';
import 'package:keel_ui/src/modules/logic_explorer/simulation.dart';

void main() {
  test('Convergence waits for both parallel lanes including slower branch', () {
    final g = LogicGraph(
      id: 'g',
      title: 'graph',
      revision: 'one',
      nodes: [
        for (final s in ['start', 'fast', 'slow', 'later', 'join', 'result'])
          LogicNode(
            id: s,
            title: s,
            kind: s == 'start' ? LogicKind.parallel : LogicKind.action,
          ),
      ],
      edges: [
        for (final pair in [
          ('start', 'fast'),
          ('start', 'slow'),
          ('fast', 'join'),
          ('slow', 'later'),
          ('later', 'join'),
          ('join', 'result'),
        ])
          LogicEdge(from: pair.$1, to: pair.$2, evidence: LogicEvidence.code),
      ],
    );
    expect(LogicRun.simulate(g, {}).frames, [
      ['start'],
      ['fast', 'slow'],
      ['later'],
      ['join'],
      ['result'],
    ]);
  });
  test(
    'MCP compare and explain read local Git without editing the checkout',
    () async {
      final folder = Directory.systemTemp.createTempSync('logic_actions_');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/rule.dart');
      String git(List<String> args) {
        final r = Process.runSync('git', [
          '-c',
          'user.email=test@example.invalid',
          '-c',
          'user.name=test',
          '-c',
          'commit.gpgsign=false',
          '-c',
          'core.hooksPath=/dev/null',
          ...args,
        ], workingDirectory: folder.path);
        expect(r.exitCode, 0, reason: r.stderr);
        return r.stdout;
      }

      file.writeAsStringSync(
        'void approve(){if(amount > 5000){manager();}else{chief();}}',
      );
      git(['init', '-b', 'stable']);
      git(['add', 'rule.dart']);
      git(['commit', '-m', 'fixture']);
      file.writeAsStringSync(
        file.readAsStringSync().replaceAll('5000', '10000'),
      );
      final status = git(['status', '--porcelain']);
      final compare = jsonDecode(
        await queryLogic(
          workspaceId: 'w',
          projectId: 'p',
          root: folder.path,
          action: 'compare',
          focus: '',
          inputs: {'leftRef': 'stable'},
        ),
      );
      final id = compare['changes']['modified'].single;
      final explain = jsonDecode(
        await queryLogic(
          workspaceId: 'w',
          projectId: 'p',
          root: folder.path,
          action: 'explain',
          focus: id,
          inputs: {'amount': 8400},
        ),
      );
      expect(explain['decision'], false);
      expect(explain['evidence'], 'code');
      expect(explain['affected'], isNotEmpty);
      expect(git(['status', '--porcelain']), status);
    },
  );
}
