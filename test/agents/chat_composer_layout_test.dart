import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/integrations/chat_references/chat_references.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart';

void main() {
  testWidgets('composer keeps actions on one row while resizing', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    for (final width in [760.0, 260.0, 760.0]) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: ChatComposerBox(
                  controller: controller,
                  scope: const GlobalReferenceScope(),
                  hintText: 'Message',
                  onAttach: () {},
                  onSend: () {},
                  triggers: ChatComposerTrigger.values,
                  trailing: [
                    ChatSendButton(
                      tone: ChatSendTone.primary,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final attach = tester.getCenter(find.byIcon(Icons.attach_file));
      final send = tester.getCenter(find.byIcon(Icons.arrow_upward));
      expect(attach.dy, closeTo(send.dy, 1));
      for (final chip in find.byType(ChatComposerChip).evaluate()) {
        final rect = tester.getRect(find.byWidget(chip.widget));
        expect(rect.center.dy, closeTo(send.dy, 1));
        expect(rect.right, lessThan(send.dx));
      }
      expect(find.text('@ agent'), width < 300 ? findsNothing : findsOneWidget);
      if (width < 300) {
        await tester.tap(find.byTooltip('@ agent'));
        expect(controller.text, '@');
      }
      expect(tester.takeException(), isNull);
    }
  });
}
