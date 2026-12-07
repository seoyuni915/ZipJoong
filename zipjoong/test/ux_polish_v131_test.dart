import 'dart:io';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    '최상단 앱바에 앱 로고(assets/icons/app_logo.png)와 집중 이름이 선언·연동되어 있다': () {
      final logoFile = File('assets/icons/app_logo.png');
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final homeSrc = File(
        'lib/screens/home_screen.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(logoFile.existsSync(), 'app_logo.png exists');
      _expectTrue(pubspec.contains('- assets/icons/'), 'assets/icons declared');
      _expectTrue(homeSrc.contains("assets/icons/app_logo.png"), 'logo in AppBar');
      _expectTrue(homeSrc.contains("'집중'"), 'app title 집중 in AppBar');
    },
    '홈 상단이 1줄 밑줄 탭(장소 | 위시템)과 [전 지역 ▾] + 태그 1줄 압축 필터로 정리되어 있다': () {
      final homeSrc = File(
        'lib/screens/home_screen.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(homeSrc.contains('_openRegionPickerSheet'), 'region dropdown picker sheet');
      _expectTrue(homeSrc.contains('Icons.keyboard_arrow_down_rounded'), 'region dropdown chevron');
      _expectTrue(homeSrc.contains('width: 2.2,'), 'underline tab indicator');
    },
    '지도에서 하위 구 선택 시 블러 대신 깔끔한 어둡게(딤) + 1.55x 축소 줌 + 차콜 테두리가 적용된다': () {
      final mapSrc = File(
        'lib/screens/map_tab_view.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(!mapSrc.contains('ImageFilter.blur('), 'blur removed in favor of crisp dim');
      _expectTrue(!mapSrc.contains('BackdropFilter('), 'no BackdropFilter haze');
      _expectTrue(mapSrc.contains('const double focusScale = 1.55;'), 'moderate 1.55x zoom scale');
      _expectTrue(mapSrc.contains('class _DistrictPolygonHoleClipper'), 'exact polygon dim clipper');
      _expectTrue(mapSrc.contains('class _DistrictPolygonBorderPainter'), 'exact polygon border painter');
      _expectTrue(mapSrc.contains('scale: 1.0,'), 'compact non-enlarged badge');
    },
    '오늘의 픽 하루 코스 타임라인에서 IntrinsicHeight가 제거되어 오버플로우가 발생하지 않는다': () {
      final pickSrc = File(
        'lib/screens/today_pick_tab_view.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(!pickSrc.contains('IntrinsicHeight('), 'IntrinsicHeight removed');
      _expectTrue(pickSrc.contains('mainAxisSize: MainAxisSize.min,'), 'natural card column height');
      _expectTrue(pickSrc.contains('top: 30,'), 'bottom timeline connector');
    },
    '보관함도 홈과 동일하게 장소 / 위시템 1줄 밑줄 탭으로 분리되어 있다': () {
      final archiveSrc = File(
        'lib/screens/archive_tab_view.dart',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      _expectTrue(archiveSrc.contains('ItemType _archiveMode = ItemType.place;'), 'archive place default');
      _expectTrue(archiveSrc.contains('_onArchiveModeChanged(ItemType.place)'), 'archive place tab');
      _expectTrue(archiveSrc.contains('_onArchiveModeChanged(ItemType.item)'), 'archive wish tab');
      _expectTrue(archiveSrc.contains("'위시템'"), 'archive wish label');
    },
    '시안 B 앱 로고 PNG 11종이 모두 유효한 PNG 시그니처와 정확한 해상도를 가진다': () {
      final expectedSizes = <String, int>{
        'assets/icons/app_logo.png': 512,
        'web/favicon.png': 64,
        'web/icons/Icon-192.png': 192,
        'web/icons/Icon-512.png': 512,
        'web/icons/Icon-maskable-192.png': 192,
        'web/icons/Icon-maskable-512.png': 512,
        'android/app/src/main/res/mipmap-mdpi/ic_launcher.png': 48,
        'android/app/src/main/res/mipmap-hdpi/ic_launcher.png': 72,
        'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png': 96,
        'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png': 144,
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png': 192,
      };
      const pngSig = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

      for (final entry in expectedSizes.entries) {
        final file = File(entry.key);
        _expectTrue(file.existsSync(), '${entry.key} exists');
        final bytes = file.readAsBytesSync();
        _expectTrue(bytes.length > 24, '${entry.key} non-empty');
        for (int i = 0; i < pngSig.length; i++) {
          _expectTrue(bytes[i] == pngSig[i], '${entry.key} PNG signature');
        }
        final w = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
        final h = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
        _expectTrue(w == entry.value && h == entry.value, '${entry.key} size ${w}x$h == ${entry.value}');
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
