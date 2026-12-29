import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eng_friend/core/widgets/alex_avatar.dart';

Widget _host(Widget child, {bool reduceMotion = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

bool _hasActiveTicker(WidgetTester tester) => tester.hasRunningAnimations;

/// 숨쉬기 두 바퀴(9.6초)가 넉넉히 끝나는 시간만큼 프레임을 돌린다.
Future<void> _waitUntilRest(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('바뀐 직후에는 움직인다(숨쉬기 루프)', (tester) async {
    await tester.pumpWidget(_host(const AlexAvatar()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_hasActiveTicker(tester), isTrue);
  });

  // 계속 움직이면 대화 화면을 켜 두기만 해도 초당 60~120프레임을 새로 그린다.
  for (final emotion in [
    AlexEmotion.calm,
    AlexEmotion.listening,
    AlexEmotion.celebrate,
  ]) {
    testWidgets('$emotion: 가만히 있으면 쉬면서 가끔 눈만 깜빡인다', (tester) async {
      await tester.pumpWidget(_host(AlexAvatar(emotion: emotion)));
      await _waitUntilRest(tester);
      expect(_hasActiveTicker(tester), isFalse);

      var blinks = 0;
      var framesMoving = 0;
      var wasMoving = false;
      for (var i = 0; i < 200; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final moving = _hasActiveTicker(tester);
        if (moving) framesMoving++;
        if (moving && !wasMoving) blinks++;
        wasMoving = moving;
      }
      expect(blinks, inInclusiveRange(4, 5)); // 20초에 3.2초·5.4초 간격으로
      expect(framesMoving, lessThan(30)); // 20초 중 3초 미만
    });
  }

  testWidgets('생각하거나 말하는 동안은 쉬지 않고, 끝나면 다시 쉰다', (tester) async {
    for (final busy in const [
      AlexAvatar(emotion: AlexEmotion.thinking),
      AlexAvatar(speaking: true),
    ]) {
      await tester.pumpWidget(_host(busy));
      await _waitUntilRest(tester);
      await _waitUntilRest(tester);
      expect(_hasActiveTicker(tester), isTrue);

      await tester.pumpWidget(_host(const AlexAvatar()));
      await _waitUntilRest(tester);
      expect(_hasActiveTicker(tester), isFalse);
    }
  });

  testWidgets('쉬다가 상태가 바뀌면 다시 움직인다', (tester) async {
    await tester.pumpWidget(_host(const AlexAvatar()));
    await _waitUntilRest(tester);
    expect(_hasActiveTicker(tester), isFalse);

    await tester.pumpWidget(
        _host(const AlexAvatar(emotion: AlexEmotion.listening)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_hasActiveTicker(tester), isTrue);
  });

  testWidgets('animate: false면 멈춰 있다', (tester) async {
    await tester.pumpWidget(_host(const AlexAvatar(animate: false)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_hasActiveTicker(tester), isFalse);
  });

  testWidgets('시스템 애니메이션 줄이기가 켜져 있으면 멈춰 있다', (tester) async {
    await tester.pumpWidget(_host(const AlexAvatar(), reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_hasActiveTicker(tester), isFalse);
  });

  testWidgets('감정이 바뀌면 장식이 서서히 나타난다', (tester) async {
    await tester.pumpWidget(_host(const AlexAvatar()));
    expect(find.byType(CustomPaint), findsWidgets);
    final sparklesBefore = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter.runtimeType.toString() == '_SparklePainter');
    expect(sparklesBefore, findsNothing);

    await tester.pumpWidget(
        _host(const AlexAvatar(emotion: AlexEmotion.celebrate)));
    await tester.pump(const Duration(milliseconds: 100));
    final opacity = tester.widget<Opacity>(find
        .ancestor(of: sparklesBefore, matching: find.byType(Opacity))
        .first);
    expect(opacity.opacity, inExclusiveRange(0, 1));

    await tester.pump(const Duration(milliseconds: 400));
    final settled = tester.widget<Opacity>(find
        .ancestor(of: sparklesBefore, matching: find.byType(Opacity))
        .first);
    expect(settled.opacity, 1);
  });

  testWidgets('움직이지 않는 상태에서도 감정은 즉시 반영된다', (tester) async {
    await tester.pumpWidget(_host(const AlexAvatar(animate: false)));
    await tester.pumpWidget(_host(
        const AlexAvatar(emotion: AlexEmotion.thinking, animate: false)));
    await tester.pump();
    expect(_hasActiveTicker(tester), isFalse);
    // thinking 점 묶음이 전환 없이 바로 완전히 보인다.
    final dots = tester.widgetList<Opacity>(find.descendant(
        of: find.byType(AlexAvatar), matching: find.byType(Opacity)));
    expect(dots.map((o) => o.opacity), [1.0]);
  });

  testWidgets('말하기 중에도 위젯이 정리되면 티커가 남지 않는다', (tester) async {
    await tester.pumpWidget(_host(const AlexAvatar(speaking: true)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(_host(const SizedBox()));
    expect(_hasActiveTicker(tester), isFalse);
  });
}
