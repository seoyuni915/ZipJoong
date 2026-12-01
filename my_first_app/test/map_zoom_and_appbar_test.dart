import 'dart:io';

import 'package:my_first_app/utils/map_zoom_helper.dart';

void _expectTrue(bool condition, String message) {
  if (!condition) {
    throw StateError('검증 실패: $message');
  }
}

void main() {
  final tests = <String, void Function()>{
    'MapZoomHelper.zoomIn이 최대 배율(4.5)을 초과하지 않고 단계적으로 확대한다': () {
      final step1 = MapZoomHelper.zoomIn(1.0);
      _expectTrue(step1 > 1.0 && step1 <= MapZoomHelper.maxScale, 'step1=$step1');
      final capped = MapZoomHelper.zoomIn(4.2);
      _expectTrue(capped == MapZoomHelper.maxScale, 'capped=$capped');
    },
    'MapZoomHelper.zoomOut이 최소 배율(1.0) 미만으로 내려가지 않고 축소한다': () {
      final step1 = MapZoomHelper.zoomOut(2.8);
      _expectTrue(step1 < 2.8 && step1 >= MapZoomHelper.minScale, 'step1=$step1');
      final floored = MapZoomHelper.zoomOut(1.0);
      _expectTrue(floored == MapZoomHelper.minScale, 'floored=$floored');
    },
    'MapZoomHelper.toggleDoubleTapScale이 1.0x <-> 2.2x로 전환된다': () {
      _expectTrue(
        MapZoomHelper.toggleDoubleTapScale(1.0) ==
            MapZoomHelper.doubleTapZoomScale,
        '1.0 -> 2.2',
      );
      _expectTrue(
        MapZoomHelper.toggleDoubleTapScale(2.2) == MapZoomHelper.minScale,
        '2.2 -> 1.0',
      );
    },
    'map_tab_view.dart에 더블탭 줌, boundaryMargin, 확대/축소 버튼이 연결되어 있다': () {
      final source = File('lib/screens/map_tab_view.dart').readAsStringSync();
      _expectTrue(source.contains('onDoubleTap: _handleDoubleTapZoom'), 'double tap');
      _expectTrue(source.contains('boundaryMargin:'), 'boundaryMargin');
      _expectTrue(source.contains('onPressed: _zoomIn'), 'zoomIn button');
      _expectTrue(source.contains('onPressed: _zoomOut'), 'zoomOut button');
    },
    'home_screen.dart 상단 앱바에서 바로공유 시연 버튼(Icons.share_outlined)이 제거되었다': () {
      final source = File('lib/screens/home_screen.dart').readAsStringSync();
      _expectTrue(
        !source.contains('Icons.share_outlined'),
        'Icons.share_outlined가 아직 남아 있습니다.',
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
