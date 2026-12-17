import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_timeline_list.dart';

void main() {
  testWidgets('the session timeline is not inside a selection area', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SessionTimelineList(
            projectId: 'project',
            sessionId: 'session',
            rows: [],
          ),
        ),
      ),
    );

    // Flutter 3.50's selection delegate for a scrollable loses track of its
    // selectables when a live, lazy list changes under a selection, and
    // crashes every frame. Each row carries its own selection area instead.
    expect(
      SelectionContainer.maybeOf(tester.element(find.byType(Scrollable).first)),
      isNull,
    );
  });
}
