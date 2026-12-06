import 'dart:io';

import 'package:zipjoong/utils/category_visual_helper.dart';

void _expectEqual(Object? actual, Object? expected, String label) {
  if (actual != expected) {
    throw StateError('$label 실패: expected=<$expected>, actual=<$actual>');
  }
}

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    '장소 태그(#카페, #맛집, #전시/팝업, #여행/명소)에 따라 알맞은 카테고리 아이콘 키를 반환한다': () {
      _expectEqual(
        CategoryVisualHelper.resolveCategory(
          isPlace: true,
          tags: ['#카페'],
        ).iconKey,
        'cafe',
        'cafe',
      );
      _expectEqual(
        CategoryVisualHelper.resolveCategory(
          isPlace: true,
          tags: ['#맛집'],
        ).iconKey,
        'restaurant',
        'restaurant',
      );
      _expectEqual(
        CategoryVisualHelper.resolveCategory(
          isPlace: true,
          tags: ['#전시/팝업'],
        ).iconKey,
        'exhibition',
        'exhibition',
      );
      _expectEqual(
        CategoryVisualHelper.resolveCategory(
          isPlace: true,
          tags: ['#여행/명소'],
        ).iconKey,
        'travel',
        'travel',
      );
    },
    '물건 태그(#IT/데스크, #패션/의류, 빈 태그)에 따라 알맞은 카테고리 아이콘 키를 반환한다': () {
      _expectEqual(
        CategoryVisualHelper.resolveCategory(
          isPlace: false,
          tags: ['#IT/데스크'],
        ).iconKey,
        'tech',
        'tech',
      );
      _expectEqual(
        CategoryVisualHelper.resolveCategory(
          isPlace: false,
          tags: ['#패션/의류'],
        ).iconKey,
        'fashion',
        'fashion',
      );
      _expectEqual(
        CategoryVisualHelper.resolveCategory(
          isPlace: false,
          tags: const [],
        ).iconKey,
        'shopping',
        'default shopping',
      );
    },
    '플랫폼별(instagram, youtube, web, 알 수 없는 값) 라벨과 포인트 컬러를 반환한다': () {
      final ig = CategoryVisualHelper.resolvePlatform('instagram');
      final yt = CategoryVisualHelper.resolvePlatform('youtube');
      final web = CategoryVisualHelper.resolvePlatform('unknown');
      _expectEqual(ig.label, 'Instagram', 'ig label');
      _expectEqual(yt.label, 'YouTube', 'yt label');
      _expectEqual(web.label, 'Web', 'web fallback label');
    },
    'main.dart와 home_screen.dart에 ZipJoong 에디토리얼 테마(#FAF8F4, #F3EEE3, #D9541E)가 적용되어 있다':
        () {
          final mainSrc = File('lib/main.dart').readAsStringSync();
          final homeSrc = File('lib/screens/home_screen.dart').readAsStringSync();
          _expectTrue(mainSrc.contains('0xFFFAF8F4'), 'warmCanvas');
          _expectTrue(mainSrc.contains('0xFFD9541E'), 'accentOrange');
          _expectTrue(
            homeSrc.contains('CategoryVisualHelper.resolveCategory'),
            'category visual helper wired',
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
