import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/integrations/roadmap/roadmap_reading.dart';
import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_core/modules/automode/service/ticket_reader.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/projects/service/projects_store.dart';
import 'package:keel_ui/src/modules/automode/viewmodel/automode_viewmodel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late _MemoryStore store;

  void task(String path) => File('${folder.path}/TASKS/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '---\nestado: libre\ntitulo: Tarea $path\n---\n\n'
      '# Tarea $path\n\n## Qué hay que hacer\n\nCuerpo completo de $path.\n',
    );

  RoadmapState stateOf(String path) =>
      readRoadmap(folder.path).firstWhere((entry) => entry.path == path).state;

  Future<void> seed(AutomodeWatcher watcher, {String workflow = ''}) async {
    await store.put('automode_watcher_${watcher.id}', watcher.toJson());
    await store.put('automode_settings', {'maxParallel': 2});
    await store.put('desktop_automode_rule_${watcher.id}', {
      'workflow': workflow,
    });
  }

  setUp(() async {
    store = _MemoryStore();
    KeelStore.instance = store;
    folder = Directory.systemTemp.createTempSync('automode_tasks_ui_');
    final projects = ProjectsStore.instance;
    await projects.ready;
    projects.updateState(
      projects.data.copyWith(
        projects: [
          Project(
            id: 'p1',
            name: 'Demo',
            purpose: '',
            workingDirectory: folder.path,
            createdAt: DateTime.now(),
          ),
        ],
      ),
    );
  });

  tearDown(() => folder.deleteSync(recursive: true));

  test(
    'with max 2 in parallel, two tasks start (marked en-curso, request without the PR rule) and the third waits its turn',
    () async {
      task('01-base/01-capa.md');
      task('01-base/02-modelo.md');
      task('02-ui/01-lista.md');
      await seed(
        const AutomodeWatcher(
          id: 'w',
          source: TicketSource.tasks,
          keelProjectId: 'p1',
          autoStart: true,
        ),
        workflow: 'keel-rapido',
      );

      final vm = _Automode();
      await vm.loaded;
      await pumpEventQueue(times: 200);

      AutomodeTicket ticket(String key) =>
          vm.data.tickets.firstWhere((entry) => entry.key == key);
      expect(ticket('01-base/01-capa.md').status, AutomodeTicketStatus.started);
      expect(
        ticket('01-base/02-modelo.md').status,
        AutomodeTicketStatus.started,
      );
      expect(ticket('02-ui/01-lista.md').status, AutomodeTicketStatus.queued);
      expect(stateOf('01-base/01-capa.md'), RoadmapState.enCurso);
      expect(stateOf('01-base/02-modelo.md'), RoadmapState.enCurso);
      expect(stateOf('02-ui/01-lista.md'), RoadmapState.libre);

      expect(vm.requests, hasLength(2));
      final request = vm.requests.first;
      expect(
        request,
        contains('«01-base/01-capa.md — Tarea 01-base/01-capa.md»'),
      );
      expect(request, contains('open_project_session'));
      expect(request, contains('Workflow: keel-rapido.'));
      expect(request, contains('Cuerpo completo de 01-base/01-capa.md.'));
      expect(request, contains('hasta donde lo pida el workflow'));
      expect(request, isNot(contains('CodeRabbit')));
      expect(request, isNot(contains('listo para revisión')));

      // One of the two finishes: its conversation and session are over.
      final finished = ticket('01-base/01-capa.md');
      vm.updateState(
        vm.data.copyWith(
          tickets: [
            for (final entry in vm.data.tickets)
              entry.id == finished.id
                  ? entry.copyWith(
                      startedAt: DateTime.now().subtract(
                        const Duration(minutes: 30),
                      ),
                    )
                  : entry,
          ],
        ),
      );
      await vm.poll();
      await pumpEventQueue(times: 200);

      expect(ticket('02-ui/01-lista.md').status, AutomodeTicketStatus.started);
      expect(stateOf('02-ui/01-lista.md'), RoadmapState.enCurso);
      expect(vm.requests, hasLength(3));
      vm.dispose();
    },
  );

  test('GitHub issues keep their PR and CodeRabbit request', () async {
    await seed(
      const AutomodeWatcher(
        id: 'gh',
        source: TicketSource.github,
        keelProjectId: 'p1',
        githubRepo: 'owner/repo',
        autoStart: true,
      ),
    );
    final vm = _Automode(
      reader: TicketReader(
        command: (exe, args, {workingDirectory}) async => (
          exitCode: 0,
          output:
              '[{"number":7,"title":"Fix login","body":"Steps","url":"https://github.com/owner/repo/issues/7","labels":[]}]',
        ),
      ),
    );
    await vm.loaded;
    await pumpEventQueue(times: 200);

    expect(vm.requests.single, contains('Resolvé el ticket #7 — Fix login'));
    expect(
      vm.requests.single,
      contains(
        'Al terminar, publicá el PR listo para revisión con la clave del ticket en el título, devolvé su enlace en el resultado para que Keel solicite la revisión a CodeRabbit.',
      ),
    );
    vm.dispose();
  });
}

/// The real ViewModel; only opening and messaging the Keel AI conversation
/// is replaced, because that would launch a CLI turn.
class _Automode extends AutomodeViewModel {
  _Automode({super.reader});

  final requests = <String>[];
  var _conversations = 0;

  @override
  Future<String?> openKeelAiConversation() async =>
      'keel-ai-${++_conversations}';

  @override
  void sendToKeelAi(String agentId, String request) => requests.add(request);
}

class _MemoryStore implements KeelStore {
  final Map<String, Map<String, dynamic>> records = {};

  @override
  Future<void> put(String key, Map<String, dynamic> data) async =>
      records[key] = data;

  @override
  Future<Map<String, dynamic>?> get(String key) async => records[key];

  @override
  Future<void> delete(String key) async => records.remove(key);

  @override
  Future<List<Map<String, dynamic>>> getAllWithPrefix(String prefix) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) entry.value,
  ];

  @override
  Future<List<({String key, Map<String, dynamic> data})>> entriesWithPrefix(
    String prefix,
  ) async => [
    for (final entry in records.entries)
      if (entry.key.startsWith(prefix)) (key: entry.key, data: entry.value),
  ];

  @override
  Future<void> replaceAllWithPrefix(
    String prefix,
    List<Map<String, dynamic>> items,
  ) async {
    records.removeWhere((key, _) => key.startsWith(prefix));
    for (final item in items) {
      records['$prefix${item['id']}'] = item;
    }
  }
}
