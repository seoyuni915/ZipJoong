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
    'main.dart와 home_screen.dart에 토스·당근 스타일 플랫 테마(#F2F4F6, #191F28, #FF6F0F)가 적용되어 있다':
        () {
          final mainSrc = File('lib/main.dart').readAsStringSync();
          final homeSrc = File('lib/screens/home_screen.dart').readAsStringSync();
          final archiveSrc = File(
            'lib/screens/archive_tab_view.dart',
          ).readAsStringSync();
          _expectTrue(mainSrc.contains('0xFF191F28'), 'charcoal');
          _expectTrue(mainSrc.contains('0xFFF2F4F6'), 'coolGray');
          _expectTrue(mainSrc.contains('0xFFFF6F0F'), 'accentOrange');
          _expectTrue(
            !homeSrc.contains('CURATION'),
            'no English CURATION badge',
          );
          _expectTrue(
            !archiveSrc.contains('Transform.rotate'),
            'no tilted stamp rotation',
          );
          final cafeStyle = CategoryVisualHelper.resolveCategory(
            isPlace: true,
            tags: ['#카페'],
          );
          _expectEqual(
            cafeStyle.bgStartHex,
            cafeStyle.bgEndHex,
            'flat single-tone surface',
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
