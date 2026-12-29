import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_decision.dart';
import 'package:keel_core/modules/projects/service/supervised_checkout.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';
import 'package:keel_ui/src/modules/workspaces/registry.dart';
import 'package:keel_ui/src/modules/workspaces/runtime.dart';
import 'runtime_test.dart' show Memory;

void main() {
  final now = DateTime.now();
  final worker = Session(
    id: 'worker',
    title: 'test',
    createdAt: now,
    supervisedDelivery: 'merge',
  );
  test('retry one stale report, never grant a permission or retry twice', () {
    final d = SessionDecision(
      id: 'd',
      kind: SessionDecisionKind.permission,
      profileId: 'dev',
      workNodeId: 'design',
      title: 'permission',
      createdAt: now,
      detail: 'Keel rechaza Bash en este worktree. Aplicar REQ-0013',
    );
    final s = worker.copyWith(decisions: [d]);
    expect(DesktopSupervisor.needsCheckoutRetry(s), isTrue);
    expect(
      DesktopSupervisor.needsCheckoutRetry(s.copyWith(isRunning: true)),
      isFalse,
    );
    expect(
      DesktopSupervisor.needsCheckoutRetry(
        s.copyWith(
          decisions: [
            d.copyWith(
              status: SessionDecisionStatus.answered,
              answer: DesktopSupervisor.checkoutRetry,
            ),
            d,
          ],
        ),
      ),
      isFalse,
    );
    final live = SessionDecision(
      id: 't',
      kind: SessionDecisionKind.permission,
      profileId: 'dev',
      workNodeId: 'design',
      title: 'permission',
      createdAt: now,
      detail: d.detail,
      blocking: true,
      toolName: 'Bash',
    );
    expect(
      DesktopSupervisor.needsCheckoutRetry(s.copyWith(decisions: [live])),
      isFalse,
    );
  });
  test(
    'REQ-0013: permissions and MCP use the exact prepared worktree',
    () async {
      final dir = await Directory.systemTemp.createTemp('keel-workspace');
      addTearDown(() => dir.delete(recursive: true));
      final root = dir.path;
      final checkout = SupervisedCheckout('$root/app', 'worker');
      await checkout.git(root, ['init', 'origin']);
      await checkout.git('$root/origin', [
        '-c',
        'user.name=Fixture',
        '-c',
        'user.email=test@example.org',
        '-c',
        'commit.gpgsign=false',
        'commit',
        '--allow-empty',
        '-m',
        'base',
      ]);
      await checkout.git(root, ['clone', 'origin', 'app']);
      final cwd = await checkout.open(create: true);
      final p = Project(
        id: 'project',
        name: 'test',
        workingDirectory: '$root/app',
        purpose: '',
        createdAt: now,
        sessions: [worker],
      );
      final db = Memory();
      final r = Registry(db);
      addTearDown(r.dispose);
      final runtime = WorkspaceRuntime(r);
      final scoped = await SupervisedCheckout.forSession(p, 'worker');
      expect(scoped.workingDirectory, cwd);
      final setup = await runtime.prepare(
        scoped,
        'worker',
        'claude',
        'dev',
        'test',
        true,
      );
      expect(setup.blocked, isNull);
      expect(
        (await runtime.gate(p, 'worker', 'Bash', 'git status')).blocked,
        isNotNull,
      );
      for (final tool in ['Bash', 'Write', 'Edit']) {
        expect(
          (await runtime.gate(scoped, 'worker', tool, 'test')).blocked,
          isNull,
        );
      }
      Future<Json> call() =>
          runtime.invokeSession(p, 'worker', p.id, {'action': 'rules'});
      expect(await call(), contains('rules'));
      await checkout.git(cwd, ['switch', '--detach']);
      expect(await call(), contains('error'));
    },
  );
}
