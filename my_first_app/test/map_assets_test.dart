import 'dart:io';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    'pubspec.yaml에 assets/maps/ 경로가 선언되어 있다': () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      _expectTrue(
        pubspec.contains('- assets/maps/'),
        'pubspec.yaml에 "- assets/maps/" 선언이 없습니다.',
      );
    },
    'curation_item.dart의 전국 및 16개 시·도 지도 에셋 파일이 모두 실제 존재한다': () {
      final modelSource = File(
        'lib/models/curation_item.dart',
      ).readAsStringSync();
      final matches = RegExp(
        r"'(assets/maps/[a-z]+\.png)'",
      ).allMatches(modelSource).map((m) => m.group(1)!).toSet();

      _expectTrue(
        matches.length == 17,
        '지도 에셋 개수가 17개(전국 1 + 시·도 16)여야 합니다. 현재: ${matches.length}',
      );

      for (final assetPath in matches) {
        _expectTrue(
          File(assetPath).existsSync(),
          '에셋 파일이 존재하지 않습니다: $assetPath',
        );
      }
    },
    'map_tab_view.dart가 assets/ 접두사를 제거하지 않고 Image.asset(currentMapAsset)을 사용한다':
        () {
          final mapSource = File(
            'lib/screens/map_tab_view.dart',
          ).readAsStringSync();
          _expectTrue(
            !mapSource.contains("replaceFirst('assets/', '')"),
            "map_tab_view.dart에 assets/ 접두사 제거 코드가 남아 있습니다.",
          );
          _expectTrue(
            RegExp(r'Image\.asset\(\s*currentMapAsset,').hasMatch(mapSource),
            'Image.asset에 currentMapAsset이 직접 전달되지 않았습니다.',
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
