import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:eng_friend/di/service_providers.dart';
import 'package:eng_friend/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:eng_friend/main.dart';

/// testWidgets의 바인딩은 첫 프레임 보류를 흉내만 낸다. 여기서는 실제 바인딩과 엔진으로 띄워
/// 앱이 스플래시에서 멈추지 않는지, '첫 프레임 뒤'로 미룬 일이 정말 실행되는지 본다.
/// 바인딩은 파일당 하나라 widget_test.dart와 합칠 수 없다.
void main() {
  test('첫 화면이 뜨고, 서버 상태는 그 뒤에 확인한다', () async {
    final binding = WidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    var firstFrameShown = false;
    unawaited(binding.waitUntilFirstFrameRasterized
        .then((_) => firstFrameShown = true));
    final shownBeforeStatusCheck = Completer<bool>();

    runApp(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appStatusProvider.overrideWith((ref) async {
          shownBeforeStatusCheck.complete(firstFrameShown);
          return null;
        }),
      ],
      child: const AppLoader(),
    ));

    await binding.waitUntilFirstFrameRasterized
        .timeout(const Duration(seconds: 10));
    expect(find.byType(OnboardingScreen).evaluate(), hasLength(1));
    expect(
      await shownBeforeStatusCheck.future.timeout(const Duration(seconds: 5)),
      isTrue,
    );
  });
}
