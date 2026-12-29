import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// [SharedHttpAdapter]를 쓰는 Dio.
Dio pooledDio(BaseOptions options) =>
    Dio(options)..httpClientAdapter = SharedHttpAdapter.instance;

/// AI 제공자와 앱 서버 요청이 함께 쓰는 연결 풀.
///
/// Dio 기본 어댑터는 쉬는 연결을 3초 만에 닫는다. 답을 듣고 다시 말하기까지는 보통 그보다 길어서
/// 거의 모든 턴이 DNS·TCP·TLS를 새로 맺었다(PC 유선 실측 약 0.2초, 모바일망은 더 길다).
/// 풀을 나눠 쓰므로 시작 때 상태를 조회하며 맺은 연결을 첫 대화가 이어받는다.
class SharedHttpAdapter implements HttpClientAdapter {
  SharedHttpAdapter({this.idleTimeout = const Duration(seconds: 45)});

  static final SharedHttpAdapter instance = SharedHttpAdapter();

  /// 서버가 먼저 끊는 시간보다 짧아야 한다 — 막 끊긴 연결로 보낸 요청은 실패한다.
  /// 2026-12-22 확인: Vercel·Groq·OpenAI·Anthropic·Google 모두 50초 쉰 연결을 받아 줬다.
  final Duration idleTimeout;

  late _Pool _pool = _Pool(idleTimeout);

  /// 쉬는 연결만 버린다. 이미 보낸 요청은 끝까지 간다.
  ///
  /// 앱이 백그라운드에 있으면 프로세스가 얼어 서버가 끊은 것을 모른다. 돌아와서 그 연결로 보내면
  /// 요청이 실패하거나 타임아웃까지 멈춘다 — 화면을 떠날 때 미리 버린다(app.dart).
  void dropIdleConnections() {
    final old = _pool;
    _pool = _Pool(idleTimeout);
    old.retire();
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _pool.fetch(options, requestStream, cancelFuture);

  /// 여러 서비스가 함께 쓴다. 한 Dio를 닫아도 나머지가 끊기면 안 된다.
  @override
  void close({bool force = false}) {}
}

class _Pool {
  _Pool(Duration idleTimeout)
      : _adapter = IOHttpClientAdapter(
          createHttpClient: () => HttpClient()..idleTimeout = idleTimeout,
        );

  final IOHttpClientAdapter _adapter;
  int _awaitingResponse = 0;
  bool _retired = false;

  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    _awaitingResponse++;
    try {
      return await _adapter.fetch(options, requestStream, cancelFuture);
    } finally {
      _awaitingResponse--;
      _closeWhenUnused();
    }
  }

  void retire() {
    _retired = true;
    _closeWhenUnused();
  }

  // HttpClient.close()는 받고 있는 응답은 두지만, 연결을 맺는 중인 요청은 취소한다.
  // 메시지를 보내자마자 앱을 떠나면 답 대신 오류가 뜨므로 응답이 시작된 뒤에 닫는다.
  void _closeWhenUnused() {
    if (_retired && _awaitingResponse == 0) _adapter.close();
  }
}
