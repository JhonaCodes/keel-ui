import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

/// The regular ChatGPT account reads and writes these envelopes using the
/// file tools of the already connected Keel-PC node.
class KeelPcThread {
  KeelPcThread(Directory workspace, String project, String session)
    : directory = Directory(
        p.join(workspace.path, 'keel-chat', _key(project), _key(session)),
      );

  final Directory directory;

  static String _key(String value) =>
      base64Url.encode(utf8.encode(value)).replaceAll('=', '');
  static String _nonce() {
    final random = Random.secure();
    return base64Url.encode(List.generate(24, (_) => random.nextInt(256)));
  }

  Future<KeelPcTurn> send(
    String message, {
    required Map<String, Object?> context,
  }) async {
    if (message.trim().isEmpty || message.length > 16000) {
      throw ArgumentError('Message must contain 1–16000 characters.');
    }
    await directory.create(recursive: true);
    final dir = await directory.createTemp(
      '${DateTime.now().microsecondsSinceEpoch}-',
    );
    final turn = KeelPcTurn._(dir, message, _nonce());
    final staging = File(p.join(dir.path, 'request.part'));
    await staging.writeAsString(
      jsonEncode({
        'message': message,
        'context': context,
        'receipt': turn._receipt,
      }),
      flush: true,
    );
    await staging.rename(turn.request.path);
    return turn;
  }

  Future<List<KeelPcTurn>> turns() async {
    if (!await directory.exists()) return [];
    final turns = <KeelPcTurn>[];
    await for (final dir in directory.list(followLinks: false)) {
      if (dir is! Directory) continue;
      final request = await _readEnvelope(
        File(p.join(dir.path, 'request.json')),
      );
      if (request case {
        'message': final String message,
        'receipt': final String receipt,
      }) {
        turns.add(KeelPcTurn._(dir, message, receipt));
      }
    }
    return turns..sort((a, b) => a.directory.path.compareTo(b.directory.path));
  }
}

Future<Object?> _readEnvelope(File file) async {
  try {
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return null;
    }
    if (await file.length() > 512 * 1024) return null;
    return jsonDecode(await file.readAsString());
  } on FormatException {
    // The connector may still be writing the response.
    return null;
  } on PathNotFoundException {
    return null;
  }
}

class KeelPcTurn {
  KeelPcTurn._(this.directory, this.message, this._receipt);

  final Directory directory;
  final String message;
  final String _receipt;
  File get request => File(p.join(directory.path, 'request.json'));
  File get response => File(p.join(directory.path, 'reply.json'));

  String get prompt =>
      'Usa el conector Keel-PC en este chat. Lee con read_file '
      '${jsonEncode(request.path)}. Responde al campo message usando context '
      'como contexto del hilo de Keel. Entrega tu respuesta usando create_file en '
      '${jsonEncode(response.path)} como JSON con dos campos: receipt (copia '
      'exacta del valor leído) y text (tu respuesta completa en texto).';

  Uri get chatUrl => Uri.https('chatgpt.com', '/', {'q': prompt});

  Future<bool> dispatch({
    required Future<void> Function(Uri url) open,
    required Future<void> Function(String draft) submitDraft,
  }) async {
    if (await readReply() != null) return false;
    final claim = File(p.join(directory.path, 'dispatch.claim'));
    try {
      await claim.create(exclusive: true);
    } on PathExistsException {
      return false;
    }
    try {
      await open(chatUrl);
    } catch (_) {
      await claim.delete();
      rethrow;
    }
    try {
      await submitDraft(prompt);
    } on DraftNotSubmitted {
      await claim.delete();
      rethrow;
    }
    // Keep the claim even if the browser lost the acknowledgement after
    // pressing Send. A retry or a second Keel window must not send twice.
    return true;
  }

  Future<String?> readReply() async {
    final envelope = await _readEnvelope(response);
    if (envelope case {
      'receipt': final String receipt,
      'text': final String text,
    } when receipt == _receipt && text.trim().isNotEmpty) {
      return text;
    }
    return null;
  }
}

class DraftNotSubmitted implements Exception {
  const DraftNotSubmitted(this.reason);
  final String reason;
  @override
  String toString() => reason;
}
