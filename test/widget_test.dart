import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_maslahat_app/src/ai_state.dart';
import 'package:ai_maslahat_app/src/l10n.dart';
import 'package:ai_maslahat_app/src/screens/ai_screen.dart';
import 'package:ai_maslahat_app/src/services/voice_session.dart';

/// Pumps the advisor screen wired to [state], the way `main.dart` does.
Future<void> _pump(WidgetTester tester, AiState state) async {
  await tester.pumpWidget(MaterialApp(
    home: AnimatedBuilder(
      animation: state,
      builder: (context, _) => AiScreen(state: state),
    ),
  ));
}

void main() {
  testWidgets('opens straight into the advisor, inviting a question',
      (tester) async {
    final state = AiState();
    addTearDown(state.dispose);
    await _pump(tester, state);

    const t = Tr(Lang.uz);
    expect(find.text(t.appTitle), findsOneWidget);
    expect(find.text(t.aiIntro), findsOneWidget);
    expect(find.text(t.aiTapToSpeak), findsOneWidget);
    // The quick questions are the fastest way in and must be there at launch.
    expect(find.text(t.quickQuestions.first), findsOneWidget);
  });

  testWidgets('the language switch retranslates the screen', (tester) async {
    final state = AiState();
    addTearDown(state.dispose);
    await _pump(tester, state);

    await tester.tap(find.text(Lang.ru.label));
    await tester.pump();

    expect(find.text(const Tr(Lang.ru).aiIntro), findsOneWidget);
    expect(find.text(const Tr(Lang.uz).aiIntro), findsNothing);
  });

  testWidgets('a live exchange is shown as a transcript', (tester) async {
    final live = VoiceSession();
    final state = AiState(live: live);
    addTearDown(state.dispose);
    await _pump(tester, state);

    live.emit(const VoiceEvent(VoiceEventType.state, 'listening'));
    live.emit(const VoiceEvent(VoiceEventType.question, 'Qabul kunlari qachon?'));
    live.emit(const VoiceEvent(VoiceEventType.answer, 'Dushanbadan jumagacha.'));
    await tester.pump();

    expect(find.text(const Tr(Lang.uz).aiListening), findsOneWidget);
    expect(find.text('Qabul kunlari qachon?'), findsOneWidget);
    expect(find.text('Dushanbadan jumagacha.'), findsOneWidget);
    // The intro steps aside once there is something to read.
    expect(find.text(const Tr(Lang.uz).aiIntro), findsNothing);
  });
}
