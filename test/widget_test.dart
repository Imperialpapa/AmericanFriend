// 광고 플러그인의 채널은 전용 코덱을 써서, 가짜로 받으려면 내부 채널 객체가 필요하다.
// ignore_for_file: implementation_imports
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:eng_friend/core/widgets/banner_ad_widget.dart';
import 'package:eng_friend/di/service_providers.dart';
import 'package:eng_friend/features/chat/domain/entities/message.dart';
import 'package:eng_friend/features/chat/presentation/providers/chat_provider.dart';
import 'package:eng_friend/features/chat/presentation/screens/chat_screen.dart';
import 'package:eng_friend/features/chat/presentation/widgets/message_bubble.dart';
import 'package:eng_friend/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:eng_friend/features/settings/presentation/providers/settings_provider.dart';
import 'package:eng_friend/features/voice/presentation/providers/voice_provider.dart';
import 'package:eng_friend/main.dart';
import 'package:eng_friend/services/ads/ads_initializer.dart';
import 'package:eng_friend/services/ai/ai_service.dart';
import 'package:eng_friend/services/audio/audio_focus_service.dart';
import 'package:eng_friend/services/local_db/app_database.dart'
    show AppDatabase, Conversation, MissionCompletion;

/// 키스토어를 준비하는 동안(= [ready]가 끝날 때까지) 응답이 없는 기기.
class _SlowStorage implements FlutterSecureStorage {
  final ready = Completer<void>();

  @override
  dynamic noSuchMethod(Invocation invocation) => invocation.memberName == #read
      ? ready.future.then<String?>((_) => 'saved-key')
      : super.noSuchMethod(invocation);
}

class _FakeStt implements SpeechToText {
  @override
  dynamic noSuchMethod(Invocation invocation) => switch (invocation.memberName) {
        #initialize => Future<bool>.value(true),
        #locales => Future<List<LocaleName>>.value(const []),
        #stop => Future<void>.value(),
        _ => super.noSuchMethod(invocation),
      };
}

class _FakeTts implements FlutterTts {
  @override
  dynamic noSuchMethod(Invocation invocation) => switch (invocation.memberName) {
        #setCompletionHandler || #setCancelHandler || #setErrorHandler => null,
        #speak || #stop => Future<dynamic>.value(1),
        _ => super.noSuchMethod(invocation),
      };
}

class _FakeAudioFocus extends Fake implements AudioFocusService {
  @override
  Future<void> initialize({
    required void Function() onInterrupted,
    required void Function() onInterruptionEnded,
  }) async {}

  @override
  Future<void> activate() async {}

  @override
  Future<void> deactivate() async {}
}

class _FakeDb implements AppDatabase {
  @override
  dynamic noSuchMethod(Invocation invocation) => switch (invocation.memberName) {
        #getDailyActivity || #getYesterdayActivity => Future<Null>.value(),
        #getAllMissionCompletions =>
          Future<List<MissionCompletion>>.value(const []),
        #createConversation => Future<Conversation>.value(Conversation(
            id: '1',
            title: '',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          )),
        _ => Future<void>.value(),
      };
}

class _FakeAi extends Fake implements AiService {
  @override
  Stream<String> streamMessage({
    required List<Message> conversationHistory,
    required String systemPrompt,
    required int userLevel,
  }) =>
      Stream.fromIterable(['Nice to ', 'meet you!']);
}

/// 앱을 통째로 띄운다. 플러그인만 가짜이고 화면·상태는 실제 코드다.
void main() {
  late _SlowStorage storage;

  setUp(() {
    // 광고 SDK 초기화는 네트워크에 따라 최대 30초까지 응답이 없다.
    AdsInitializer.waitForFirstFrame = () async {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            instanceManager.channel, (_) => Completer<Object?>().future);
  });

  tearDown(() {
    AdsInitializer.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instanceManager.channel, null);
  });

  Future<ProviderContainer> launch(
    WidgetTester tester, {
    Map<String, Object> prefsValues = const {'onboarding_complete': true},
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(prefsValues);
    final prefs = await SharedPreferences.getInstance();
    storage = _SlowStorage();
    // 테스트 바인딩은 이미 한 프레임을 그린 상태다. 되돌려야 deferFirstFrame이 실제처럼 동작한다.
    tester.binding.resetFirstFrameSent();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        secureStorageProvider.overrideWithValue(storage),
        speechToTextProvider.overrideWithValue(_FakeStt()),
        flutterTtsProvider.overrideWithValue(_FakeTts()),
        audioFocusServiceProvider.overrideWithValue(_FakeAudioFocus()),
        appDatabaseProvider.overrideWithValue(_FakeDb()),
        appStatusProvider.overrideWith((ref) async => null),
        aiServiceProvider.overrideWithValue(_FakeAi()),
      ],
      child: const AppLoader(),
    ));
    // 실제 바인딩은 allowFirstFrame이 스스로 그리지만 테스트 바인딩은 직접 그려야 한다.
    await tester.pump();
    return ProviderScope.containerOf(tester.element(find.byType(AppLoader)));
  }

  testWidgets('광고 SDK와 보안 저장소가 응답하지 않아도 첫 프레임부터 대화 화면이 뜬다',
      (tester) async {
    await launch(tester);
    expect(tester.binding.sendFramesToEngine, isTrue);
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('설정을 읽는 동안은 네이티브 스플래시를 그대로 둔다', (tester) async {
    await launch(tester, prefsValues: const {
      'onboarding_complete': true,
      'ai_provider': 'claude',
    });
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.sendFramesToEngine, isFalse);

    storage.ready.complete();
    await tester.pump(); // 읽기가 끝나고
    await tester.pump(); // 그 결과로 첫 화면을 그린다
    expect(tester.binding.sendFramesToEngine, isTrue);
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('설정을 못 읽어도 스플래시에 갇히지 않고 오류 화면을 보여준다', (tester) async {
    await launch(tester, prefsValues: const {
      'onboarding_complete': true,
      'ai_provider': 'claude',
    });
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(tester.binding.sendFramesToEngine, isTrue);
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.textContaining('TimeoutException'), findsOneWidget);
  });

  testWidgets('첫 실행은 첫 프레임부터 온보딩이 뜬다', (tester) async {
    await launch(tester, prefsValues: const {});
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('메시지를 보내면 답이 뜬다', (tester) async {
    final container = await launch(tester);
    await tester.enterText(find.byType(TextField), 'Hello Alex');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(container.read(chatProvider).error, isNull);
    expect(find.textContaining('Hello Alex'), findsWidgets);
    expect(find.textContaining('Nice to meet you!', findRichText: true),
        findsWidgets);
  });

  testWidgets('키보드가 움직이는 동안 말풍선을 다시 만들지 않고, 배너는 숨긴다', (tester) async {
    final container = await launch(tester);
    unawaited(container.read(chatProvider.notifier).sendMessage('Hello Alex'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    MessageBubble bubble() =>
        tester.widget<MessageBubble>(find.byType(MessageBubble).first);
    bool bannerVisible() =>
        tester.widget<BannerAdWidget>(find.byType(BannerAdWidget)).visible;

    final before = bubble();
    expect(bannerVisible(), isTrue);

    for (final height in [120.0, 480.0, 900.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: height);
      await tester.pump();
      expect(bubble(), same(before));
      expect(bannerVisible(), isFalse);
    }

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(bubble(), same(before));
    expect(bannerVisible(), isTrue);
  });
}
