// 광고 플러그인의 채널은 전용 코덱을 써서, 가짜로 받으려면 내부 채널 객체가 필요하다.
// ignore_for_file: implementation_imports
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:eng_friend/core/widgets/banner_ad_widget.dart';
import 'package:eng_friend/services/ads/ads_initializer.dart';

void main() {
  late List<String> calls;
  late Future<InitializationStatus> Function() onInitialize;

  int count(String method) => calls.where((c) => c == method).length;
  int inits() => count('MobileAds#initialize');
  int adRequests() => count('loadBannerAd');

  setUp(() {
    calls = [];
    onInitialize = () async => InitializationStatus(const {});
    AdsInitializer.waitForFirstFrame = () async {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instanceManager.channel, (call) {
      calls.add(call.method);
      return call.method == 'MobileAds#initialize' ? onInitialize() : null;
    });
  });

  tearDown(() {
    AdsInitializer.reset();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instanceManager.channel, null);
  });

  Future<void> pump(WidgetTester tester, List<Widget> children) =>
      tester.pumpWidget(MaterialApp(home: Column(children: children)));

  double height(WidgetTester tester) =>
      tester.getSize(find.byType(BannerAdWidget)).height;

  testWidgets('첫 화면이 뜨기 전에는 SDK를 켜지 않는다', (tester) async {
    final firstFrame = Completer<void>();
    AdsInitializer.waitForFirstFrame = () => firstFrame.future;

    await pump(tester, const [BannerAdWidget(reserveSpace: true)]);
    await tester.pump(const Duration(seconds: 1));
    expect(inits(), 0);

    firstFrame.complete();
    await tester.pump();
    expect(inits(), 1);
  });

  testWidgets('초기화가 끝날 때까지 자리만 잡고, 끝나면 광고를 한 번 요청한다',
      (tester) async {
    final ready = Completer<InitializationStatus>();
    onInitialize = () => ready.future;

    await pump(tester, const [BannerAdWidget(reserveSpace: true)]);
    await tester.pump(const Duration(seconds: 1));
    expect(adRequests(), 0);
    expect(height(tester), AdSize.banner.height);

    ready.complete(InitializationStatus(const {}));
    await tester.pump();
    expect(adRequests(), 1);
    expect(height(tester), AdSize.banner.height);
  });

  testWidgets('배너가 여럿이어도 초기화는 한 번만 한다', (tester) async {
    await pump(tester, const [BannerAdWidget(), BannerAdWidget()]);
    await tester.pump();
    expect(inits(), 1);
    expect(adRequests(), 2);
  });

  testWidgets('초기화를 기다리는 사이 화면을 떠나면 광고를 요청하지 않는다',
      (tester) async {
    final ready = Completer<InitializationStatus>();
    onInitialize = () => ready.future;

    await pump(tester, const [BannerAdWidget()]);
    await pump(tester, const []);
    ready.complete(InitializationStatus(const {}));
    await tester.pump();
    expect(adRequests(), 0);
  });

  testWidgets('초기화가 실패하면 자리를 접고, 다음 배너가 다시 시도한다', (tester) async {
    onInitialize = () => throw PlatformException(code: 'failed');
    await pump(tester, const [BannerAdWidget(reserveSpace: true)]);
    await tester.pump();
    expect(height(tester), 0);
    expect(adRequests(), 0);

    onInitialize = () async => InitializationStatus(const {});
    await pump(
        tester, [BannerAdWidget(key: UniqueKey(), reserveSpace: true)]);
    await tester.pump();
    expect(inits(), 2);
    expect(adRequests(), 1);
    expect(height(tester), AdSize.banner.height);
  });
}
