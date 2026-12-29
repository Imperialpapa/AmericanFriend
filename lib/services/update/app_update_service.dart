import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Play 인앱 업데이트(유연 방식). 새 버전이 있으면 Play 동의 시트를 띄우고,
/// 백그라운드 다운로드가 끝나면 [onReadyToInstall]로 알려 사용자가 재시작 시점을 고르게 한다.
///
/// Play에서 설치한 앱에서만 동작한다. `flutter run`·직접 설치한 APK는 checkForUpdate가
/// 예외를 던지므로 조용히 넘어간다 — 업데이트 확인 실패로 앱 사용을 막지 않는다.
class AppUpdateService {
  AppUpdateService(this._prefs);

  final SharedPreferences _prefs;

  static const _declinedAtKey = 'app_update_declined_at';

  /// 거절한 사용자에게 매 실행마다 시트를 다시 띄우지 않는다.
  static const _declineCooldown = Duration(days: 3);

  Future<void> checkAndDownload({
    required void Function() onReadyToInstall,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final info = await InAppUpdate.checkForUpdate();

      // 지난 실행에서 받아 두고 재시작을 미룬 경우 — 시트 없이 바로 재시작을 권한다.
      if (info.installStatus == InstallStatus.downloaded) {
        onReadyToInstall();
        return;
      }
      if (info.updateAvailability != UpdateAvailability.updateAvailable ||
          !info.flexibleUpdateAllowed ||
          _inCooldown()) {
        return;
      }

      final result = await InAppUpdate.startFlexibleUpdate();
      switch (result) {
        case AppUpdateResult.success:
          onReadyToInstall();
        case AppUpdateResult.userDeniedUpdate:
          await _prefs.setInt(
            _declinedAtKey,
            DateTime.now().millisecondsSinceEpoch,
          );
        case AppUpdateResult.inAppUpdateFailed:
          break;
      }
      debugPrint('[AppUpdate] flexible update: $result');
    } catch (e) {
      debugPrint('[AppUpdate] skipped: $e');
    }
  }

  /// 다운로드된 업데이트를 설치한다. Play가 앱을 재시작한다.
  Future<void> install() async {
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (e) {
      debugPrint('[AppUpdate] install failed: $e');
    }
  }

  bool _inCooldown() {
    final at = _prefs.getInt(_declinedAtKey);
    if (at == null) return false;
    final elapsed = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(at),
    );
    return elapsed < _declineCooldown;
  }
}
