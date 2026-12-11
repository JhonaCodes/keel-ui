part of '../keel_node.dart';

/// Read-only projections of another executor. These objects never enter the
/// local engine: it must never pick up work because somebody opened a thread.
final class DesktopPeerWorkspace extends ChangeNotifier {
  DesktopPeerWorkspace();
  static final instance = DesktopPeerWorkspace();
  KeelApiClient? client;
  List<Map<String, dynamic>> sessions = [];
  List<Map<String, dynamic>> rules = [];
  final _published = <String, Session>{};
  String _publishedRules = '';
  bool _busy = false;

  void attach(KeelApiClient? next) {
    client = next;
    sessions = [];
    rules = [];
    _published.clear();
    _publishedRules = '';
    notifyListeners();
  }

  static String route(String owner, String id) =>
      'nodes/session-replicas/${Uri.encodeComponent(owner)}/${Uri.encodeComponent(id)}';
  static List<Map<String, dynamic>> _entries(String raw, String field) =>
      ((jsonDecode(raw) as Map)[field] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  Future<Map<String, dynamic>> detail(String owner, String id) async {
    final text = await client?.api('GET', route(owner, id));
    if (text == null) throw StateError('Session unavailable');
    return Map<String, dynamic>.from(jsonDecode(text) as Map);
  }

  Future<void> send(
    String owner,
    String id,
    String text,
    String requestId,
  ) async {
    final response = await client?.api('POST', '${route(owner, id)}/messages', {
      'request_id': requestId,
      'text': text,
    });
    if (response == null)
      throw StateError('Message delivery could not be confirmed');
  }

  Future<void> changeRule(
    Map<String, dynamic> rule,
    String action,
    String requestId,
  ) async {
    final owner = Uri.encodeComponent(rule['owner_node_id'] as String);
    final id = Uri.encodeComponent(rule['id'] as String);
    final response = await client
        ?.api('POST', 'nodes/automode-rules/$owner/$id/actions', {
          'request_id': requestId,
          'action': action,
          'origin_node_id': rule['origin_node_id'],
          'project_id': rule['project_id'],
        });
    if (response == null)
      throw StateError('Rule update could not be confirmed');
  }

  Future<void> sync(
    List<Map<String, dynamic>> shared,
    NodeMemoryLog log,
  ) async {
    final api = client;
    if (api == null || _busy) return;
    _busy = true;
    try {
      final scope = {for (final p in shared) p['id']: p['origin_node_id']};
      final all = await api.api('GET', 'nodes/session-replicas');
      if (!identical(api, client)) return;
      final index = all == null ? null : _entries(all, 'sessions');
      final latestRules = await api.api('GET', 'nodes/automode-rules');
      if (!identical(api, client)) return;
      bool visible(Map<String, dynamic> row) =>
          row['owner_node_id'] != api.nodeId &&
          scope.containsKey(row['project_id']) &&
          scope[row['project_id']] == row['origin_node_id'];
      sessions = (index ?? sessions).where(visible).toList();
      rules = (latestRules == null ? rules : _entries(latestRules, 'rules'))
          .where(visible)
          .toList();
      notifyListeners();
      final mine = <String>{};
      for (final p in ProjectsStore.instance.data.projects) {
        if (!scope.containsKey(p.id)) continue;
        for (final s in p.sessions) {
          if (!identical(api, client)) return;
          mine.add(s.id);
          if (identical(_published[s.id], s)) continue;
          final ok = await publishSession(api, p.id, scope[p.id] as String, s);
          if (ok) _published[s.id] = s;
        }
      }
      for (final row in index ?? <Map<String, dynamic>>[]) {
        if (!identical(api, client)) return;
        if (row['owner_node_id'] != api.nodeId ||
            mine.contains(row['session_id']))
          continue;
        final id = row['session_id'] as String;
        final result = await api.api(
          'DELETE',
          'nodes/session-replicas/${Uri.encodeComponent(id)}',
        );
        if (result != null) _published.remove(id);
      }
      if (!identical(api, client)) return;
      final vm = AutomodeService.instance.notifier;
      await vm.loaded;
      final payload = <Map<String, Object?>>[];
      for (final w in vm.data.watchers) {
        final origin = scope[w.keelProjectId];
        if (origin == null) continue;
        payload.add({
          'origin_node_id': origin,
          'project_id': w.keelProjectId,
          'id': w.id,
          'source': w.source.name,
          'enabled': w.enabled,
          'name': w.githubRepo.isNotEmpty ? w.githubRepo : w.linearTeam,
          'filters': vm.sharedRuleFilters(w.id),
        });
      }
      final wire = jsonEncode(payload);
      if (wire != _publishedRules &&
          await api.api('PUT', 'nodes/automode-rules', {'rules': payload}) !=
              null)
        _publishedRules = wire;
    } catch (e) {
      log.add('workspace', 'Remote workspace sync: $e', level: 'error');
    } finally {
      _busy = false;
    }
  }

  static Future<bool> publishSession(
    KeelApiClient api,
    String project,
    String origin,
    Session session,
  ) async {
    final head = <String, Object?>{
      'origin_node_id': origin,
      'project_id': project,
      'title': ApiText.visible(session.title, 500),
      'status': session.status.name,
      'updated_at':
          (session.messages.lastOrNull?.timestamp ?? session.createdAt)
              .toUtc()
              .toIso8601String(),
    };
    final path = 'nodes/session-replicas/${Uri.encodeComponent(session.id)}';
    final batch = <Map<String, Object?>>[];
    int bytes = 0;
    Future<bool> flush() async =>
        await api.api('PUT', path, {...head, 'messages': batch.toList()}) !=
        null;
    for (final msg in session.messages) {
      final text = ApiText.visible(msg.text, msg.text.length);
      final runes = text.runes.toList();
      // Each fragment fits even if every code point uses four UTF-8 bytes.
      const width = 32000;
      for (var offset = 0; offset < runes.length; offset += width) {
        final part = {
          'id': offset == 0 ? msg.id : '${msg.id}:${offset ~/ width}',
          'role': msg.role.name,
          'text': String.fromCharCodes(runes.skip(offset).take(width)),
          'at': msg.timestamp.toUtc().toIso8601String(),
        };
        final size = utf8.encode(jsonEncode(part)).length;
        if (batch.length >= 600 || bytes + size > 1400000) {
          if (!await flush()) return false;
          bytes = 0;
          batch.clear();
        }
        batch.add(part);
        bytes += size;
      }
    }
    return flush();
  }
}
