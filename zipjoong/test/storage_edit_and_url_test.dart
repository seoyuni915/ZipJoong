import 'dart:convert';
import 'dart:io';

import 'package:zipjoong/utils/curation_storage_helper.dart';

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
    'normalizeLaunchUri가 정상 https URL과 스킴 없는 도메인 URL을 정규화한다': () {
      final full = CurationStorageHelper.normalizeLaunchUri(
        'https://www.instagram.com/p/test123',
      );
      _expectTrue(full != null, 'full uri not null');
      _expectEqual(full.toString(), 'https://www.instagram.com/p/test123', 'full');

      final bare = CurationStorageHelper.normalizeLaunchUri(
        'www.youtube.com/watch?v=abc',
      );
      _expectTrue(bare != null, 'bare uri not null');
      _expectEqual(bare!.scheme, 'https', 'scheme added');
      _expectEqual(bare.host, 'www.youtube.com', 'host');
    },
    'normalizeLaunchUri가 빈 문자열·허용되지 않는 스킴(javascript/file)·잘못된 호스트를 거부한다': () {
      _expectEqual(CurationStorageHelper.normalizeLaunchUri(''), null, 'empty');
      _expectEqual(
        CurationStorageHelper.normalizeLaunchUri('javascript:alert(1)'),
        null,
        'js scheme',
      );
      _expectEqual(
        CurationStorageHelper.normalizeLaunchUri('file:///etc/passwd'),
        null,
        'file scheme',
      );
      _expectEqual(
        CurationStorageHelper.normalizeLaunchUri('그냥텍스트'),
        null,
        'plain text',
      );
    },
    'tryDecodeItemMaps가 정상 JSON 배열과 빈 배열을 복원하고 손상된 JSON은 null로 폴백한다': () {
      final sampleJson = jsonEncode([
        {'id': '1', 'title': '테스트 장소', 'type': 'place'},
      ]);
      final decoded = CurationStorageHelper.tryDecodeItemMaps(sampleJson);
      _expectTrue(decoded != null && decoded.length == 1, 'decoded 1 item');
      _expectEqual(decoded!.first['title'], '테스트 장소', 'title');

      final emptyList = CurationStorageHelper.tryDecodeItemMaps('[]');
      _expectTrue(emptyList != null && emptyList.isEmpty, 'empty list preserved');

      _expectEqual(CurationStorageHelper.tryDecodeItemMaps(null), null, 'null');
      _expectEqual(
        CurationStorageHelper.tryDecodeItemMaps('{broken_json'),
        null,
        'broken json',
      );
    },
    'applyItemEdit이 id/isArchived/evaluation/createdAt을 보존하면서 수정 필드를 반영한다': () {
      final original = {
        'id': 'item_99',
        'type': 'place',
        'title': '원래 카페',
        'url': 'https://example.com/old',
        'platform': 'web',
        'region': '서울',
        'subRegion': '성동구',
        'memoOrPrice': '원래 메모',
        'tags': ['#카페'],
        'isArchived': true,
        'evaluation': 'good',
        'createdAt': '2026-11-24T12:00:00.000',
      };

      final edited = CurationStorageHelper.applyItemEdit(
        original: original,
        typeName: 'place',
        title: '수정된 광진구 카페',
        url: 'https://www.instagram.com/p/new_cafe',
        platform: 'instagram',
        region: '서울',
        subRegion: '광진구',
        memoOrPrice: '수정된 메모',
        tags: ['#카페', '#맛집'],
      );

      _expectEqual(edited['id'], 'item_99', 'id preserved');
      _expectEqual(edited['isArchived'], true, 'isArchived preserved');
      _expectEqual(edited['evaluation'], 'good', 'evaluation preserved');
      _expectEqual(edited['createdAt'], '2026-11-24T12:00:00.000', 'createdAt');
      _expectEqual(edited['title'], '수정된 광진구 카페', 'title updated');
      _expectEqual(edited['subRegion'], '광진구', 'subRegion updated');
      _expectEqual(edited['platform'], 'instagram', 'platform updated');
    },
    'applyItemEdit에서 장소 -> 물건으로 변경 시 region과 subRegion이 null로 정리된다': () {
      final original = {
        'id': 'item_100',
        'type': 'place',
        'region': '서울',
        'subRegion': '광진구',
        'isArchived': false,
        'evaluation': null,
        'createdAt': '2026-11-24T12:00:00.000',
      };

      final edited = CurationStorageHelper.applyItemEdit(
        original: original,
        typeName: 'item',
        title: '무선 키보드',
        url: 'https://youtu.be/kb',
        platform: 'youtube',
        region: '서울',
        subRegion: '광진구',
        memoOrPrice: '150,000원',
        tags: ['#IT/데스크'],
      );

      _expectEqual(edited['type'], 'item', 'type item');
      _expectEqual(edited['region'], null, 'region cleared');
      _expectEqual(edited['subRegion'], null, 'subRegion cleared');
    },
    'AndroidManifest.xml, pubspec.yaml, home_screen.dart에 영구 저장·링크 열기·수정 기능이 연동되어 있다':
        () {
          final pubspec = File('pubspec.yaml').readAsStringSync();
          final manifest = File(
            'android/app/src/main/AndroidManifest.xml',
          ).readAsStringSync();
          final home = File('lib/screens/home_screen.dart').readAsStringSync();

          _expectTrue(pubspec.contains('shared_preferences:'), 'shared_preferences');
          _expectTrue(pubspec.contains('url_launcher:'), 'url_launcher');
          _expectTrue(
            manifest.contains('android:scheme="https"'),
            'AndroidManifest https query',
          );
          _expectTrue(home.contains('LocalStorageService.loadAll'), 'loadAll');
          _expectTrue(home.contains('launchUrl('), 'launchUrl');
          _expectTrue(home.contains('editingItem: item'), 'edit button wired');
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
