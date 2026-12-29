import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:eng_friend/features/settings/domain/entities/user_settings.dart';
import 'package:eng_friend/services/ai/ai_provider_type.dart';
import 'package:eng_friend/services/ai/model_migrations.dart';
import 'package:eng_friend/services/language/app_language.dart';
import 'package:eng_friend/di/service_providers.dart';

const _claudeKeyKey = 'claude_api_key';
const _openaiKeyKey = 'openai_api_key';
const _geminiKeyKey = 'gemini_api_key';
const _groqKeyKey = 'groq_api_key';
const _aiProviderKey = 'ai_provider';
const _nativeLanguageKey = 'native_language';
const _targetLanguageKey = 'target_language';
const _suggestionDelayKey = 'suggestion_delay';
// removed: _suggestionModeKey ('suggestion_mode') — merged into delaySec (0=immediate)
const _ttsSpeechRateKey = 'tts_speech_rate';
const _showNativeHintKey = 'show_native_hint';
const _nativeTtsEnabledKey = 'native_tts_enabled';
const _showTargetTextKey = 'show_target_text';
const _targetTtsEnabledKey = 'target_tts_enabled';
const _ttsVoiceGenderKey = 'tts_voice_gender';
const _claudeModelKey = 'claude_model_id';
const _openaiModelKey = 'openai_model_id';
const _geminiModelKey = 'gemini_model_id';
const _groqModelKey = 'groq_model_id';
const _avatarEnabledKey = 'avatar_enabled';
const _reminderEnabledKey = 'reminder_enabled';
const _reminderHourKey = 'reminder_hour';
const _reminderMinuteKey = 'reminder_minute';
const _sttPauseSecondsKey = 'stt_pause_seconds';
const _autoSendVoiceKey = 'auto_send_voice';
const _chatFontScaleKey = 'chat_font_scale';
const _freeTierDeviceIdKey = 'free_tier_device_id';
const _handsFreeEnabledKey = 'hands_free_enabled';

typedef _ApiKeys = ({String claude, String openai, String gemini, String groq});

const _ApiKeys _noKeys = (claude: '', openai: '', gemini: '', groq: '');

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

class SettingsNotifier extends StateNotifier<UserSettings> {
  final FlutterSecureStorage _secureStorage;
  final SharedPreferences _prefs;

  SettingsNotifier(this._secureStorage, this._prefs)
      : super(const UserSettings());

  Future<void> _keysLoaded = Future.value();

  /// 저장된 API 키가 [state]에 다 들어오면 끝난다. 던지지 않는다.
  /// 무료 티어는 키 없이 시작하므로 [load]보다 늦게 끝날 수 있다.
  Future<void> get keysLoaded => _keysLoaded;

  /// 복호화 실패(BadPaddingException 등)는 키스토어/저장된 데이터 불일치로
  /// 주로 안드로이드 보안 업데이트·디바이스 변경·백업 복원 후 발생.
  /// 이 경우 저장소 전체를 비워서 앱이 정상 부팅되도록 한다 (API 키 재입력 필요).
  Future<String> _safeReadKey(String key) async {
    try {
      return await _secureStorage.read(key: key) ?? '';
    } on PlatformException catch (e) {
      debugPrint('[Settings] secure storage read failed for $key: $e');
      rethrow;
    }
  }

  Future<_ApiKeys> _readApiKeys() async {
    var claude = '', openai = '', gemini = '', groq = '';
    try {
      claude = await _safeReadKey(_claudeKeyKey);
      openai = await _safeReadKey(_openaiKeyKey);
      gemini = await _safeReadKey(_geminiKeyKey);
      groq = await _safeReadKey(_groqKeyKey);
    } on PlatformException {
      debugPrint('[Settings] secure storage corrupt — wiping all entries');
      try {
        await _secureStorage.deleteAll();
      } catch (err) {
        debugPrint('[Settings] deleteAll also failed: $err');
      }
    }
    return (claude: claude, openai: openai, gemini: gemini, groq: groq);
  }

  void _applyApiKeys(_ApiKeys keys) {
    if (!mounted || keys == _noKeys) return;
    state = state.copyWith(
      claudeApiKey: keys.claude,
      openaiApiKey: keys.openai,
      geminiApiKey: keys.gemini,
      groqApiKey: keys.groq,
    );
  }

  Future<void> load() async {
    // 최초 실행 시 freeTier가 기본값 — API 키 없이 바로 사용 가능.
    var resolvedProvider = AiProviderType.values.firstWhere(
      (e) => e.name == (_prefs.getString(_aiProviderKey) ?? 'freeTier'),
      orElse: () => AiProviderType.freeTier,
    );

    // 보안 저장소의 첫 접근은 안드로이드 키스토어를 준비하느라 느리다(첫 실행은 키 생성까지).
    // 무료 티어는 키를 쓰지 않으므로 기다리지 않고, 다 읽히면 나중에 채운다.
    final readingKeys = _readApiKeys();
    final startsWithoutKeys = resolvedProvider == AiProviderType.freeTier;
    // 아래에서 결과를 잇기 전에 실패해도 처리 안 된 오류로 새지 않게 한다.
    if (startsWithoutKeys) readingKeys.ignore();
    final keys = startsWithoutKeys ? _noKeys : await readingKeys;

    final nativeLangStr = _prefs.getString(_nativeLanguageKey);
    final targetLangStr = _prefs.getString(_targetLanguageKey);
    // 마이그레이션: 이전 버전의 'suggestion_mode' = 'immediate'였으면 delay = 0,
    // 그 외(저장 없음 또는 'delayed')는 저장된 delay 또는 기본값 사용.
    final legacyMode = _prefs.getString('suggestion_mode');
    int delay = _prefs.getInt(_suggestionDelayKey) ?? 0;
    if (legacyMode == 'immediate') {
      delay = 0;
      await _prefs.setInt(_suggestionDelayKey, 0);
    }
    if (legacyMode != null) {
      await _prefs.remove('suggestion_mode');
    }
    final rate = _prefs.getDouble(_ttsSpeechRateKey) ?? 0.5;
    // 기존 show_korean_hint에서 마이그레이션
    final showNativeHint = _prefs.getBool(_showNativeHintKey)
        ?? _prefs.getBool('show_korean_hint')
        ?? true;
    final nativeTtsEnabled = _prefs.getBool(_nativeTtsEnabledKey) ?? false;
    final showTargetText = _prefs.getBool(_showTargetTextKey) ?? true;
    final targetTtsEnabled = _prefs.getBool(_targetTtsEnabledKey) ?? true;
    final genderStr = _prefs.getString(_ttsVoiceGenderKey);
    final claudeModelId = _prefs.getString(_claudeModelKey);
    final openaiModelId = _prefs.getString(_openaiModelKey);
    final geminiModelId = _prefs.getString(_geminiModelKey);
    final groqModelId = _prefs.getString(_groqModelKey);
    final avatarEnabled = _prefs.getBool(_avatarEnabledKey) ?? false;
    final reminderEnabled = _prefs.getBool(_reminderEnabledKey) ?? false;
    final reminderHour = _prefs.getInt(_reminderHourKey) ?? 20;
    final reminderMinute = _prefs.getInt(_reminderMinuteKey) ?? 0;
    final sttPauseSeconds = _prefs.getInt(_sttPauseSecondsKey) ?? 2;
    final autoSendVoice = _prefs.getBool(_autoSendVoiceKey) ?? true;
    final chatFontScale = _prefs.getDouble(_chatFontScaleKey) ?? 1.0;
    final handsFreeEnabled = _prefs.getBool(_handsFreeEnabledKey) ?? false;

    // free tier device UUID — 최초 실행 시 생성 후 영구 보관
    String freeTierDeviceId = _prefs.getString(_freeTierDeviceIdKey) ?? '';
    if (freeTierDeviceId.isEmpty) {
      freeTierDeviceId = const Uuid().v4();
      await _prefs.setString(_freeTierDeviceIdKey, freeTierDeviceId);
    }

    // 저장된 provider가 BYOK인데 키가 비어있으면 freeTier로 자동 전환.
    // 이전 버전에서 온보딩 후 키 입력 없이 종료된 케이스, 또는 adb install -r로
    // 데이터 유지된 상태에서 기본값이 바뀐 케이스 모두 커버.
    final providerKeys = {
      AiProviderType.claude: keys.claude,
      AiProviderType.openai: keys.openai,
      AiProviderType.gemini: keys.gemini,
      AiProviderType.groq: keys.groq,
    };
    final requiresKey = providerKeys[resolvedProvider];
    if (requiresKey != null && requiresKey.isEmpty) {
      resolvedProvider = AiProviderType.freeTier;
      await _prefs.setString(_aiProviderKey, resolvedProvider.name);
    }

    state = UserSettings(
      claudeApiKey: keys.claude,
      openaiApiKey: keys.openai,
      geminiApiKey: keys.gemini,
      groqApiKey: keys.groq,
      aiProvider: resolvedProvider,
      nativeLanguage: nativeLangStr != null
          ? AppLanguage.fromCode(nativeLangStr)
          : AppLanguage.korean,
      targetLanguage: targetLangStr != null
          ? AppLanguage.fromCode(targetLangStr)
          : AppLanguage.englishUS,
      suggestionDelaySec: delay,
      ttsSpeechRate: rate,
      showNativeHint: showNativeHint,
      nativeTtsEnabled: nativeTtsEnabled,
      showTargetText: showTargetText,
      targetTtsEnabled: targetTtsEnabled,
      ttsVoiceGender: genderStr == 'male'
          ? TtsVoiceGender.male
          : TtsVoiceGender.female,
      claudeModelId: claudeModelId,
      openaiModelId: openaiModelId,
      geminiModelId: geminiModelId,
      groqModelId: groqModelId,
      avatarEnabled: avatarEnabled,
      reminderEnabled: reminderEnabled,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
      sttPauseSeconds: sttPauseSeconds,
      autoSendVoice: autoSendVoice,
      chatFontScale: chatFontScale,
      freeTierDeviceId: freeTierDeviceId,
      handsFreeEnabled: handsFreeEnabled,
    );

    // 위에서 만든 state에 덮어써야 하므로 여기서 잇는다.
    if (startsWithoutKeys) {
      _keysLoaded = readingKeys.then(_applyApiKeys).catchError((Object e) {
        debugPrint('[Settings] API keys not loaded: $e');
      });
    }

    // 은퇴한 모델 ID 교정. 상태 엔드포인트가 죽어 있어도 내장 매핑은 여기서 적용된다
    // (서버 매핑은 main.dart의 _syncRemoteStatus가 나중에 다시 적용).
    // 교정 실패로 앱 시작이 막히면 본말전도라 삼킨다.
    try {
      await applyModelMigrations();
    } catch (e) {
      debugPrint('[Settings] local model migration skipped: $e');
    }
  }

  Future<void> setHandsFreeEnabled(bool value) async {
    await _prefs.setBool(_handsFreeEnabledKey, value);
    state = state.copyWith(handsFreeEnabled: value);
  }

  // 키를 쓰기 전에 _keysLoaded를 기다린다 — 뒤늦게 읽힌 옛 값이 방금 입력한 키를 덮지 않게.
  Future<void> setClaudeApiKey(String key) async {
    await _keysLoaded;
    await _secureStorage.write(key: _claudeKeyKey, value: key);
    state = state.copyWith(claudeApiKey: key);
  }

  Future<void> setOpenaiApiKey(String key) async {
    await _keysLoaded;
    await _secureStorage.write(key: _openaiKeyKey, value: key);
    state = state.copyWith(openaiApiKey: key);
  }

  Future<void> setGeminiApiKey(String key) async {
    await _keysLoaded;
    await _secureStorage.write(key: _geminiKeyKey, value: key);
    state = state.copyWith(geminiApiKey: key);
  }

  Future<void> setGroqApiKey(String key) async {
    await _keysLoaded;
    await _secureStorage.write(key: _groqKeyKey, value: key);
    state = state.copyWith(groqApiKey: key);
  }

  Future<void> setAiProvider(AiProviderType provider) async {
    await _prefs.setString(_aiProviderKey, provider.name);
    state = state.copyWith(aiProvider: provider);
  }

  Future<void> setSuggestionDelay(int seconds) async {
    final clamped = seconds.clamp(0, 15);
    await _prefs.setInt(_suggestionDelayKey, clamped);
    state = state.copyWith(suggestionDelaySec: clamped);
  }

  Future<void> setTtsSpeechRate(double rate) async {
    await _prefs.setDouble(_ttsSpeechRateKey, rate);
    state = state.copyWith(ttsSpeechRate: rate);
  }

  Future<void> setNativeLanguage(AppLanguage lang) async {
    await _prefs.setString(_nativeLanguageKey, lang.code);
    state = state.copyWith(nativeLanguage: lang);
  }

  Future<void> setTargetLanguage(AppLanguage lang) async {
    await _prefs.setString(_targetLanguageKey, lang.code);
    state = state.copyWith(targetLanguage: lang);
  }

  Future<void> setShowNativeHint(bool show) async {
    await _prefs.setBool(_showNativeHintKey, show);
    state = state.copyWith(showNativeHint: show);
  }

  Future<void> setNativeTtsEnabled(bool enabled) async {
    await _prefs.setBool(_nativeTtsEnabledKey, enabled);
    state = state.copyWith(nativeTtsEnabled: enabled);
  }

  Future<void> setShowTargetText(bool show) async {
    await _prefs.setBool(_showTargetTextKey, show);
    state = state.copyWith(showTargetText: show);
  }

  Future<void> setTargetTtsEnabled(bool enabled) async {
    await _prefs.setBool(_targetTtsEnabledKey, enabled);
    state = state.copyWith(targetTtsEnabled: enabled);
  }

  Future<void> setTtsVoiceGender(TtsVoiceGender gender) async {
    await _prefs.setString(_ttsVoiceGenderKey, gender.name);
    state = state.copyWith(ttsVoiceGender: gender);
  }

  Future<void> setModelId(AiProviderType provider, String modelId) async {
    switch (provider) {
      case AiProviderType.freeTier:
        // 고정 단일 모델 — 저장 불필요
        return;
      case AiProviderType.claude:
        await _prefs.setString(_claudeModelKey, modelId);
        state = state.copyWith(claudeModelId: modelId);
      case AiProviderType.openai:
        await _prefs.setString(_openaiModelKey, modelId);
        state = state.copyWith(openaiModelId: modelId);
      case AiProviderType.gemini:
        await _prefs.setString(_geminiModelKey, modelId);
        state = state.copyWith(geminiModelId: modelId);
      case AiProviderType.groq:
        await _prefs.setString(_groqModelKey, modelId);
        state = state.copyWith(groqModelId: modelId);
    }
  }

  /// 「죽은 model ID → 살아있는 ID」 매핑을 저장된 설정에 적용한다.
  /// [server]가 비어 있어도 앱 내장 매핑(localModelMigrations)은 항상 적용된다.
  ///
  /// BUG_HISTORY #9 대응: 제공자가 모델을 셧다운하면 그 모델을 고른 사용자는
  /// 앱을 다시 받기 전까지 대화가 안 된다. 이 경로가 있으면 Vercel 환경변수
  /// 하나만 바꿔서 이미 설치된 앱들을 앱 릴리스 없이 복구할 수 있다.
  /// 판정 규칙은 modelMigrationTarget 참고(기본값 사용자 포함, 카탈로그에 있는 대상만 저장).
  Future<void> applyModelMigrations([
    Map<String, String> server = const {},
  ]) async {
    for (final entry in <(AiProviderType, String?)>[
      (AiProviderType.claude, state.claudeModelId),
      (AiProviderType.openai, state.openaiModelId),
      (AiProviderType.gemini, state.geminiModelId),
      (AiProviderType.groq, state.groqModelId),
    ]) {
      final (provider, stored) = entry;
      final target = modelMigrationTarget(
        provider: provider,
        stored: stored,
        server: server,
      );
      if (target == null) continue;
      debugPrint('[Settings] model migration (${provider.name}): '
          '${stored ?? 'default'} -> $target');
      await setModelId(provider, target);
    }
  }

  Future<void> setAvatarEnabled(bool enabled) async {
    await _prefs.setBool(_avatarEnabledKey, enabled);
    state = state.copyWith(avatarEnabled: enabled);
  }

  Future<void> setReminderEnabled(bool enabled) async {
    await _prefs.setBool(_reminderEnabledKey, enabled);
    state = state.copyWith(reminderEnabled: enabled);
  }

  Future<void> setReminderTime(int hour, int minute) async {
    await _prefs.setInt(_reminderHourKey, hour);
    await _prefs.setInt(_reminderMinuteKey, minute);
    state = state.copyWith(reminderHour: hour, reminderMinute: minute);
  }

  Future<void> setSttPauseSeconds(int seconds) async {
    final clamped = seconds.clamp(0, 15);
    await _prefs.setInt(_sttPauseSecondsKey, clamped);
    state = state.copyWith(sttPauseSeconds: clamped);
  }

  Future<void> setAutoSendVoice(bool enabled) async {
    await _prefs.setBool(_autoSendVoiceKey, enabled);
    state = state.copyWith(autoSendVoice: enabled);
  }

  /// 핀치 제스처용 — persist=false이면 디스크 저장 없이 메모리만 갱신 (실시간 반영용),
  /// persist=true면 디스크에 저장 (제스처 종료 시).
  /// 범위: 0.5(현재 기본의 1/2) ~ 2.8(현재 최대의 2배)
  void setChatFontScale(double scale, {bool persist = true}) {
    final clamped = scale.clamp(0.5, 2.8);
    if (persist) {
      _prefs.setDouble(_chatFontScaleKey, clamped); // fire-and-forget
    }
    state = state.copyWith(chatFontScale: clamped);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, UserSettings>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsNotifier(secureStorage, prefs);
});
