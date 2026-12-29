import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:eng_friend/features/settings/presentation/providers/settings_provider.dart';
import 'package:eng_friend/services/ai/ai_provider_type.dart';

class _FakeStorage extends Fake implements FlutterSecureStorage {
  _FakeStorage([Map<String, String>? values]) : values = {...?values};

  final Map<String, String> values;

  /// 끝날 때까지 읽기가 멈춘다 — 키스토어를 준비 중인 기기.
  Completer<void>? gate;
  Object? readError;
  int wipes = 0;

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    await gate?.future;
    final error = readError;
    if (error != null) throw error;
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values[key] = value!;
  }

  @override
  Future<void> deleteAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    wipes++;
    values.clear();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  Future<SettingsNotifier> notifierWith(
    _FakeStorage storage, [
    Map<String, Object> prefsValues = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    prefs = await SharedPreferences.getInstance();
    return SettingsNotifier(storage, prefs);
  }

  group('무료 티어', () {
    test('보안 저장소가 멈춰 있어도 바로 시작하고, 키는 읽히는 대로 채운다', () async {
      final storage = _FakeStorage({'claude_api_key': 'saved'})
        ..gate = Completer<void>();
      final notifier = await notifierWith(storage, {'chat_font_scale': 1.4});

      await notifier.load().timeout(const Duration(seconds: 1));
      expect(notifier.state.aiProvider, AiProviderType.freeTier);
      expect(notifier.state.hasWorkingCredentials, isTrue);
      expect(notifier.state.chatFontScale, 1.4);
      expect(notifier.state.claudeApiKey, isEmpty);

      storage.gate!.complete();
      await notifier.keysLoaded;
      expect(notifier.state.claudeApiKey, 'saved');
      expect(notifier.state.chatFontScale, 1.4);
    });

    test('키를 읽는 도중 새 키를 입력하면 새 키가 남는다', () async {
      final storage = _FakeStorage({'gemini_api_key': 'old'})
        ..gate = Completer<void>();
      final notifier = await notifierWith(storage);
      await notifier.load();

      final saving = notifier.setGeminiApiKey('new');
      storage.gate!.complete();
      await saving;

      expect(notifier.state.geminiApiKey, 'new');
      expect(storage.values['gemini_api_key'], 'new');
    });

    test('저장소가 깨졌으면 비우고 계속한다', () async {
      final storage = _FakeStorage({'claude_api_key': 'x'})
        ..readError = PlatformException(code: 'BadPaddingException');
      final notifier = await notifierWith(storage);

      await notifier.load();
      await notifier.keysLoaded;
      expect(storage.wipes, 1);
      expect(notifier.state.hasWorkingCredentials, isTrue);
    });

    test('뒤에서 읽다 난 다른 오류는 앱으로 새지 않는다', () async {
      final storage = _FakeStorage()..readError = StateError('no plugin');
      // 첫 실행은 기기 ID를 저장하느라 load가 한 번 쉰다. 그 사이 실패해도 마찬가지여야 한다.
      final notifier = await notifierWith(storage);

      await notifier.load();
      await expectLater(notifier.keysLoaded, completes);
      expect(notifier.state.hasWorkingCredentials, isTrue);
    });
  });

  group('본인 API 키', () {
    test('키를 읽은 뒤에 시작한다', () async {
      final storage = _FakeStorage({'claude_api_key': 'saved'})
        ..gate = Completer<void>();
      final notifier = await notifierWith(storage, {'ai_provider': 'claude'});

      var loaded = false;
      final loading = notifier.load().then((_) => loaded = true);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(loaded, isFalse);

      storage.gate!.complete();
      await loading;
      expect(notifier.state.aiProvider, AiProviderType.claude);
      expect(notifier.state.activeApiKey, 'saved');
    });

    test('키가 비어 있으면 무료 티어로 바꾸고 저장한다', () async {
      final notifier =
          await notifierWith(_FakeStorage(), {'ai_provider': 'groq'});

      await notifier.load();
      expect(notifier.state.aiProvider, AiProviderType.freeTier);
      expect(prefs.getString('ai_provider'), 'freeTier');
    });
  });
}
