import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'catalog_bridge_core.dart';

/// One temporary pairing between Settings and a desktop MCP client.
/// Messages live in the paired Keel process. The catalog token and project
/// sessions are outside this channel.
class ChatGptTurnProbe {
  ChatGptTurnProbe._(this.directory, this._server);

  final HttpServer _server;
  final _changes = StreamController<String>.broadcast(sync: true);
  Stream<String> get changes => _changes.stream;
  Map<String, Object?>? _task;
  String? _view;
  String? _reply;
  String? get reply => _reply;
  String? dispatchError;
  bool get awaitingReply =>
      isMessage && _phase != 'completed' && _phase != 'failed';
  bool get isMessage => _task?.containsKey('message') == true;
  String _phase = 'idle';

  final Directory directory;
  static final _random = Random.secure();
  static const _uri = 'ui://keel/turn-probe.html';
  static const _mime = 'text/html;profile=mcp-app';

  static String _nonce() => List.generate(
    24,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  static Future<ChatGptTurnProbe> create() async {
    final directory = await Directory.systemTemp.createTemp('keel_chat_probe_');
    HttpServer? server;
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final endpoint = CatalogEndpoint(
        port: server.port,
        token: _nonce(),
        pid: pid,
      );
      await CatalogEndpointFile.publish(
        CatalogEndpointFile.pathIn(directory.path),
        endpoint,
      );
      final probe = ChatGptTurnProbe._(directory, server);
      server.listen((request) => probe._handle(request, endpoint));
      return probe;
    } catch (_) {
      await server?.close(force: true);
      await directory.delete(recursive: true);
      rethrow;
    }
  }

  Future<void> dispose() async {
    await _server.close(force: true);
    await _changes.close();
    await directory.delete(recursive: true);
  }

  void _setPhase(String phase) {
    if (_phase == phase) return;
    _phase = phase;
    _changes.add(phase);
  }

  String send({String message = ''}) {
    if (awaitingReply) {
      throw StateError(
        'Wait for the active message to finish before sending another.',
      );
    }
    if (message.length > 16000) {
      throw ArgumentError('Message exceeds 16000 characters.');
    }
    final id = _nonce();
    _reply = null;
    dispatchError = null;
    _task = message.trim().isEmpty
        ? {
            'turn': id,
            'left': 100 + _random.nextInt(900),
            'right': 100 + _random.nextInt(900),
          }
        : {'turn': id, 'message': message};
    _setPhase('pending');
    return id;
  }

  String status(String id) => _task?['turn'] == id ? _phase : 'expired';

  static Map<String, Object?> _result(Map<String, Object?> data) => {
    'content': [
      {'type': 'text', 'text': jsonEncode(data)},
    ],
    'structuredContent': data,
  };

  static Map<String, Object?> _error(String message) => {
    'isError': true,
    'content': [
      {'type': 'text', 'text': message},
    ],
  };

  static Map _tool(
    String name,
    String description,
    Map<String, Object?> properties, {
    Map? meta,
    List<String>? requiredKeys,
  }) => {
    'name': name,
    'description': description,
    'inputSchema': {
      'type': 'object',
      'properties': properties,
      'required': requiredKeys ?? properties.keys.toList(),
      'additionalProperties': false,
    },
    '_meta': ?meta,
  };

  static final _tools = [
    _tool(
      'open_keel_probe',
      'Open the interactive Keel connection test in this chat.',
      {},
      meta: {
        'ui': {'resourceUri': _uri},
        'openai/outputTemplate': _uri,
      },
    ),
    _tool(
      'poll_keel_probe',
      'Check for a turn sent by Keel Settings.',
      {
        'view': {'type': 'string'},
      },
      requiredKeys: [],
      meta: {
        'ui': {
          'visibility': ['app'],
        },
        'openai/widgetAccessible': true,
      },
    ),
    _tool(
      'report_keel_dispatch_error',
      'Report that the paired view could not send a turn to its host.',
      {
        'view': {'type': 'string'},
        'turn': {'type': 'string'},
        'error': {'type': 'string', 'maxLength': 512},
      },
      meta: {
        'ui': {
          'visibility': ['app'],
        },
        'openai/widgetAccessible': true,
      },
    ),
    _tool(
      'read_keel_probe',
      'Read the message or arithmetic challenge for the active Keel turn.',
      {
        'turn': {'type': 'string'},
      },
    ),
    _tool(
      'finish_keel_probe',
      'Return your text reply for a message or the integer sum for a challenge.',
      {
        'turn': {'type': 'string'},
        'answer': {
          'anyOf': [
            {'type': 'integer'},
            {'type': 'string', 'maxLength': 16000},
          ],
        },
      },
    ),
  ];

  Map _call(Map params) {
    final name = params['name'];
    if (name == 'open_keel_probe') {
      return _result({
        'instructions': 'Keep this view open while testing in Keel.',
      });
    }
    final task = _task;
    final id = task?['turn'] as String?;
    if (name == 'poll_keel_probe') {
      final arguments = params['arguments'];
      final view = arguments is Map ? arguments['view'] : null;
      if (view is String && view.isNotEmpty && view.length <= 128) {
        _view ??= view;
      }
      if ((_view != null && view != _view) || (isMessage && _view == null)) {
        return _error('A paired chat view is required. Reconnect from Keel.');
      }
      if (id == null || _phase == 'completed' || _phase == 'failed') {
        return _result({'turn': null});
      }
      if (_phase == 'pending') _setPhase('picked');
      return _result({'turn': id, 'kind': isMessage ? 'message' : 'challenge'});
    }
    final args = params['arguments'];
    if (args is! Map || id == null || args['turn'] != id) {
      return _error('Turn is not active.');
    }
    if (name == 'report_keel_dispatch_error') {
      final error = args['error'];
      if (_view == null ||
          _view != args['view'] ||
          error is! String ||
          error.isEmpty ||
          error.length > 512) {
        return _error('Invalid dispatch report.');
      }
      if (_phase == 'picked') {
        dispatchError = error;
        _setPhase('failed');
      }
      return _result({'accepted': true});
    }
    if (_phase == 'failed') {
      return _error('Dispatch failed. Send a new turn from Keel.');
    }
    if (name == 'read_keel_probe') {
      if (_phase != 'completed') _setPhase('read');
      return _result(Map<String, Object?>.from(task!));
    }
    if (name == 'finish_keel_probe') {
      if (_phase != 'read' && _phase != 'completed') {
        return _error('Read the turn first.');
      }
      final answer = args['answer'];
      if (isMessage) {
        if (answer is! String ||
            answer.trim().isEmpty ||
            answer.length > 16000) {
          return _error(
            'A nonempty text reply of up to 16000 characters is required.',
          );
        }
        if (_reply != null && answer != _reply) {
          return _error('This turn already has a reply.');
        }
        _reply = answer;
      } else if (answer != (task!['left'] as int) + (task['right'] as int)) {
        return _error('Read the task and return the correct sum.');
      }
      _setPhase('completed');
      return _result({'accepted': true});
    }
    return _error('Unknown probe tool.');
  }

  Future<void> _handle(HttpRequest request, CatalogEndpoint endpoint) async {
    final response = request.response;
    Object? id;
    try {
      if (request.method != 'POST' || request.uri.path != endpoint.uri.path) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      if (request.headers.value(HttpHeaders.authorizationHeader) !=
          'Bearer ${endpoint.token}') {
        response.statusCode = HttpStatus.unauthorized;
        return;
      }
      final bytes = BytesBuilder();
      await for (final chunk in request) {
        if (bytes.length + chunk.length > 131072) {
          response.statusCode = HttpStatus.requestEntityTooLarge;
          return;
        }
        bytes.add(chunk);
      }
      final message = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (message is! Map ||
          message['jsonrpc'] != '2.0' ||
          message['method'] is! String) {
        response.statusCode = HttpStatus.badRequest;
        return;
      }
      id = message['id'];
      if (id == null) {
        response.statusCode = HttpStatus.accepted;
        return;
      }
      response.headers.contentType = ContentType.json;
      final params = message['params'] as Map? ?? {};
      final Object? result = switch (message['method']) {
        'initialize' => {
          'protocolVersion':
              [
                '2024-11-05',
                '2025-03-26',
                '2025-06-18',
                '2025-11-25',
              ].contains(params['protocolVersion'])
              ? params['protocolVersion']
              : '2025-11-25',
          'capabilities': {'tools': {}, 'resources': {}},
          'serverInfo': {'name': 'keel-chat-probe', 'version': '1.0.0'},
        },
        'ping' => {},
        'tools/list' => {'tools': _tools},
        'tools/call' => _call(params),
        'resources/list' => {
          'resources': [
            {'name': 'Keel test', 'uri': _uri, 'mimeType': _mime},
          ],
        },
        'resources/read' when params['uri'] == _uri => {
          'contents': [
            {'uri': _uri, 'mimeType': _mime, 'text': _widget},
          ],
        },
        _ => null,
      };
      response.write(
        jsonEncode({
          'jsonrpc': '2.0',
          'id': id,
          if (result != null)
            'result': result
          else
            'error': {'code': -32601, 'message': 'Unsupported probe request'},
        }),
      );
    } catch (error) {
      response.write(
        jsonEncode({
          'jsonrpc': '2.0',
          'id': id,
          'error': {'code': -32603, 'message': 'Probe failed: $error'},
        }),
      );
    } finally {
      await response.close();
    }
  }
}

const _widget = r'''<!doctype html><html lang="es"><meta charset="utf-8">
<button id="connect">Conectar con la prueba de Keel</button>
<p id="status" role="status"></p>
<script>
const button = document.getElementById('connect');
const statusLine = document.getElementById('status');
let lastTurn;
let running = false;
const viewKey = crypto.randomUUID();
let nextId = 0;
const pending = new Map();
window.addEventListener('message', event => {
  if (event.source !== window.parent || event.data?.jsonrpc !== '2.0') return;
  const request = pending.get(event.data.id);
  if (!request) return;
  pending.delete(event.data.id);
  clearTimeout(request.timer);
  if (event.data.error) request.reject(Error(event.data.error.message));
  else request.resolve(event.data.result);
});
function requestHost(method, params) {
  const id = ++nextId;
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      pending.delete(id);
      reject(Error('El cliente no respondió a ' + method));
    }, 15000);
    pending.set(id, {resolve, reject, timer});
    window.parent.postMessage({jsonrpc:'2.0', id, method, params}, '*');
  });
}
// Some older ChatGPT clients expose the same bridge through window.openai.
const legacy = window.openai;
const useLegacy = Boolean(legacy?.callTool && legacy?.sendFollowUpMessage);
let initialized = false;
function callTool(name, args) {
  return useLegacy ? legacy.callTool(name, args) : requestHost('tools/call', {name, arguments:args});
}
async function initialize() {
  if (initialized || useLegacy) return;
  const result = await requestHost('ui/initialize', {
    protocolVersion:'2026-01-26', appInfo:{name:'keel-chat-probe', version:'1.0.0'}, appCapabilities:{}
  });
  if (result.protocolVersion !== '2026-01-26') throw Error('Versión de MCP Apps incompatible.');
  window.parent.postMessage({jsonrpc:'2.0', method:'ui/notifications/initialized'}, '*');
  initialized = true;
}
async function poll() {
  if (!running) return;
  try {
    await initialize();
    const result = await callTool('poll_keel_probe', {view:viewKey});
    if (result.isError) throw Error(result.content?.[0]?.text || 'Falló la consulta a Keel.');
    const data = result.structuredContent ?? JSON.parse(result.content[0].text);
    if (data.turn && lastTurn !== data.turn) {
      lastTurn = data.turn;
      const instruction = data.kind === 'message' ? 'Responde al mensaje con texto.' : 'Suma los dos enteros.';
      const prompt = 'Usa read_keel_probe para leer el turno de Keel ' + data.turn + '. ' + instruction + ' Entrega la respuesta con finish_keel_probe para ese mismo turno.';
      try {
        if (useLegacy) await legacy.sendFollowUpMessage({prompt});
        else {
          const reply = await requestHost('ui/message', {role:'user', content:[{type:'text', text:prompt}]});
          if (reply?.isError) throw Error('El cliente rechazó iniciar el turno.');
        }
      } catch (error) {
        await callTool('report_keel_dispatch_error', {view:viewKey, turn:data.turn, error:String(error).slice(0, 512)});
        throw error;
      }
      statusLine.textContent = 'Mensaje solicitado al chat. Keel comprobará la respuesta.';
    }
  } catch (err) {
    running = false;
    button.disabled = false;
    lastTurn = undefined;
    statusLine.textContent = String(err);
    return;
  }
  setTimeout(poll, 3000);
}
button.onclick = () => {
  button.disabled = true;
  running = true;
  statusLine.textContent = 'Esperando una prueba desde Keel.';
  poll();
};
</script></html>''';
