import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eng_friend/features/chat/domain/entities/message.dart';
import 'package:eng_friend/services/ai/free_tier/free_tier_ai_service.dart';
import 'package:eng_friend/services/language/app_language.dart';

/// 요청 헤더를 남기고, 스트림 요청엔 SSE·나머지엔 완성 응답을 준다.
class _RecordingAdapter implements HttpClientAdapter {
  final headers = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    headers.add(Map.of(options.headers));
    if (options.responseType == ResponseType.stream) {
      return ResponseBody.fromString(
        'data: {"choices":[{"delta":{"content":"Hi"}}]}\n\ndata: [DONE]\n\n',
        200,
        headers: {
          Headers.contentTypeHeader: ['text/event-stream'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'choices': [
          {
            'message': {'content': 'Hi'}
          }
        ]
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late FreeTierAiService service;

  final history = [
    Message(
      id: '1',
      content: 'Hello',
      role: MessageRole.user,
      timestamp: DateTime(2026),
    ),
  ];

  setUp(() {
    adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(
      baseUrl: 'https://example.test',
      headers: {'x-device-id': 'device-1'},
    ))
      ..httpClientAdapter = adapter;
    service = FreeTierAiService(
        baseUrl: 'https://example.test', deviceId: 'device-1', dio: dio);
  });

  test('요청마다 x-kind를 붙이고 기본 헤더는 그대로 둔다 (서버 일별 집계)', () async {
    await service.sendMessage(
        conversationHistory: history, systemPrompt: 's', userLevel: 3);
    await service
        .streamMessage(
            conversationHistory: history, systemPrompt: 's', userLevel: 3)
        .toList();
    await service.generateSuggestions(
      conversationHistory: history,
      userLevel: 3,
      nativeLanguage: AppLanguage.korean,
      targetLanguage: AppLanguage.englishUS,
    );
    await service.assessLevel(
      recentMessages: history,
      nativeLanguage: AppLanguage.korean,
      targetLanguage: AppLanguage.englishUS,
    );
    // 'Hi'는 발음 JSON이 아니라 파싱에서 던진다 — 헤더만 본다.
    await expectLater(
        service.evaluatePronunciation(prompt: 'p'), throwsA(anything));

    expect(adapter.headers.map((h) => h['x-kind']),
        ['chat', 'chat', 'suggest', 'level', 'pron']);
    expect(adapter.headers.map((h) => h['x-device-id']).toSet(), {'device-1'});
  });
}
