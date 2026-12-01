import 'dart:io';

import 'package:my_first_app/models/region_subdivisions.dart';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    '전국 16개 시·도 모두에 비어있지 않은 하위 구/시·군 목록이 정의되어 있다': () {
      const expectedRegions = [
        '서울',
        '경기',
        '인천',
        '강원',
        '충북',
        '충남',
        '세종',
        '대전',
        '전북',
        '광주/전남',
        '경북',
        '대구',
        '경남',
        '부산',
        '울산',
        '제주',
      ];
      _expectTrue(
        RegionSubdivisions.subRegionsByRegion.length == 16,
        '시·도 개수 불일치: ${RegionSubdivisions.subRegionsByRegion.length}',
      );
      for (final r in expectedRegions) {
        final subs = RegionSubdivisions.getSubRegions(r);
        _expectTrue(subs.isNotEmpty, '$r의 하위 지역 목록이 비어 있습니다.');
      }
    },
    '서울은 25개 자치구 목록과 25개 지도 좌표(광진구 포함)가 1:1로 일치하고 좌표 범위(-1~1) 내이다': () {
      final seoulSubs = RegionSubdivisions.getSubRegions('서울');
      final seoulCoords = RegionSubdivisions.getCoordinates('서울');
      _expectTrue(seoulSubs.length == 25, '서울 구 개수: ${seoulSubs.length}');
      _expectTrue(seoulCoords.length == 25, '서울 좌표 개수: ${seoulCoords.length}');
      _expectTrue(seoulSubs.contains('광진구'), '광진구 누락');
      for (final gu in seoulSubs) {
        final coord = seoulCoords[gu];
        _expectTrue(coord != null, '$gu 좌표 누락');
        _expectTrue(
          coord!.x >= -1.0 && coord.x <= 1.0 && coord.y >= -1.0 && coord.y <= 1.0,
          '$gu 좌표 범위 초과: $coord',
        );
      }
    },
    'null 또는 미등록 지역 조회 시 안전하게 빈 목록/빈 맵을 반환한다': () {
      _expectTrue(RegionSubdivisions.getSubRegions(null).isEmpty, 'null subs');
      _expectTrue(RegionSubdivisions.getSubRegions('없는지역').isEmpty, 'unknown');
      _expectTrue(RegionSubdivisions.getCoordinates(null).isEmpty, 'null coords');
    },
    'curation_item.dart가 subRegion 필드와 displayLocation, JSON 직렬화를 지원한다': () {
      final source = File('lib/models/curation_item.dart').readAsStringSync();
      _expectTrue(source.contains('final String? subRegion;'), 'subRegion field');
      _expectTrue(source.contains("'subRegion': subRegion"), 'toJson');
      _expectTrue(source.contains("json['subRegion'] as String?"), 'fromJson');
      _expectTrue(source.contains('String get displayLocation'), 'displayLocation');
    },
    'map_tab_view.dart와 home_screen.dart에 2단계 구/시·군 포커스 강조 및 선택 UI가 연동되어 있다':
        () {
          final mapSource = File(
            'lib/screens/map_tab_view.dart',
          ).readAsStringSync();
          final homeSource = File(
            'lib/screens/home_screen.dart',
          ).readAsStringSync();
          _expectTrue(mapSource.contains('_focusOnSubRegion'), 'focus zoom');
          _expectTrue(mapSource.contains('_buildSubRegionBadge'), 'sub badge');
          _expectTrue(mapSource.contains('AnimatedOpacity'), 'dimmed peers');
          _expectTrue(
            homeSource.contains('RegionSubdivisions.getSubRegions'),
            '2-level picker in home_screen',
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
