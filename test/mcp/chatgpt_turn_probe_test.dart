import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart' show MaterialApp, Scaffold, TextField;

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/integrations/catalog_bridge/catalog_bridge.dart';
import 'package:keel_ui/src/integrations/catalog_bridge/chatgpt_turn_probe.dart';

void main() {
  testWidgets(
    'Settings sends a message and renders the reply from its advertised MCP endpoint',
    (tester) async {
      CatalogBridgeService.instance.notifier.updateState(
        const CatalogBridgeState(
          isServing: true,
          command: CatalogWorkerCommand(
            executable: 'catalog_mcp_worker',
            arguments: [],
          ),
        ),
      );
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ChatGptCatalogSection()),
        ),
      );
      Future<void> activate(String label, String nextLabel) async {
        final button = find.text(label);
        await tester.ensureVisible(button);
        await tester.runAsync(() => tester.tap(button));
        for (var attempt = 0; attempt < 100; attempt++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
          if (find.text(nextLabel).evaluate().isNotEmpty) return;
        }
        fail('Keel never displayed "$nextLabel" after "$label"');
      }

      await activate('Pair ChatGPT test', 'Send a new test');
      await activate(
        'Send a new test',
        'Waiting for the chat to collect the test',
      );
      await tester.enterText(
        find.byType(TextField),
        'Texto del turno',
      );
      await tester.pump();
      await activate(
        'Send message',
        'Waiting for the chat to collect the test',
      );
      final config = tester
          .widgetList<CatalogCodeBlock>(find.byType(CatalogCodeBlock))
          .map(
            (block) => jsonDecode(block.code)['mcpServers']['keel-chat-probe'],
          )
          .whereType<Map>()
          .single;
      await tester.runAsync(() async {
        final worker = await Process.start('dart', [
          'bin/catalog_mcp_worker.dart',
          ...List<String>.from(config['args']),
        ]);
        final lines = StreamIterator(
          worker.stdout.transform(utf8.decoder).transform(const LineSplitter()),
        );
        var sequence = 0;
        Future<Map> call(String name, Map args) async {
          worker.stdin.writeln(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': ++sequence,
              'method': 'tools/call',
              'params': {'name': name, 'arguments': args},
            }),
          );
          expect(
            await lines.moveNext().timeout(const Duration(seconds: 30)),
            true,
          );
          return jsonDecode(lines.current)['result']['structuredContent']
              as Map;
        }

        try {
          final turn = (await call('poll_keel_probe', {
            'view': 'settings-test',
          }))['turn'];
          expect(
            (await call('read_keel_probe', {'turn': turn}))['message'],
            'Texto del turno',
          );
          await call('finish_keel_probe', {
            'turn': turn,
            'answer': 'Respuesta del cliente MCP',
          });
        } finally {
          await worker.stdin.close();
          await worker.exitCode;
          await lines.cancel();
        }
      });
      await tester.pump();
      expect(find.text('Respuesta del cliente MCP'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  test(
    'debug Keel launched outside the checkout finds its paired worker',
    () async {
      final root = await Directory.systemTemp.createTemp('keel_probe_build_');
      addTearDown(() => root.delete(recursive: true));
      final binary = File(
        '${root.path}/build/catalog_mcp_worker/bundle/bin/catalog_mcp_worker',
      );
      await binary.create(recursive: true);
      final command = CatalogWorkerCommand.resolve(
        endpointPath: 'endpoint',
        workingDirectory: Directory('${root.path}/unrelated'),
        appExecutable:
            '${root.path}/build/macos/Build/Products/Debug/Keel.app/Contents/MacOS/Keel',
      );
      expect(command.executable, binary.path);
    },
  );
  test(
    'a desktop client can collect and answer only the active Keel challenge',
    () async {
      final probe = await ChatGptTurnProbe.create();
      addTearDown(probe.dispose);
      final pairingFiles = await probe.directory
          .list()
          .map((entry) => entry.path)
          .toSet();
      final events = <String>[];
      final observation = probe.changes.listen(events.add);
      addTearDown(observation.cancel);
      final client = await Process.start('dart', [
        'bin/catalog_mcp_worker.dart',
        '--chat-probe',
        probe.directory.path,
      ]);
      final stderrText = client.stderr.transform(utf8.decoder).join();
      final replies = StreamIterator<String>(
        client.stdout.transform(utf8.decoder).transform(const LineSplitter()),
      );
      addTearDown(() async {
        await client.stdin.close();
        expect(await client.exitCode, 0, reason: await stderrText);
        await replies.cancel();
      });
      var sequence = 0;
      Future<Map> rpc(String method, [Map params = const {}]) async {
        client.stdin.writeln(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': ++sequence,
            'method': method,
            'params': params,
          }),
        );
        expect(
          await replies.moveNext().timeout(const Duration(seconds: 30)),
          isTrue,
        );
        return jsonDecode(replies.current) as Map;
      }

      Future<Map> call(String name, [Map args = const {}]) async =>
          (await rpc('tools/call', {'name': name, 'arguments': args}))['result']
              as Map;
      final init = await rpc('initialize', {'protocolVersion': '2025-11-25'});
      expect(init['result']['capabilities'], contains('resources'));
      final list = (await rpc('tools/list'))['result']['tools'] as List;
      final uri = list.firstWhere(
        (t) => t['name'] == 'open_keel_probe',
      )['_meta']['ui']['resourceUri'];
      final resource = (await rpc('resources/read', {
        'uri': uri,
      }))['result']['contents'][0];
      expect(resource['text'], contains('sendFollowUpMessage'));
      expect(
        (await call('poll_keel_probe'))['structuredContent']['turn'],
        isNull,
      );
      final turn = probe.send();
      expect(
        await probe.directory.list().map((entry) => entry.path).toSet(),
        pairingFiles,
        reason:
            'Turn data and progress must travel through MCP, not shared files.',
      );
      expect(
        (await call('poll_keel_probe'))['structuredContent']['turn'],
        turn,
      );
      expect(
        (await call('read_keel_probe', {'turn': 'wrong'}))['isError'],
        true,
      );
      final task = (await call('read_keel_probe', {
        'turn': turn,
      }))['structuredContent'];
      final sum = (task['left'] as int) + (task['right'] as int);
      expect(probe.status(turn), 'read');
      expect(
        (await call('finish_keel_probe', {
          'turn': turn,
          'answer': sum + 1,
        }))['isError'],
        true,
      );
      for (var i = 0; i < 2; i++) {
        expect(
          (await call('finish_keel_probe', {
            'turn': turn,
            'answer': sum,
          }))['isError'],
          isNot(true),
        );
      }
      expect(probe.status(turn), 'completed');
      expect(events, ['pending', 'picked', 'read', 'completed']);
      expect(
        await probe.directory.list().map((entry) => entry.path).toSet(),
        pairingFiles,
      );
      expect(
        (await call('poll_keel_probe'))['structuredContent']['turn'],
        isNull,
      );
      final next = probe.send();
      expect(next, isNot(turn));
      expect(
        (await call('finish_keel_probe', {
          'turn': turn,
          'answer': sum,
        }))['isError'],
        true,
      );
      expect(probe.status(next), 'pending');
      final textTurn = probe.send(message: 'Resume esta nota de prueba.');
      expect(() => probe.send(message: 'Otra solicitud'), throwsStateError);
      expect(
        (await call('poll_keel_probe', {
          'view': 'paired',
        }))['structuredContent']['turn'],
        textTurn,
      );
      expect(
        (await call('poll_keel_probe', {'view': 'other'}))['isError'],
        true,
      );
      expect(
        (await call('read_keel_probe', {
          'turn': textTurn,
        }))['structuredContent']['message'],
        'Resume esta nota de prueba.',
      );
      expect(
        (await call('finish_keel_probe', {
          'turn': textTurn,
          'answer': 12,
        }))['isError'],
        true,
      );
      expect(
        (await call('finish_keel_probe', {
          'turn': textTurn,
          'answer': 'Recibido.',
        }))['isError'],
        isNot(true),
      );
      expect(
        (await call('finish_keel_probe', {
          'turn': textTurn,
          'answer': 'Otro texto.',
        }))['isError'],
        true,
      );
      expect(probe.reply, 'Recibido.');
      final rejected = probe.send(message: 'Segundo turno');
      await call('poll_keel_probe', {'view': 'paired'});
      await call('report_keel_dispatch_error', {
        'view': 'paired',
        'turn': rejected,
        'error': 'Host refused',
      });
      expect(probe.dispatchError, 'Host refused');
      expect(probe.awaitingReply, false);
    },
  );
}
