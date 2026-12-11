import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/integrations/gpt_mcp_node/keel_pc_chat_turn.dart';

void main() {
  test(
    'dispatch submits the exact prefilled draft once across retries',
    () async {
      final root = await Directory.systemTemp.createTemp('keel_pc_dispatch_');
      addTearDown(() => root.delete(recursive: true));
      final thread = KeelPcThread(root, 'project', 'session');
      final turn = await thread.send('Pregunta', context: {});
      final events = <String>[];
      Future<void> dispatch(KeelPcTurn turn) => turn.dispatch(
        open: (uri) async => events.add('open:${uri.queryParameters['q']}'),
        submitDraft: (draft) async => events.add('send:$draft'),
      );
      await dispatch(turn);
      await dispatch((await thread.turns()).single);
      expect(events, ['open:${turn.prompt}', 'send:${turn.prompt}']);
    },
  );

  test('only a definite failure before Send can be retried', () async {
    final root = await Directory.systemTemp.createTemp('keel_pc_retry_');
    addTearDown(() => root.delete(recursive: true));
    final turn = await KeelPcThread(
      root,
      'p',
      's',
    ).send('Pregunta', context: {});
    Future<void> open(Uri url) async {}
    await expectLater(
      turn.dispatch(
        open: open,
        submitDraft: (_) async => throw const DraftNotSubmitted('draft'),
      ),
      throwsA(isA<DraftNotSubmitted>()),
    );
    await expectLater(
      turn.dispatch(
        open: open,
        submitDraft: (_) async => throw StateError('uncertain'),
      ),
      throwsStateError,
    );
    expect(
      await turn.dispatch(
        open: open,
        submitDraft: (_) => fail('duplicate Send'),
      ),
      isFalse,
    );
  });

  test('only a correlated complete reply is visible after reopening', () async {
    final root = await Directory.systemTemp.createTemp('keel_pc_turn_test_');
    addTearDown(() => root.delete(recursive: true));
    final inbox = KeelPcThread(root, 'project', 'session');
    final turn = await inbox.send('Pregunta', context: {'title': 'Hilo'});
    final other = KeelPcThread(root, 'project', 'another-session');
    expect(await other.turns(), isEmpty);
    final request = jsonDecode(await turn.request.readAsString()) as Map;
    expect(request['message'], 'Pregunta');
    expect(turn.prompt, isNot(contains(request['receipt'])));
    expect(await turn.readReply(), isNull);
    await turn.response.writeAsString('{"receipt":');
    expect(await turn.readReply(), isNull);
    await turn.response.writeAsString(
      jsonEncode({'receipt': 'otro', 'text': 'x'}),
    );
    expect(await turn.readReply(), isNull);
    await turn.response.writeAsString(
      jsonEncode({'receipt': request['receipt'], 'text': 'Respuesta'}),
    );
    final restored = (await KeelPcThread(
      root,
      'project',
      'session',
    ).turns()).single;
    expect(await restored.readReply(), 'Respuesta');
    expect(restored.message, 'Pregunta');
  });
}
