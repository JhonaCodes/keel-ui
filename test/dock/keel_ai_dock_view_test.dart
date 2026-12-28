import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keel_core/core/store/keel_store.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/services/flutter_local_db_store.dart';
import 'package:keel_ui/src/core/services/local_database.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_model_chip.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/context_usage_ring.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_composer_box.dart';
import 'package:keel_ui/src/modules/dock/ui/view/keel_ai_dock_view.dart';
import 'package:keel_ui/src/modules/dock/ui/widget/dock_header.dart';
import 'package:keel_ui/src/modules/dock/viewmodel/dock_viewmodel.dart';

import '../support/offline_services.dart';

void main() {
  setUpAll(LocalDatabase.markUnavailable);
  setUpAll(() => KeelStore.instance = const FlutterLocalDbStore());
  setUp(seedOfflineModelCatalog);

  testWidgets('el encabezado angosto permite cambiar de modelo y compactar', (
    tester,
  ) async {
    final agents = AgentsService.instance.notifier;
    await agents.ready;
    final dock = DockService.instance.notifier;
    Future<void> resize(double width) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: SizedBox(
              width: width,
              child: KeelAiDockView(dock: dock.data),
            ),
          ),
        ),
      ),
    );
    await resize(320);
    await tester.pump(const Duration(milliseconds: 200));

    final id = agents.createAgentSilently(
      'Keel AI',
      model: kDefaultClaudeModelAlias,
      fullFileSystemAccess: false,
      effort: 'medium',
    );
    final agent = agents.data.agents.single;
    // Simula un turno con uso medido para evitar arrancar el CLI al compactar.
    agents.updateState(
      agents.data.copyWith(
        agents: [
          agent.copyWith(
            contextUsedTokens: 50,
            contextWindowTokens: 100,
            isStreaming: true,
          ),
        ],
      ),
    );
    dock.selectKeelAiConversation(id);
    expect(dock.keelAiAgent?.id, id);

    await tester.pump(const Duration(milliseconds: 200));

    final picker = find.byType(ChatModelChip);
    final header = find.byType(DockHeader);
    final compact = find.byType(ContextUsageRing);
    for (final width in [320.0, 400.0, 560.0, 600.0, 750.0]) {
      await resize(width);
      await tester.pump();
      expect(header, findsOneWidget);
      expect(picker, findsOneWidget);
      expect(find.descendant(of: header, matching: picker), findsOneWidget);
      expect(find.descendant(of: header, matching: compact), findsOneWidget);
      final title = find.descendant(of: header, matching: find.text('Keel AI'));
      expect(
        tester.getCenter(title).dy,
        closeTo(tester.getCenter(picker).dy, 1),
      );
      expect(
        tester.getRect(picker).left - tester.getRect(title).right,
        closeTo(8, 1),
      );
      expect(tester.getSize(picker).width, greaterThanOrEqualTo(30));
      final composer = find.byType(ChatComposerBox);
      expect(
        find.descendant(of: composer, matching: find.text('Keel AI')),
        findsNothing,
      );
      final field = find.descendant(
        of: composer,
        matching: find.byType(EditableText),
      );
      final draft = 'Primera línea\nSegunda línea ${'palabra ' * 22}';
      await tester.enterText(field, draft);
      await tester.pump();
      final send = tester.getCenter(find.byType(ChatSendButton));
      final attach = tester.getCenter(find.byIcon(Icons.attach_file));
      expect(send.dy, closeTo(attach.dy, 1));
      expect(send.dx, greaterThan(attach.dx));
      final editable = tester.state<EditableTextState>(field).renderEditable;
      final start = editable.getLocalRectForCaret(
        const TextPosition(offset: 0),
      );
      final second = editable.getLocalRectForCaret(
        TextPosition(offset: draft.indexOf('Segunda')),
      );
      expect(second.left, start.left);
      expect(second.top, greaterThan(start.top));
      expect(
        tester.getRect(field).left - tester.getRect(composer).left,
        closeTo(14, 1),
      );
      expect(
        tester.getRect(composer).right - tester.getRect(field).right,
        closeTo(11, 1),
      );
      expect(
        tester.getRect(picker).right,
        lessThanOrEqualTo(tester.getRect(compact).left),
      );

      final original = tester.widget<ChatModelChip>(picker).menu;
      final next = original.models.firstWhere(
        (model) => model.alias != original.model,
      );
      await tester.tap(picker);
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.widgetWithText(MenuItemButton, 'Keel AI defaults'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(SubmenuButton, 'Model'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.widgetWithText(MenuItemButton, next.label));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(dock.keelAiAgent?.model, next.alias);
      expect(tester.widget<ChatModelChip>(picker).menu.model, next.alias);

      expect(tester.takeException(), isNull);
    }

    await tester.tap(compact);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(
      find.widgetWithText(PopupMenuItem<String>, 'Compact context (50%)'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(dock.keelAiAgent?.queuedMessages.single.text, '/compact');
    expect(tester.takeException(), isNull);
  });
}
