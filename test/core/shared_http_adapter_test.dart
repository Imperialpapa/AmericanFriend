import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eng_friend/core/network/shared_http_adapter.dart';
import 'package:eng_friend/features/chat/domain/entities/message.dart';
import 'package:eng_friend/services/ai/free_tier/free_tier_ai_service.dart';

/// 연결을 맺는 데 오래 걸리는 망. [connected]가 끝나야 소켓이 열린다.
class _SlowNetwork extends HttpOverrides {
  final connecting = Completer<void>();
  final connected = Completer<void>();

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (uri, proxyHost, proxyPort) async {
          if (!connecting.isCompleted) {
            // 클라이언트가 이 연결 시도를 등록한 다음에 알린다.
            Timer.run(connecting.complete);
          }
          return ConnectionTask.fromSocket(
            connected.future.then((_) => Socket.connect(uri.host, uri.port)),
            () {},
          );
        };
}

/// 실제 소켓으로 확인한다. 요청마다 클라이언트 포트를 적어 두고, 포트가 같으면 같은 연결이다.
void main() {
  late HttpServer server;
  late List<int> ports;
  late Dio dio;
  late SharedHttpAdapter adapter;

  /// 스트림 응답이 첫 조각을 보낸 뒤 여기서 기다린다.
  Completer<void>? streamGate;

  setUp(() async {
    ports = [];
    streamGate = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      ports.add(request.connectionInfo!.remotePort);
      await request.drain<void>();
      final response = request.response;
      if (request.method == 'POST') {
        response.headers.contentType =
            ContentType('text', 'event-stream', charset: 'utf-8');
        response.bufferOutput = false;
        response.write('data: {"choices":[{"delta":{"content":"Hi "}}]}\n\n');
        await response.flush();
        await streamGate?.future;
        response.write('data: {"choices":[{"delta":{"content":"there"}}]}\n\n'
            'data: [DONE]\n\n');
        await response.flush();
        // 실제 서버처럼 [DONE]과 본문 끝 사이에 틈을 둔다.
        await Future<void>.delayed(const Duration(milliseconds: 50));
      } else {
        response.write('ok');
      }
      await response.close();
    });
    adapter = SharedHttpAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'))
      ..httpClientAdapter = adapter;
  });

  tearDown(() async {
    adapter.dropIdleConnections();
    await server.close(force: true);
  });

  Stream<String> turn() =>
      FreeTierAiService(baseUrl: '', deviceId: 'd', dio: dio).streamMessage(
        conversationHistory: [
          Message(
            id: '1',
            content: 'hi',
            role: MessageRole.user,
            timestamp: DateTime(2026),
          ),
        ],
        systemPrompt: 's',
        userLevel: 3,
      );

  test('3초 넘게 쉬어도 연결을 재사용한다 (Dio 기본값은 3초에 닫는다)', () async {
    await dio.get<void>('/');
    await Future<void>.delayed(const Duration(milliseconds: 3500));
    await dio.get<void>('/');
    expect(ports.toSet(), hasLength(1));
  });

  test('[DONE]에서 읽기를 끝낸 대화도 다음 턴이 같은 연결을 쓴다', () async {
    expect(await turn().join(), 'Hi there');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(await turn().join(), 'Hi there');
    expect(ports, hasLength(2));
    expect(ports.toSet(), hasLength(1));
  });

  test('dropIdleConnections 뒤에는 새 연결을 맺는다', () async {
    await dio.get<void>('/');
    adapter.dropIdleConnections();
    await dio.get<void>('/');
    expect(ports.toSet(), hasLength(2));
  });

  test('dropIdleConnections가 받고 있던 답변을 끊지 않는다', () async {
    streamGate = Completer<void>();
    final received = StringBuffer();
    final firstChunk = Completer<void>();
    final done = turn().forEach((text) {
      received.write(text);
      if (!firstChunk.isCompleted) firstChunk.complete();
    });

    await firstChunk.future;
    adapter.dropIdleConnections();
    streamGate!.complete();
    await done;
    expect(received.toString(), 'Hi there');
  });

  test('메시지를 보내자마자 앱을 떠나도 요청이 취소되지 않는다', () async {
    final network = _SlowNetwork();
    await HttpOverrides.runWithHttpOverrides(() async {
      final response = dio.get<String>('/');
      await network.connecting.future;
      adapter.dropIdleConnections(); // DNS·TCP·TLS가 아직 끝나지 않았다
      network.connected.complete();
      expect((await response).data, 'ok');

      // 그 연결은 버린 풀의 것이라 다음 요청이 이어 쓰지 않는다.
      await dio.get<void>('/');
      expect(ports.toSet(), hasLength(2));
    }, network);
  });

  test('한 서비스가 Dio를 닫아도 나머지는 계속 쓴다', () async {
    final other = Dio(dio.options)..httpClientAdapter = adapter;
    dio.close(force: true);
    expect((await other.get<String>('/')).data, 'ok');
  });
}
