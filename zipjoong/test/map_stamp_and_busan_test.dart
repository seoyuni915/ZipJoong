import 'dart:io';

import 'package:zipjoong/models/region_subdivisions.dart';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    '부산은 16개 구·군 목록과 16개 지도 좌표(수영구·해운대구 포함)가 1:1로 일치하고 좌표 범위(-1~1) 내이다': () {
      final busanSubs = RegionSubdivisions.getSubRegions('부산');
      final busanCoords = RegionSubdivisions.getCoordinates('부산');
      _expectTrue(busanSubs.length == 16, '부산 구·군 개수: ${busanSubs.length}');
      _expectTrue(busanCoords.length == 16, '부산 좌표 개수: ${busanCoords.length}');
      _expectTrue(busanCoords.containsKey('수영구'), '수영구 누락');
      _expectTrue(busanCoords.containsKey('해운대구'), '해운대구 누락');
      for (final sub in busanSubs) {
        final coord = busanCoords[sub];
        _expectTrue(coord != null, '$sub 좌표 누락');
        _expectTrue(
          coord!.x >= -1.0 && coord.x <= 1.0 && coord.y >= -1.0 && coord.y <= 1.0,
          '$sub 좌표 범위 초과: $coord',
        );
      }
      _expectTrue(
        (RegionSubdivisions.getMapAspectRatio('부산') - (1800 / 1721)).abs() < 0.001,
        '부산 지도 비율 불일치',
      );
    },
    'map_tab_view.dart와 home_screen.dart에 방문 완료 도장깨기(archivedPlaceItems, 정복 스탬프)가 연동되어 있다':
        () {
          final mapSource = File(
            'lib/screens/map_tab_view.dart',
          ).readAsStringSync();
          final homeSource = File(
            'lib/screens/home_screen.dart',
          ).readAsStringSync();
          _expectTrue(
            mapSource.contains('archivedPlaceItems'),
            'MapTabView archivedPlaceItems 누락',
          );
          _expectTrue(
            mapSource.contains('_visitedRegionCounts'),
            '_visitedRegionCounts 누락',
          );
          _expectTrue(
            mapSource.contains('Icons.verified'),
            '정복 스탬프 아이콘 누락',
          );
          _expectTrue(
            homeSource.contains('archivedPlaceItems:'),
            'HomeScreen -> MapTabView archivedPlaceItems 전달 누락',
          );
        },
    'Android mipmap 5종 및 Web 커스텀 앱 아이콘 PNG 파일이 모두 존재하며 유효한 PNG 시그니처를 가진다': () {
      const iconPaths = [
        'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-hdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
        'web/favicon.png',
        'web/icons/Icon-192.png',
        'web/icons/Icon-512.png',
        'web/icons/Icon-maskable-192.png',
        'web/icons/Icon-maskable-512.png',
      ];
      for (final p in iconPaths) {
        final f = File(p);
        _expectTrue(f.existsSync(), '아이콘 파일 없음: $p');
        final bytes = f.readAsBytesSync();
        _expectTrue(
          bytes.length > 100 &&
              bytes[0] == 0x89 &&
              bytes[1] == 0x50 &&
              bytes[2] == 0x4E &&
              bytes[3] == 0x47,
          '유효한 PNG 파일이 아닙니다: $p',
        );
      }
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
