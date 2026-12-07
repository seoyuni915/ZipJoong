import 'dart:io';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    '홈 화면이 장소 메인(ItemType.place 기본)과 상단 위시템 1탭 전환 구조를 사용한다': () {
      final homeSrc = File(
        'lib/screens/home_screen.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(homeSrc.contains('ItemType _homeMode = ItemType.place;'), 'default home mode is place');
      _expectTrue(homeSrc.contains("onTap: () => _onHomeModeChanged(ItemType.place)"), 'place header tap');
      _expectTrue(homeSrc.contains("onTap: () => _onHomeModeChanged(ItemType.item)"), 'wish header tap');
      _expectTrue(homeSrc.contains("'위시템'"), 'wish tab label');
      _expectTrue(homeSrc.contains("const tabTitles = ['집중', '지도', '오늘의 픽', '보관함', '마이'];"), 'non-home tab titles');
    },
    '홈 장소 모드는 1단 지역 필터와 + 장소 추가 FAB를, 위시템 모드는 예산 요약 바와 + 위시템 추가 FAB를 제공한다': () {
      final homeSrc = File(
        'lib/screens/home_screen.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(homeSrc.contains('_availableHomeRegions'), 'home region filter');
      _expectTrue(homeSrc.contains("'사고 싶은 위시템 예산'"), 'wish budget strip');
      _expectTrue(homeSrc.contains("_homeMode == ItemType.place ? '장소 추가' : '위시템 추가'"), 'context-aware FAB label');
      _expectTrue(homeSrc.contains('_openAddLinkBottomSheet(initialType: _homeMode)'), 'FAB passes initialType');
    },
    '오늘의 픽 탭이 장소 기본(place) 뽑기와 위시템 뽑기 보조 전환을 제공한다': () {
      final pickSrc = File(
        'lib/screens/today_pick_tab_view.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(pickSrc.contains("String _pickFilter = 'place';"), 'default pick filter is place');
      _expectTrue(pickSrc.contains("_pickFilter == 'place' ? '위시템 뽑기' : '장소 뽑기'"), 'secondary wish toggle');
      _expectTrue(!pickSrc.contains("String _pickFilter = 'all';"), 'no mixed all default');
    },
    'pubspec.yaml 버전이 1.3.0+4로 분리되어 있다': () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      _expectTrue(pubspec.contains('version: 1.3.0+4'), 'v1.3.0+4 version');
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
