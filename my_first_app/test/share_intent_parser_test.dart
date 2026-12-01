import 'dart:io';

import 'package:my_first_app/utils/share_intent_parser.dart';

void _expectEqual(Object? actual, Object? expected, String label) {
  if (actual != expected) {
    throw StateError('$label 실패: expected=<$expected>, actual=<$actual>');
  }
}

void main() {
  final tests = <String, void Function()>{
    '순수 Instagram URL만 공유될 때 URL과 플랫폼을 추출하고 제목은 비워둔다': () {
      final result = ShareIntentParser.parse(
        rawText: 'https://www.instagram.com/p/seongsu_cafe_123/',
      );
      _expectEqual(result != null, true, 'result not null');
      _expectEqual(
        result!.url,
        'https://www.instagram.com/p/seongsu_cafe_123/',
        'url',
      );
      _expectEqual(result.suggestedTitle, '', 'suggestedTitle');
      _expectEqual(result.platform, 'instagram', 'platform');
    },
    '유튜브 공유 텍스트(제목 + URL)에서 URL과 추천 제목을 정확히 분리한다': () {
      final result = ShareIntentParser.parse(
        rawText: '성수동 숨은 파스타 맛집 투어 https://youtu.be/abc123XYZ',
      );
      _expectEqual(result != null, true, 'result not null');
      _expectEqual(result!.url, 'https://youtu.be/abc123XYZ', 'url');
      _expectEqual(result.suggestedTitle, '성수동 숨은 파스타 맛집 투어', 'suggestedTitle');
      _expectEqual(result.platform, 'youtube', 'platform');
    },
    'EXTRA_SUBJECT가 함께 전달되면 subject를 추천 제목으로 우선 사용한다': () {
      final result = ShareIntentParser.parse(
        rawText: 'https://naver.me/sample_place',
        subject: '광안리 오션뷰 테라스 카페',
      );
      _expectEqual(result != null, true, 'result not null');
      _expectEqual(result!.url, 'https://naver.me/sample_place', 'url');
      _expectEqual(result.suggestedTitle, '광안리 오션뷰 테라스 카페', 'suggestedTitle');
      _expectEqual(result.platform, 'web', 'platform');
    },
    '여러 줄 텍스트와 닫는 괄호/문장부호가 붙은 URL을 안전하게 정제한다': () {
      final result = ShareIntentParser.parse(
        rawText: '이번 주말 가볼 곳!\n(https://example.com/spot/42).',
      );
      _expectEqual(result != null, true, 'result not null');
      _expectEqual(result!.url, 'https://example.com/spot/42', 'url');
      _expectEqual(result.suggestedTitle, '이번 주말 가볼 곳! (', 'suggestedTitle');
      _expectEqual(result.platform, 'web', 'platform');
    },
    '빈 문자열이나 URL이 없는 텍스트는 null을 반환한다': () {
      _expectEqual(ShareIntentParser.parse(rawText: ''), null, 'empty');
      _expectEqual(ShareIntentParser.parse(rawText: '   '), null, 'whitespace');
      _expectEqual(
        ShareIntentParser.parse(rawText: '그냥 메모 텍스트입니다'),
        null,
        'plain text',
      );
    },
  };

  int passed = 0;
  int failed = 0;

  for (final entry in tests.entries) {
    try {
      entry.value();
      passed++;
      stdout.writeln('[PASS] ${entry.key}');
    } catch (e) {
      failed++;
      stderr.writeln('[FAIL] ${entry.key} -> $e');
    }
  }

  stdout.writeln('TOTAL: ${tests.length}, PASSED: $passed, FAILED: $failed');
  if (failed > 0) {
    exitCode = 1;
  }
}
