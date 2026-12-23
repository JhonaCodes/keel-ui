import 'package:keel_core/core/store/keel_store.dart';
import 'package:logger_rs/logger_rs.dart';

import 'package:keel_ui/src/modules/workspace/model/last_screen.dart';

/// Where the screen that was open is kept between launches.
class LastScreenRepository {
  const LastScreenRepository();

  static const _key = 'last_screen';

  /// Null when there is none, or when it cannot be read: Keel opens on its
  /// usual start instead of failing to open.
  Future<LastScreen?> load() async {
    try {
      final record = await KeelStore.instance!.get(_key);
      return record == null ? null : LastScreen.fromJson(record);
    } catch (error, stackTrace) {
      Log.e(
        'The last screen could not be read; opening the usual start',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> save(LastScreen screen) =>
      KeelStore.instance!.put(_key, screen.toJson());
}
