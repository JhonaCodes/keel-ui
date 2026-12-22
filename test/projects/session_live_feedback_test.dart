import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/agent_tool_activity.dart';
import 'package:keel_core/modules/projects/model/session.dart';
import 'package:keel_core/modules/projects/model/session_live_turn.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_live_line.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/reasoning_panel.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_live_turn_strip.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';

void main() {
  testWidgets('open turn distinguishes awaiting output, reasoning and tools', (
    tester,
  ) async {
    final member = AgentProfile(
      id: 'agent',
      name: 'expert',
      role: 'Expert',
      systemPrompt: '',
      model: 'sonnet',
      effort: 'normal',
      createdAt: DateTime(2026),
    );
    final state = ValueNotifier(const SessionLiveTurn(profileId: 'agent'));

    // The strip draws what the ViewModel resolves, so the raw turn goes
    // through it: the mapping is part of what this test covers.
    SessionLiveTurnView viewOf(SessionLiveTurn turn) =>
        SessionThreadService.instance.notifier.channelOf(
          Session(
            id: 'session',
            title: '',
            createdAt: DateTime(2026),
            isRunning: true,
            liveTurn: turn,
          ),
          [member],
          unknownAuthor: '?',
        ).liveTurn!;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ValueListenableBuilder<SessionLiveTurn>(
            valueListenable: state,
            builder: (context, turn, child) =>
                SessionLiveTurnStrip(turn: viewOf(turn)),
          ),
        ),
      ),
    );

    // The live line reads «status N s · activity».
    String line() => tester
        .widget<Text>(
          find.descendant(
            of: find.byType(ChatLiveLine),
            matching: find.byType(Text),
          ),
        )
        .data!;

    expect(line(), matches(RegExp(r'^Awaiting provider output… \d+ s$')));
    expect(find.text('expert'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.bySemanticsLabel('Turn open'), findsOneWidget);
    expect(find.byType(ReasoningPanel), findsNothing);

    state.value = state.value.copyWith(reasoning: 'Inspecting evidence');
    await tester.pump();
    expect(line(), matches(RegExp(r'^thinking… \d+ s$')));
    expect(find.byType(ReasoningPanel), findsOneWidget);

    final activity = AgentToolActivity.fromToolUse('Read', {
      'file_path': 'lib/main.dart',
    });
    state.value = state.value.copyWith(phase: .working, activity: activity);
    await tester.pump();
    expect(activity.label, isNotEmpty);
    expect(line(), startsWith('working… '));
    expect(line(), endsWith(' · ${activity.label}'));

    state.value = state.value.copyWith(
      phase: .writing,
      clearActivity: true,
      clearReasoning: true,
    );
    await tester.pump();
    expect(line(), matches(RegExp(r'^writing… \d+ s$')));
    expect(find.byType(ReasoningPanel), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
    expect(tester.takeException(), isNull);
  });
}
