import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:eng_friend/features/chat/presentation/providers/chat_provider.dart';
import 'package:eng_friend/features/settings/domain/entities/user_settings.dart';
import 'package:eng_friend/features/voice/domain/entities/voice_state.dart';
import 'package:eng_friend/features/voice/presentation/providers/voice_provider.dart';
import 'package:eng_friend/services/audio/audio_focus_service.dart';
import 'package:eng_friend/services/pipeline/tts_queue.dart';

/// Android 13+에서 기기 내장 인식이 없을 때의 speech_to_text: locales()가 응답을 안 준다.
class _HangingLocalesStt implements SpeechToText {
  @override
  dynamic noSuchMethod(Invocation invocation) => switch (invocation.memberName) {
        #initialize => Future<bool>.value(true),
        #locales => Completer<List<LocaleName>>().future,
        #stop => Future<void>.value(),
        _ => super.noSuchMethod(invocation),
      };
}

class _FakeTtsQueue extends Fake implements TtsQueue {
  final states = StreamController<TtsQueueState>.broadcast();

  @override
  Stream<TtsQueueState> get stateStream => states.stream;
}

class _FakeAudioFocus extends Fake implements AudioFocusService {
  bool initialized = false;

  @override
  Future<void> initialize({
    required void Function() onInterrupted,
    required void Function() onInterruptionEnded,
  }) async =>
      initialized = true;

  @override
  Future<void> activate() async {}

  @override
  Future<void> deactivate() async {}
}

class _FakeChat extends Fake implements ChatNotifier {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('locales()가 끝나지 않는 기기에서도 TTS 상태와 오디오 포커스를 받는다 (BUG #14)',
      () async {
    final tts = _FakeTtsQueue();
    final audioFocus = _FakeAudioFocus();
    final voice = VoiceNotifier(
      _HangingLocalesStt(),
      tts,
      _FakeChat(),
      audioFocus,
      getSettings: () => const UserSettings(),
    );

    await voice.initialize().timeout(const Duration(seconds: 1));
    expect(voice.state.sttAvailable, isTrue);
    expect(audioFocus.initialized, isTrue);

    tts.states.add(TtsQueueState.speaking);
    await pumpEventQueue();
    expect(voice.state.status, VoiceStatus.speaking);

    tts.states.add(TtsQueueState.turnDone);
    await pumpEventQueue();
    expect(voice.state.status, VoiceStatus.idle);

    voice.dispose();
    await tts.states.close();
  });
}
