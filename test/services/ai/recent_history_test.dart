import 'package:flutter_test/flutter_test.dart';
import 'package:eng_friend/features/chat/domain/entities/message.dart';
import 'package:eng_friend/services/ai/ai_service.dart';

Message _m(MessageRole role, String content) => Message(
      id: content,
      content: content,
      role: role,
      timestamp: DateTime(2026),
    );

Message _u(String c) => _m(MessageRole.user, c);
Message _a(String c) => _m(MessageRole.assistant, c);

List<String> _contents(List<Message> ms) => ms.map((m) => m.content).toList();

void main() {
  test('짧은 대화는 그대로 — assistant로 시작해도 자르지 않은 건 건드리지 않는다', () {
    final history = [_a('hi'), _u('q1'), _a('a1')];
    expect(_contents(recentHistory(history, 24)), ['hi', 'q1', 'a1']);
  });

  test('긴 대화는 최근 max개, 잘린 앞이 assistant면 user까지 더 뺀다 (A-10)', () {
    final history = [
      for (var i = 0; i < 20; i++) ...[_u('q$i'), _a('a$i')],
      _u('q20'),
    ];
    // 41개 → 최근 24개는 a8부터 → q9부터 23개.
    final window = recentHistory(history, 24);
    expect(window, hasLength(23));
    expect(window.first.content, 'q9');
    expect(window.last.content, 'q20');
  });

  test('빈 메시지는 개수에 넣지 않는다', () {
    final history = [_u('q0'), _a(' '), _u('q1'), _a(''), _u('q2')];
    expect(_contents(recentHistory(history, 3)), ['q0', 'q1', 'q2']);
  });

  test('제안 창(6개)은 user로 시작한다', () {
    final history = [
      for (var i = 0; i < 5; i++) ...[_u('q$i'), _a('a$i')],
    ];
    final window = recentHistory(history, suggestionHistoryWindow);
    expect(_contents(window), ['q2', 'a2', 'q3', 'a3', 'q4', 'a4']);
  });
}
