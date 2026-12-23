import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/services/loopback_endpoint.dart';
import 'package:keel_ui/src/integrations/assistant_mcp/assistant_mcp_server.dart';
import 'package:path/path.dart' as p;

void main() {
  test('the assistant answers where the previous launch left it, so a CLI '
      'that went on working still reaches it', () async {
    final directory = await Directory.systemTemp.createTemp('keel_endpoint_');
    addTearDown(() => directory.delete(recursive: true));
    final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = free.port;
    await free.close();
    // What the previous launch wrote down.
    await File(
      p.join(directory.path, 'assistant.json'),
    ).writeAsString(jsonEncode({'port': port, 'token': 'kept-token'}));
    LoopbackEndpoint.directoryPath = directory.path;
    addTearDown(() => LoopbackEndpoint.directoryPath = null);

    await AssistantMcpServer.start();

    final entry = AssistantMcpServer.mcpServerEntryFor('chat-1');
    expect(entry?['url'], 'http://127.0.0.1:$port/mcp/chat-1');
    expect(entry?['headers'], {'Authorization': 'Bearer kept-token'});
  });
}
