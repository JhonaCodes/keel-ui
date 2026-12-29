import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';
import 'package:keel_ui/src/integrations/assistant_mcp/assistant_mcp_server.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_core/modules/projects/model/project.dart';

class Desktop extends DesktopSupervisor {
  @override
  List<Project> get projects => [
    for (final n in ['kiwio-app', 'kiwio-api', 'kiwio-doc', 'app', 'nui-app'])
      Project(
        id: n,
        name: n,
        purpose: '',
        workingDirectory: '/test/$n',
        createdAt: DateTime(2026),
      ),
  ];
}

void main() {
  const goal =
      'la cosa es al sigueinte, neceitamos que vaya en modo supervior en todo el proeyco de kiwio desd eel api, a al app mobile y recorra punto por punto con auto merge hasta temrinar el proeycto sigueindo los workflos, solcuioanndo los rpoeblmasm siemrpe temrinar con pr.';
  test(
    'explicit noisy request delegates only matching group API then app',
    () async {
      final vm = Desktop()
        ..groups = [
          const SidebarGroupSlot(
            id: 'k',
            name: 'KIWIO',
            memberIds: ['kiwio-app', 'kiwio-api', 'kiwio-doc'],
          ),
        ];
      final chat = SupervisorChat(vm);
      expect(SupervisorChat.delegates(goal), isTrue);
      expect(SupervisorChat.requestsMerge(goal), isTrue);
      expect(chat.scope(goal).map((p) => p.name), ['kiwio-api', 'kiwio-app']);
      expect(await chat.route(goal), contains('Vincula'));
      expect(SupervisorChat.delegates('¿cómo se usa el supervisor?'), isFalse);
      expect(SupervisorChat.delegates('le dije esto: $goal'), isFalse);
      expect(SupervisorChat.requestsMerge('sin automerge'), isFalse);
    },
  );
  test('tool discoverable and available to chat', () {
    expect(keelAiTools.where((t) => t.name == 'supervisor'), hasLength(1));
    expect(kKeelAiMcpToolNames, contains('mcp__keelai-actions__supervisor'));
  });
  test('supervised policy survives restart and old runs remain local', () {
    final obj = SupervisorGoal(
      'k',
      goal,
      ['a'],
      [],
      false,
      {},
      workflows: {'a': 'flow'},
      delivery: 'merge',
    );
    final saved = obj.toJson();
    expect(SupervisorGoal.read(saved).workflows['a'], 'flow');
    expect(SupervisorGoal.read(saved).delivery, 'merge');
    saved.remove('delivery');
    saved.remove('workflows');
    expect(SupervisorGoal.read(saved).delivery, 'local');
  });
  test('wrong PR, pending review and draft cannot finish an automerge run', () {
    final pr = <String, dynamic>{
      'headRefName': 'a',
      'headRefOid': '123',
      'isCrossRepository': false,
      'url': 'https://github.com/org/repo/pull/1',
      'state': 'OPEN',
      'isDraft': true,
    };
    String? check() => DesktopSupervisor.deliveryIssue(pr, 'a', '123', true);
    expect(check(), isNotNull);
    pr['isDraft'] = false;
    pr['reviewDecision'] = 'CHANGES_REQUESTED';
    expect(check(), isNotNull);
    pr['state'] = 'MERGED';
    expect(check(), isNull);
    pr['headRefOid'] = '456';
    expect(check(), isNotNull);
  });
}
