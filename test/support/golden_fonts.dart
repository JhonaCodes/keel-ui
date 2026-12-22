import 'dart:io';

import 'package:flutter/services.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';

/// Loads the monospaced font the app ships, in every weight it declares.
///
/// `flutter test` does not load the fonts of the `pubspec`: without this, each
/// character of a mono text is drawn as a box and the golden stops showing
/// the numbers and paths it exists to show.
Future<void> loadAppMonoFont() async {
  final loader = FontLoader(AppFonts.mono);
  final files =
      Directory('assets/fonts/jetbrains_mono')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.ttf'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}
