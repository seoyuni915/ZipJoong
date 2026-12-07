import 'dart:io';

import 'package:zipjoong/models/district_polygons.dart';
import 'package:zipjoong/models/region_subdivisions.dart';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    '서울 25개 자치구 전체에 실제 지도 경계선 폴리곤(>=15개 꼭짓점, 0~1 정규화 범위)이 존재한다': () {
      final seoulSubs = RegionSubdivisions.getSubRegions('서울');
      _expectTrue(seoulSubs.length == 25, 'seoul count == 25');
      for (final gu in seoulSubs) {
        final poly = DistrictPolygons.getPolygon('서울', gu);
        _expectTrue(poly != null && poly.length >= 15, '서울 $gu polygon >= 15 pts');
        for (final pt in poly!) {
          _expectTrue(
            pt.x >= 0.0 && pt.x <= 1.0 && pt.y >= 0.0 && pt.y <= 1.0,
            '서울 $gu point in [0,1]',
          );
        }
      }
      _expectTrue(
        DistrictPolygons.getPolygon('서울', '광진구')!.length >= 20,
        '광진구 contour precision',
      );
    },
    '부산 16개 구·군 전체에 실제 지도 경계선 폴리곤(>=15개 꼭짓점, 0~1 정규화 범위)이 존재한다': () {
      final busanSubs = RegionSubdivisions.getSubRegions('부산');
      _expectTrue(busanSubs.length == 16, 'busan count == 16');
      for (final gu in busanSubs) {
        final poly = DistrictPolygons.getPolygon('부산', gu);
        _expectTrue(poly != null && poly.length >= 15, '부산 $gu polygon >= 15 pts');
        for (final pt in poly!) {
          _expectTrue(
            pt.x >= 0.0 && pt.x <= 1.0 && pt.y >= 0.0 && pt.y <= 1.0,
            '부산 $gu point in [0,1]',
          );
        }
      }
    },
    '미등록 지역이나 null 조회 시 DistrictPolygons.getPolygon이 안전하게 null을 반환한다': () {
      _expectTrue(DistrictPolygons.getPolygon(null, '광진구') == null, 'null region');
      _expectTrue(DistrictPolygons.getPolygon('서울', null) == null, 'null subRegion');
      _expectTrue(DistrictPolygons.getPolygon('제주', '제주시') == null, 'unmapped region');
    },
    'map_tab_view.dart가 실제 구 폴리곤 클리퍼/테두리 페인터를 사용하고, home_screen.dart 앱바가 탭 이름을 단독 표시한다': () {
      final mapSrc = File(
        'lib/screens/map_tab_view.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      final homeSrc = File(
        'lib/screens/home_screen.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(mapSrc.contains('_DistrictPolygonHoleClipper'), 'polygon hole clipper');
      _expectTrue(mapSrc.contains('_DistrictPolygonBorderPainter'), 'polygon border painter');
      _expectTrue(homeSrc.contains('Text(\n                  tabTitles[_currentTabIndex],'), 'tab name replaces title beside logo');
      _expectTrue(!homeSrc.contains("const Text(\n                  '집중',"), 'no hardcoded duplicate 집중 beside tab name');
    },
    'curation_item.dart 초기 더미 데이터가 서울·부산·제주·강원·위시템·보관함(추천/아쉬움) 포함 16건으로 확충되어 있다': () {
      final itemSrc = File('lib/models/curation_item.dart').readAsStringSync();
      for (final id in [
        'sample_8',
        'sample_9',
        'sample_10',
        'sample_11',
        'sample_12',
        'sample_archived_3',
        'sample_archived_4',
      ]) {
        _expectTrue(itemSrc.contains("id: '$id'"), '$id exists');
      }
      _expectTrue(itemSrc.contains("evaluation: 'bad'"), 'archived bad sample exists');
      _expectTrue(itemSrc.contains("region: '제주'"), 'jeju sample exists');
      _expectTrue(itemSrc.contains("region: '강원'"), 'gangwon sample exists');
      _expectTrue(itemSrc.contains('야키토리'), 'restaurant sample yakitori');
      _expectTrue(itemSrc.contains('솥밥'), 'restaurant sample sotbap');
      _expectTrue(itemSrc.contains('갤러리 기획전'), 'exhibition sample gallery');
      _expectTrue(itemSrc.contains('노을 전망대'), 'travel spot sample sunset');
      _expectTrue(itemSrc.contains('아르떼뮤지엄'), 'exhibition/travel sample artemuseum');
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
