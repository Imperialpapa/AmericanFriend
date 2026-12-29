import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eng_friend/features/chat/domain/entities/message.dart' show MessageRole;
import 'package:eng_friend/features/chat/domain/entities/suggestion.dart';
import 'package:eng_friend/features/chat/presentation/providers/chat_provider.dart';
import 'package:eng_friend/core/constants/level_constants.dart';
import 'package:eng_friend/features/settings/presentation/providers/settings_provider.dart';
import 'package:eng_friend/di/service_providers.dart';
import 'package:eng_friend/services/ai/ai_provider_type.dart';
import 'package:eng_friend/services/ai/ai_service.dart';
import 'package:eng_friend/services/language/app_language.dart';

class SuggestionState {
  final List<Suggestion> suggestions;
  final bool isLoading;

  /// 자동으로 가져오지 않는 차례 — '추천 문장 보기' 버튼을 보여 준다.
  final bool canRequest;

  const SuggestionState({
    this.suggestions = const [],
    this.isLoading = false,
    this.canRequest = false,
  });

  SuggestionState copyWith({
    List<Suggestion>? suggestions,
    bool? isLoading,
    bool? canRequest,
  }) {
    return SuggestionState(
      suggestions: suggestions ?? this.suggestions,
      isLoading: isLoading ?? this.isLoading,
      canRequest: canRequest ?? this.canRequest,
    );
  }
}

class SuggestionNotifier extends StateNotifier<SuggestionState> {
  final AiService Function() _getAiService;
  final ChatNotifier _chatNotifier;
  final AppLanguage Function() _getNativeLanguage;
  final AppLanguage Function() _getTargetLanguage;
  final int Function() _getDelaySec;
  final int Function() _getUserLevel;
  final bool Function() _isOnDemand;
  Timer? _delayTimer;
  bool _wasAiTyping = false;
  String? _conversationId;

  /// 제안을 만들 대화 — AI 답변이 끝난 시점. 버튼을 누를 때 쓴다.
  ChatState? _userTurn;

  /// 차례가 바뀔 때마다 올린다. 늦게 온 응답이 새 답변 아래 붙지 않게 한다.
  int _generation = 0;

  SuggestionNotifier(
    this._chatNotifier, {
    required AiService Function() getAiService,
    required AppLanguage Function() getNativeLanguage,
    required AppLanguage Function() getTargetLanguage,
    required int Function() getDelaySec,
    required int Function() getUserLevel,
    required bool Function() isOnDemand,
  })  : _getAiService = getAiService,
        _getNativeLanguage = getNativeLanguage,
        _getTargetLanguage = getTargetLanguage,
        _getDelaySec = getDelaySec,
        _getUserLevel = getUserLevel,
        _isOnDemand = isOnDemand,
        super(const SuggestionState());

  /// chatProvider의 상태 변화를 감지하여 호출
  void onChatStateChanged(ChatState chatState) {
    // 새 답변이 시작됐거나 다른 대화로 바뀌면 이전 제안은 맞지 않는다.
    if ((chatState.isAiTyping && !_wasAiTyping) ||
        chatState.conversationId != _conversationId) {
      _reset();
    }
    // AI가 타이핑을 끝냈을 때 = 사용자 차례
    if (_wasAiTyping && !chatState.isAiTyping && chatState.error == null) {
      _triggerSuggestion(chatState);
    }
    _wasAiTyping = chatState.isAiTyping;
    _conversationId = chatState.conversationId;
  }

  void _triggerSuggestion(ChatState chatState) {
    _reset();
    _userTurn = chatState;

    if (_isOnDemand()) {
      state = const SuggestionState(canRequest: true);
      return;
    }

    final delay = _getDelaySec();
    if (delay <= 0) {
      _fetchSuggestions(chatState);
    } else {
      _delayTimer = Timer(Duration(seconds: delay), () {
        _fetchSuggestions(chatState);
      });
    }
  }

  /// '추천 문장 보기'를 눌렀을 때
  Future<void> requestSuggestions() async {
    final chatState = _userTurn;
    if (chatState == null || !state.canRequest) return;
    await _fetchSuggestions(chatState, retryOnEmpty: true);
  }

  /// [retryOnEmpty]: 빈 결과면 버튼을 다시 보여 준다 — 눌렀는데 아무것도 없이
  /// 사라지면 다시 시도할 방법이 없다.
  Future<void> _fetchSuggestions(
    ChatState chatState, {
    bool retryOnEmpty = false,
  }) async {
    final generation = _generation;
    state = const SuggestionState(isLoading: true);

    // 마지막 AI 메시지 추출
    String? lastAiMsg;
    for (int i = chatState.messages.length - 1; i >= 0; i--) {
      if (chatState.messages[i].role == MessageRole.assistant) {
        lastAiMsg = chatState.messages[i].content;
        break;
      }
    }

    var suggestions = const <Suggestion>[];
    try {
      suggestions = await _getAiService().generateSuggestions(
        conversationHistory:
            recentHistory(chatState.messages, suggestionHistoryWindow),
        userLevel: _getUserLevel(),
        nativeLanguage: _getNativeLanguage(),
        targetLanguage: _getTargetLanguage(),
        lastAiMessage: lastAiMsg,
      );
    } catch (_) {}
    if (!mounted || generation != _generation) return;
    state = SuggestionState(
      suggestions: suggestions,
      canRequest: retryOnEmpty && suggestions.isEmpty,
    );
  }

  /// 제안을 선택했을 때
  void selectSuggestion(Suggestion suggestion) {
    _reset();
    _chatNotifier.sendMessage(suggestion.text);
  }

  /// 사용자가 직접 타이핑 시작 → 제안 취소
  void cancelSuggestion() => _reset();

  /// 기다리던 타이머·요청을 버리고 비운다.
  void _reset() {
    _delayTimer?.cancel();
    _delayTimer = null;
    _generation++;
    _userTurn = null;
    state = const SuggestionState();
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    super.dispose();
  }
}

final suggestionProvider =
    StateNotifierProvider<SuggestionNotifier, SuggestionState>((ref) {
  final chatNotifier = ref.watch(chatProvider.notifier);

  final notifier = SuggestionNotifier(
    chatNotifier,
    getAiService: () => ref.read(aiServiceProvider),
    getNativeLanguage: () => ref.read(settingsProvider).nativeLanguage,
    getTargetLanguage: () => ref.read(settingsProvider).targetLanguage,
    getDelaySec: () => ref.read(settingsProvider).suggestionDelaySec,
    getUserLevel: () {
      // levelProvider 직접 read 시 chatProvider와의 순환 의존성 위험.
      // SharedPreferences를 single source of truth로 사용 (chat_provider와 동일 패턴).
      final prefs = ref.read(sharedPreferencesProvider);
      return prefs.getInt('user_level') ?? LevelConstants.defaultLevel;
    },
    // 무료 티어는 요청 하나가 하루 한도 1회다. 답변마다 자동으로 가져오면 하루에
    // 할 수 있는 대화가 절반 아래로 준다 — 버튼을 눌렀을 때만(tobe A-12).
    isOnDemand: () =>
        ref.read(settingsProvider).aiProvider == AiProviderType.freeTier,
  );

  // chatProvider 상태 변화 감지
  ref.listen<ChatState>(chatProvider, (prev, next) {
    notifier.onChatStateChanged(next);
  });

  return notifier;
});
