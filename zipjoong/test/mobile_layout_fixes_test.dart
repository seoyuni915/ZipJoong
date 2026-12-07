import 'dart:io';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    '홈 화면 앱바 검색이 홈 탭 전용으로 제한되고 닫기 툴팁과 바텀시트 태그 대비가 적용되어 있다': () {
      final homeSrc = File(
        'lib/screens/home_screen.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(homeSrc.contains('final isHomeTab = _currentTabIndex == 0;'), 'home-only search');
      _expectTrue(homeSrc.contains("showSearchBar ? '검색 닫기' : '검색'"), 'close search tooltip');
      _expectTrue(homeSrc.contains('showCheckmark: false'), 'no checkmark overlap on chips');
      _expectTrue(homeSrc.contains('color: isSelected\n                                          ? Colors.white'), 'selected FilterChip white text');
      _expectTrue(homeSrc.contains('// 7. 하단 고정(sticky) 저장 버튼'), 'sticky save button');
    },
    '지도 탭이 쿨 그레이 캔버스(#EFF3F8), initialChildSize 0.34, 겹침 방지 시·도 좌표를 사용한다': () {
      final mapSrc = File('lib/screens/map_tab_view.dart').readAsStringSync();
      final itemSrc = File('lib/models/curation_item.dart').readAsStringSync();
      _expectTrue(mapSrc.contains('Color(0xFFEFF3F8)'), 'soft cool gray map canvas');
      _expectTrue(!mapSrc.contains('color: Colors.black,'), 'no pitch black map background');
      _expectTrue(mapSrc.contains('initialChildSize: 0.34'), 'initialChildSize prevents first item clipping');
      _expectTrue(itemSrc.contains("'인천': Alignment(-0.58, -0.56)"), 'incheon offset from seoul');
      _expectTrue(itemSrc.contains("'제주': Alignment(-0.36, 0.77)"), 'jeju label above island');
    },
    '마이 탭이 ListTile을 Material로 감싸고 태그 관리에 활성 Chip을 사용한다': () {
      final mySrc = File(
        'lib/screens/my_page_tab_view.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(mySrc.contains('Material(\n            color: Colors.white,\n            borderRadius: BorderRadius.circular(20),'), 'Material ancestor for ListTile');
      _expectTrue(!mySrc.contains('InputChip('), 'no disabled-looking InputChip');
      _expectTrue(mySrc.contains('return Chip('), 'active Chip for tag management');
    },
    '오늘의 픽 타임라인에 IntrinsicHeight가 적용되고 보관함 태그가 칩 스타일로 통일되어 있다': () {
      final pickSrc = File('lib/screens/today_pick_tab_view.dart').readAsStringSync();
      final archiveSrc = File(
        'lib/screens/archive_tab_view.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(pickSrc.contains('IntrinsicHeight('), 'continuous timeline connector');
      _expectTrue(archiveSrc.contains('color: const Color(0xFFF2F4F6),\n                                      borderRadius: BorderRadius.circular(6),'), 'archive pill tags');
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
