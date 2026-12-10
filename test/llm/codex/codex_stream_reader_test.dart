import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/integrations/llm/codex/codex_stream_reader.dart';

void main() {
  late CodexStreamReader reader;

  setUp(() {
    reader = CodexStreamReader();
  });

  test('thread.started con thread_id emite sessionStarted', () {
    final messages = reader.read({
      'type': 'thread.started',
      'thread_id': 'thread-abc',
    });

    expect(messages, [
      {'type': 'sessionStarted', 'sessionId': 'thread-abc'},
    ]);
  });

  test('thread.started sin thread_id no emite nada', () {
    expect(reader.read({'type': 'thread.started'}), isEmpty);
  });

  test('agent_message completo con texto emite assistantText', () {
    final messages = reader.read({
      'type': 'item.completed',
      'item': {'type': 'agent_message', 'text': 'Hola, ya lo reviso.'},
    });

    expect(messages, [
      {'type': 'assistantText', 'text': 'Hola, ya lo reviso.'},
    ]);
  });

  test('agent_message a mitad de stream (item.updated) no emite nada', () {
    final messages = reader.read({
      'type': 'item.updated',
      'item': {'type': 'agent_message', 'text': 'todavía escribiendo'},
    });

    expect(messages, isEmpty);
  });

  test('reasoning completo con texto emite reasoningChunk', () {
    final messages = reader.read({
      'type': 'item.completed',
      'item': {'type': 'reasoning', 'text': 'pensando el plan'},
    });

    expect(messages, [
      {'type': 'reasoningChunk', 'text': 'pensando el plan'},
    ]);
  });

  test('command_execution al empezar emite toolUse Bash con el comando', () {
    final messages = reader.read({
      'type': 'item.started',
      'item': {'type': 'command_execution', 'command': 'ls -la'},
    });

    expect(messages, [
      {
        'type': 'toolUse',
        'name': 'Bash',
        'input': {'command': 'ls -la'},
      },
    ]);
  });

  test('command_execution al completarse no vuelve a emitir', () {
    final messages = reader.read({
      'type': 'item.completed',
      'item': {'type': 'command_execution', 'command': 'ls -la'},
    });

    expect(messages, isEmpty);
  });

  test('file_change al empezar emite toolUse Edit sin input', () {
    final messages = reader.read({
      'type': 'item.started',
      'item': {'type': 'file_change'},
    });

    expect(messages, [
      {'type': 'toolUse', 'name': 'Edit', 'input': null},
    ]);
  });

  test('mcp_tool_call al empezar usa el nombre de la tool si viene', () {
    final messages = reader.read({
      'type': 'item.started',
      'item': {'type': 'mcp_tool_call', 'tool': 'roadmap.list_tasks'},
    });

    expect(messages, [
      {'type': 'toolUse', 'name': 'roadmap.list_tasks', 'input': null},
    ]);
  });

  test('mcp_tool_call se nombra como en claude y lleva sus argumentos', () {
    // Forma capturada de codex 0.153.4 contra un MCP de prueba.
    final messages = reader.read({
      'type': 'item.started',
      'item': {
        'id': 'item_1',
        'type': 'mcp_tool_call',
        'server': 'keel-plan',
        'tool': 'set_session_plan',
        'arguments': {'items': <Object>[]},
        'result': null,
        'error': null,
        'status': 'in_progress',
      },
    });

    expect(messages, [
      {
        'type': 'toolUse',
        'name': 'mcp__keel-plan__set_session_plan',
        'input': {'items': <Object>[]},
        // El id del item: con él se cierra la llamada cuando termina.
        'id': 'item_1',
      },
    ]);
  });

  test('un mcp_tool_call que falla deja un aviso en el hilo', () {
    final messages = reader.read({
      'type': 'item.completed',
      'item': {
        'type': 'mcp_tool_call',
        'server': 'keel-plan',
        'tool': 'set_session_plan',
        'status': 'failed',
        'error': {'message': 'boom'},
      },
    });

    expect(messages, [
      {
        'type': 'notice',
        'message': 'La tool mcp__keel-plan__set_session_plan falló: boom',
      },
    ]);
  });

  test('mcp_tool_call al empezar sin nombre cae a "mcp"', () {
    final messages = reader.read({
      'type': 'item.started',
      'item': {'type': 'mcp_tool_call'},
    });

    expect(messages, [
      {'type': 'toolUse', 'name': 'mcp', 'input': null},
    ]);
  });

  test('web_search al empezar emite toolUse WebSearch', () {
    final messages = reader.read({
      'type': 'item.started',
      'item': {'type': 'web_search'},
    });

    expect(messages, [
      {'type': 'toolUse', 'name': 'WebSearch', 'input': null},
    ]);
  });

  test('item de tipo desconocido no emite nada', () {
    final messages = reader.read({
      'type': 'item.started',
      'item': {'type': 'algo_nuevo_que_todavia_no_mapeamos'},
    });

    expect(messages, isEmpty);
  });

  test('turn.completed conserva el uso acumulado que informa Codex', () {
    final messages = reader.read({
      'type': 'turn.completed',
      'usage': {
        'input_tokens': 2100,
        'cached_input_tokens': 1500,
        'cache_write_input_tokens': 100,
        'output_tokens': 320,
        'reasoning_output_tokens': 280,
      },
    });

    expect(messages, [
      {
        'type': 'turnCompleted',
        'isError': false,
        'costUsd': 0.0,
        'costReported': false,
        'durationMs': 0,
        'inputTokens': 500,
        'outputTokens': 320,
        'cacheReadTokens': 1500,
        'cacheCreationTokens': 100,
        'tokensReported': true,
        'usageIsCumulative': true,
      },
    ]);
  });

  test('turn.failed con mensaje emite failure y turnCompleted con error', () {
    final messages = reader.read({
      'type': 'turn.failed',
      'error': {'message': 'se cortó la conexión'},
    });

    expect(messages, [
      {'type': 'failure', 'message': 'se cortó la conexión'},
      {
        'type': 'turnCompleted',
        'isError': true,
        'costUsd': 0.0,
        'durationMs': 0,
      },
    ]);
  });

  test('turn.failed sin mensaje solo emite turnCompleted con error', () {
    final messages = reader.read({'type': 'turn.failed'});

    expect(messages, [
      {
        'type': 'turnCompleted',
        'isError': true,
        'costUsd': 0.0,
        'durationMs': 0,
      },
    ]);
  });

  test('error de nivel turno emite failure', () {
    final messages = reader.read({
      'type': 'error',
      'message': 'codex no pudo resolver el proyecto',
    });

    expect(messages, [
      {'type': 'failure', 'message': 'codex no pudo resolver el proyecto'},
    ]);
  });

  test('un tipo de evento desconocido no rompe nada, no emite nada', () {
    expect(reader.read({'type': 'algo_futuro_del_cli'}), isEmpty);
  });
}
