import 'package:logger_rs/logger_rs.dart';

import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_ui/src/modules/agents/model/chat_turn_in_flight.dart';

/// The turns the 1:1 chats have in flight, one record per chat.
///
/// Apart from the conversation on purpose: it is written when a turn starts
/// and removed when it ends, and rewriting a whole thread for that is a lot
/// more disk.
class ChatTurnsRepository {
  const ChatTurnsRepository();

  static const _prefix = 'chat_turn_';

  /// A record that cannot be read is skipped: its turn is treated as if it
  /// had never been written down, and the other chats are not affected.
  Future<List<ChatTurnInFlight>> load() async {
    final turns = <ChatTurnInFlight>[];
    for (final record in await KeelStore.instance!.getAllWithPrefix(_prefix)) {
      try {
        turns.add(ChatTurnInFlight.fromJson(record));
      } catch (error) {
        Log.e('A chat turn in flight could not be read; skipped', error: error);
      }
    }
    return turns;
  }

  Future<void> save(ChatTurnInFlight turn) =>
      KeelStore.instance!.put('$_prefix${turn.agentId}', turn.toJson());

  Future<void> delete(String agentId) =>
      KeelStore.instance!.delete('$_prefix$agentId');
}
