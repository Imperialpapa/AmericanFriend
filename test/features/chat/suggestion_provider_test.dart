import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:eng_friend/di/service_providers.dart';
import 'package:eng_friend/features/chat/domain/entities/message.dart';
import 'package:eng_friend/features/chat/domain/entities/suggestion.dart';
import 'package:eng_friend/features/chat/presentation/providers/chat_provider.dart';
import 'package:eng_friend/features/chat/presentation/providers/suggestion_provider.dart';
import 'package:eng_friend/features/chat/presentation/widgets/suggestion_chips.dart';
import 'package:eng_friend/l10n/app_localizations.dart';
import 'package:eng_friend/services/ai/ai_service.dart';
import 'package:eng_friend/services/language/app_language.dart';

class _FakeAi implements AiService {
  final calls = <List<Message>>[];
  List<Suggestion> result = const [Suggestion(text: 'Sounds good!')];

  /// 설정하면 응답을 테스트가 직접 끝낸다.
  Completer<List<Suggestion>>? pending;

  @override
  Future<List<Suggestion>> generateSuggestions({
    required List<Message> conversationHistory,
    required int userLevel,
    required AppLanguage nativeLanguage,
    required AppLanguage targetLanguage,
    int count = 2,
    String? lastAiMessage,
  }) {
    calls.add(conversationHistory);
    return pending?.future ?? Future.value(result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeChat implements ChatNotifier {
  final sent = <String>[];

  @override
  Future<void> sendMessage(String text) async => sent.add(text);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Message _msg(int i) => Message(
      id: '$i',
      content: i.isEven ? 'q$i' : 'a$i',
      role: i.isEven ? MessageRole.user : MessageRole.assistant,
      timestamp: DateTime(2026),
    );

/// i개 메시지(user부터 번갈아)가 쌓인 대화.
List<Message> _history(int n) => [for (var i = 0; i < n; i++) _msg(i)];

ChatState _typing(int n, {String conversationId = 'c1'}) => ChatState(
      messages: _history(n),
      isAiTyping: true,
      conversationId: conversationId,
    );

ChatState _done(int n, {String conversationId = 'c1', String? error}) =>
    ChatState(
      messages: _history(n),
      conversationId: conversationId,
      error: error,
    );

void main() {
  late _FakeAi ai;
  late _FakeChat chat;
  var onDemand = false;
  var delaySec = 0;

  SuggestionNotifier create() => SuggestionNotifier(
        chat,
        getAiService: () => ai,
        getNativeLanguage: () => AppLanguage.korean,
        getTargetLanguage: () => AppLanguage.englishUS,
        getDelaySec: () => delaySec,
        getUserLevel: () => 3,
        isOnDemand: () => onDemand,
      );

  /// 사용자 메시지 n번째를 보내고 AI 답변이 끝난 직후까지.
  void finishTurn(SuggestionNotifier n, int userIndex, {String? error}) {
    n.onChatStateChanged(_typing(userIndex + 1));
    n.onChatStateChanged(_done(userIndex + 2, error: error));
  }

  setUp(() {
    ai = _FakeAi();
    chat = _FakeChat();
    onDemand = false;
    delaySec = 0;
  });

  test('본인 키: 답변이 끝나면 바로 가져온다', () async {
    final n = create();
    finishTurn(n, 0);
    await pumpEventQueue();

    expect(ai.calls, hasLength(1));
    expect(n.state.suggestions.single.text, 'Sounds good!');
    expect(n.state.canRequest, isFalse);
    n.dispose();
  });

  test('무료 티어: 버튼을 누를 때만 가져온다 (A-12)', () async {
    onDemand = true;
    final n = create();
    finishTurn(n, 0);
    await pumpEventQueue();

    expect(ai.calls, isEmpty);
    expect(n.state.canRequest, isTrue);

    await n.requestSuggestions();
    expect(ai.calls, hasLength(1));
    expect(n.state.suggestions, hasLength(1));
    expect(n.state.canRequest, isFalse);

    await n.requestSuggestions(); // 이미 받았으면 다시 부르지 않는다
    expect(ai.calls, hasLength(1));
    n.dispose();
  });

  test('무료 티어: 빈 결과면 버튼을 다시 보여 준다', () async {
    onDemand = true;
    ai.result = const [];
    final n = create();
    finishTurn(n, 0);

    await n.requestSuggestions();
    expect(n.state.suggestions, isEmpty);
    expect(n.state.canRequest, isTrue);
    n.dispose();
  });

  test('제안 요청에는 최근 6개만 싣는다 (A-10)', () async {
    onDemand = true;
    final n = create();
    finishTurn(n, 10); // 12개

    await n.requestSuggestions();
    final sent = ai.calls.single;
    expect(sent, hasLength(6));
    expect(sent.first.role, MessageRole.user);
    expect(sent.last.content, 'a11');
    n.dispose();
  });

  test('다음 답변이 시작되면 늦게 온 제안은 버린다', () async {
    final n = create();
    final slow = Completer<List<Suggestion>>();
    ai.pending = slow;
    finishTurn(n, 0);
    expect(n.state.isLoading, isTrue);

    n.onChatStateChanged(_typing(3));
    expect(n.state.isLoading, isFalse);

    slow.complete(const [Suggestion(text: 'stale')]);
    await pumpEventQueue();
    expect(n.state.suggestions, isEmpty);
    n.dispose();
  });

  test('다른 대화로 바뀌면 버튼을 지운다', () {
    onDemand = true;
    final n = create();
    finishTurn(n, 0);
    expect(n.state.canRequest, isTrue);

    n.onChatStateChanged(const ChatState(conversationId: 'c2'));
    expect(n.state.canRequest, isFalse);
    n.dispose();
  });

  test('오류로 끝난 답변 뒤에는 제안도 버튼도 없다', () async {
    onDemand = true;
    final n = create();
    finishTurn(n, 0, error: 'boom');
    await pumpEventQueue();

    expect(ai.calls, isEmpty);
    expect(n.state.canRequest, isFalse);
    n.dispose();
  });

  test('제안을 고르면 그 문장을 보내고 비운다', () async {
    final n = create();
    finishTurn(n, 0);
    await pumpEventQueue();

    n.selectSuggestion(n.state.suggestions.single);
    expect(chat.sent, ['Sounds good!']);
    expect(n.state.suggestions, isEmpty);
    n.dispose();
  });

  testWidgets('대기 시간: 그 전에 다음 답변이 시작되면 요청하지 않는다', (tester) async {
    delaySec = 3;
    final n = create();
    finishTurn(n, 0);
    await tester.pump(const Duration(seconds: 1));
    n.onChatStateChanged(_typing(3));
    await tester.pump(const Duration(seconds: 5));
    expect(ai.calls, isEmpty);

    n.onChatStateChanged(_done(4));
    await tester.pump(const Duration(seconds: 3));
    expect(ai.calls, hasLength(1));
    n.dispose();
  });

  testWidgets('무료 티어 화면: 버튼을 누르면 제안 칩으로 바뀐다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    onDemand = true;
    final n = create();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        suggestionProvider.overrideWith((ref) => n),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: SuggestionChips()),
      ),
    ));
    expect(find.text('Show suggestions'), findsNothing);

    finishTurn(n, 0);
    await tester.pump();
    expect(find.text('Show suggestions'), findsOneWidget);
    expect(ai.calls, isEmpty);

    await tester.tap(find.text('Show suggestions'));
    await tester.pump();
    await tester.pump();
    expect(ai.calls, hasLength(1));
    expect(find.text('Show suggestions'), findsNothing);
    expect(find.text('Sounds good!'), findsOneWidget);
  });
}
