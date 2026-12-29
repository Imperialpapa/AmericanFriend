import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:eng_friend/core/constants/ad_constants.dart';

/// 광고 SDK 초기화. 첫 배너가 필요로 할 때 한 번만 돈다.
///
/// 예전엔 main()이 runApp 앞에서 완료를 기다렸다. 완료 콜백은 기기·네트워크에 따라 늦고
/// (Google 문서: 최대 30초 뒤 타임아웃) 그동안 빈 화면만 보였다. 여기서 실패해도 앱 시작과는 무관하다.
class AdsInitializer {
  AdsInitializer._();

  static Future<void>? _initialization;

  /// 초기화 일부는 플랫폼 스레드에서 돌아 첫 화면 표시를 늦출 수 있다 — 화면이 뜬 뒤에 시작한다.
  @visibleForTesting
  static Future<void> Function() waitForFirstFrame =
      () => WidgetsBinding.instance.waitUntilFirstFrameRasterized;

  /// 광고를 요청해도 될 때 끝난다. 실패하면 던지고, 다음 호출이 처음부터 다시 시도한다.
  static Future<void> ensureInitialized() => _initialization ??= _initialize();

  static Future<void> _initialize() async {
    try {
      await waitForFirstFrame();
      // 개발 기기를 테스트 기기로 등록해 release 빌드에서도 실광고 오클릭을 막는다(tobe P-04).
      // 첫 광고 요청보다 먼저여야 하므로 초기화와 떼어 놓지 않는다.
      final testDeviceIds = AdConstants.testDeviceIds;
      if (testDeviceIds.isNotEmpty) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: testDeviceIds),
        );
      }
      await MobileAds.instance.initialize();
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  @visibleForTesting
  static void reset() {
    _initialization = null;
    waitForFirstFrame =
        () => WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  }
}
