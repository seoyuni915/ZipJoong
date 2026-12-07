import 'package:flutter/material.dart';

import '../models/curation_item.dart';
import '../models/district_polygons.dart';
import '../models/region_subdivisions.dart';
import '../utils/map_zoom_helper.dart';

class MapTabView extends StatefulWidget {
  final List<CurationItem> placeItems;
  final List<CurationItem> archivedPlaceItems;
  final String searchQuery;
  final ValueChanged<CurationItem> onItemTap;

  const MapTabView({
    super.key,
    required this.placeItems,
    this.archivedPlaceItems = const [],
    this.searchQuery = '',
    required this.onItemTap,
  });

  @override
  State<MapTabView> createState() => _MapTabViewState();
}

class _MapTabViewState extends State<MapTabView>
    with SingleTickerProviderStateMixin {
  // null이면 '전국 지도', 특정 지역명(예: '서울')이면 해당 시·도 상세 지도
  String? _selectedRegion;

  // 시·도 내 선택된 하위 구/시·군 (예: '광진구'). null이면 해당 시·도 전체
  String? _selectedSubRegion;

  // 하단 슬라이드 시트 컨트롤러
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  // 지도 줌/이동 컨트롤러 + 부드러운 포커스 이동 애니메이션
  final TransformationController _mapTransformController =
      TransformationController();
  late final AnimationController _zoomAnimController;
  Animation<Matrix4>? _zoomAnimation;
  Size _mapViewportSize = Size.zero;
  Offset? _lastDoubleTapLocalPos;

  @override
  void initState() {
    super.initState();
    _zoomAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _zoomAnimController.addListener(() {
      if (_zoomAnimation != null) {
        _mapTransformController.value = _zoomAnimation!.value;
      }
    });
  }

  void _animateMapTransformTo(Matrix4 target) {
    _zoomAnimController.stop();
    _zoomAnimation = Matrix4Tween(
      begin: _mapTransformController.value.clone(),
      end: target,
    ).animate(
      CurvedAnimation(
        parent: _zoomAnimController,
        curve: Curves.easeOutCubic,
      ),
    );
    _zoomAnimController.forward(from: 0);
  }

  // 지정한 배율로 지도 중심(또는 더블탭 지점) 기준 확대/축소
  void _applyZoomScale(double targetScale, {Offset? focalPoint}) {
    final currentScale = _mapTransformController.value.getMaxScaleOnAxis();
    final clampedTarget = MapZoomHelper.clampScale(targetScale);

    if (clampedTarget <= MapZoomHelper.minScale) {
      _animateMapTransformTo(Matrix4.identity());
      return;
    }

    final center =
        focalPoint ??
        Offset(_mapViewportSize.width / 2, _mapViewportSize.height / 2);
    final scaleRatio = clampedTarget / currentScale;

    final currentMatrix = _mapTransformController.value.clone();
    final delta = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0.0, 1.0)
      ..scaleByDouble(scaleRatio, scaleRatio, 1.0, 1.0)
      ..translateByDouble(-center.dx, -center.dy, 0.0, 1.0);

    _animateMapTransformTo(delta * currentMatrix);
  }

  // 특정 하위 구/시·군 좌표로 주변 맥락을 유지한 채 부드럽게 자동 확대 포커스
  void _focusOnSubRegion(String subRegion) {
    final coords = RegionSubdivisions.getCoordinates(_selectedRegion);
    final coord = coords[subRegion];
    if (coord == null || _mapViewportSize == Size.zero) return;

    const double pad = 18.0;
    final availW = (_mapViewportSize.width - pad * 2).clamp(1.0, double.infinity);
    final availH = (_mapViewportSize.height - pad * 2).clamp(1.0, double.infinity);
    final aspect = RegionSubdivisions.getMapAspectRatio(_selectedRegion);

    double boxW;
    double boxH;
    if (availW / availH > aspect) {
      boxH = availH;
      boxW = availH * aspect;
    } else {
      boxW = availW;
      boxH = availW / aspect;
    }

    final px = _mapViewportSize.width / 2 + coord.x * (boxW / 2);
    final py = _mapViewportSize.height / 2 + coord.y * (boxH / 2);

    const double focusScale = 1.55;
    final tx = _mapViewportSize.width / 2 - focusScale * px;
    final ty = _mapViewportSize.height / 2 - focusScale * py;

    final target = Matrix4.identity()
      ..translateByDouble(tx, ty, 0.0, 1.0)
      ..scaleByDouble(focusScale, focusScale, 1.0, 1.0);
    _animateMapTransformTo(target);
  }

  void _zoomIn() {
    final currentScale = _mapTransformController.value.getMaxScaleOnAxis();
    _applyZoomScale(MapZoomHelper.zoomIn(currentScale));
  }

  void _zoomOut() {
    final currentScale = _mapTransformController.value.getMaxScaleOnAxis();
    _applyZoomScale(MapZoomHelper.zoomOut(currentScale));
  }

  void _handleDoubleTapZoom() {
    final currentScale = _mapTransformController.value.getMaxScaleOnAxis();
    final nextScale = MapZoomHelper.toggleDoubleTapScale(currentScale);
    _applyZoomScale(nextScale, focalPoint: _lastDoubleTapLocalPos);
  }

  @override
  void dispose() {
    _zoomAnimController.dispose();
    _sheetController.dispose();
    _mapTransformController.dispose();
    super.dispose();
  }

  // 16개 지역별 저장된 장소 개수 계산
  Map<String, int> get _regionCounts {
    final counts = <String, int>{for (final r in AppPresets.regions) r: 0};
    for (final item in widget.placeItems) {
      final r = item.region;
      if (r != null && counts.containsKey(r)) {
        counts[r] = counts[r]! + 1;
      }
    }
    return counts;
  }

  // 현재 선택된 시·도의 하위 구/시·군별 저장 개수 계산
  Map<String, int> get _subRegionCounts {
    final counts = <String, int>{};
    if (_selectedRegion == null) return counts;
    for (final item in widget.placeItems) {
      if (item.region == _selectedRegion &&
          item.subRegion != null &&
          item.subRegion!.isNotEmpty) {
        counts[item.subRegion!] = (counts[item.subRegion!] ?? 0) + 1;
      }
    }
    return counts;
  }

  // 시·도별 방문 완료(도장깨기) 건수
  Map<String, int> get _visitedRegionCounts {
    final counts = <String, int>{};
    for (final item in widget.archivedPlaceItems) {
      final r = item.region;
      if (r != null && r.isNotEmpty) {
        counts[r] = (counts[r] ?? 0) + 1;
      }
    }
    return counts;
  }

  // 현재 선택된 시·도의 하위 구/시·군별 방문 완료(도장깨기) 건수
  Map<String, int> get _visitedSubRegionCounts {
    final counts = <String, int>{};
    if (_selectedRegion == null) return counts;
    for (final item in widget.archivedPlaceItems) {
      if (item.region == _selectedRegion &&
          item.subRegion != null &&
          item.subRegion!.isNotEmpty) {
        counts[item.subRegion!] = (counts[item.subRegion!] ?? 0) + 1;
      }
    }
    return counts;
  }

  // 현재 선택된 지역 + 하위 구/시·군 + 검색어에 맞는 하단 리스트 아이템
  List<CurationItem> get _filteredSheetItems {
    return widget.placeItems.where((item) {
      if (_selectedRegion != null && item.region != _selectedRegion) {
        return false;
      }
      if (_selectedSubRegion != null && item.subRegion != _selectedSubRegion) {
        return false;
      }
      if (widget.searchQuery.trim().isNotEmpty) {
        final q = widget.searchQuery.trim().toLowerCase();
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchMemo = item.memoOrPrice.toLowerCase().contains(q);
        final matchRegion = (item.region ?? '').toLowerCase().contains(q);
        final matchSubRegion = (item.subRegion ?? '').toLowerCase().contains(q);
        final matchTag = item.tags.any((t) => t.toLowerCase().contains(q));
        if (!matchTitle &&
            !matchMemo &&
            !matchRegion &&
            !matchSubRegion &&
            !matchTag) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  // 시·도 선택/해제 및 줌 초기화, 슬라이드 시트 높이 제어 함수
  void _selectRegion(String? region, {bool expandSheet = false}) {
    _zoomAnimController.stop();
    setState(() {
      _selectedRegion = region;
      _selectedSubRegion = null;
      _mapTransformController.value = Matrix4.identity();
    });

    if (_sheetController.isAttached) {
      _sheetController.animateTo(
        expandSheet ? 0.48 : 0.34,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // 하위 구/시·군 선택(강조 + 자동 포커스 줌인) 및 토글 해제
  void _selectSubRegion(String? subRegion) {
    final nextSub = (_selectedSubRegion == subRegion) ? null : subRegion;
    setState(() {
      _selectedSubRegion = nextSub;
    });

    if (nextSub == null) {
      _animateMapTransformTo(Matrix4.identity());
    } else {
      _focusOnSubRegion(nextSub);
    }
  }

  @override
  Widget build(BuildContext context) {
    final counts = _regionCounts;
    final subCounts = _subRegionCounts;
    final visitedCounts = _visitedRegionCounts;
    final visitedSubCounts = _visitedSubRegionCounts;
    final conqueredRegionTotal = visitedCounts.keys
        .where((r) => AppPresets.regions.contains(r))
        .length;
    final visitedInCurrentSelection = _selectedRegion == null
        ? widget.archivedPlaceItems.length
        : (_selectedSubRegion == null
              ? (visitedCounts[_selectedRegion!] ?? 0)
              : (visitedSubCounts[_selectedSubRegion!] ?? 0));
    final filteredItems = _filteredSheetItems;
    final currentMapAsset = _selectedRegion == null
        ? AppPresets.nationalMapAsset
        : (AppPresets.regionMapAssets[_selectedRegion!] ??
              AppPresets.nationalMapAsset);
    final subRegionList = RegionSubdivisions.getSubRegions(_selectedRegion);
    final subRegionCoords = RegionSubdivisions.getCoordinates(_selectedRegion);
    final selectedSubPolygon = DistrictPolygons.getPolygon(
      _selectedRegion,
      _selectedSubRegion,
    );
    final mapAspectRatio = RegionSubdivisions.getMapAspectRatio(
      _selectedRegion,
    );

    return Stack(
      children: [
        // ==================== [1. 배경: 지도 캔버스] ====================
        Positioned.fill(
          bottom: MediaQuery.of(context).size.height * 0.26,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _mapViewportSize = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              return Container(
                color: const Color(0xFFEFF3F8),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                  child: GestureDetector(
                    key: ValueKey(_selectedRegion ?? 'national_map'),
                    onDoubleTapDown: (details) {
                      _lastDoubleTapLocalPos = details.localPosition;
                    },
                    onDoubleTap: _handleDoubleTapZoom,
                    child: InteractiveViewer(
                      transformationController: _mapTransformController,
                      boundaryMargin: const EdgeInsets.all(80),
                      minScale: MapZoomHelper.minScale,
                      maxScale: MapZoomHelper.maxScale,
                      panEnabled: true,
                      scaleEnabled: true,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(
                            _selectedRegion == null ? 0 : 18.0,
                          ),
                          child: AspectRatio(
                            aspectRatio: mapAspectRatio,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  currentMapAsset,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return _buildMissingAssetGuide(
                                      currentMapAsset,
                                    );
                                  },
                                ),
                                if (_selectedRegion == null)
                                  ...AppPresets.regions.map((region) {
                                    final alignment =
                                        AppPresets
                                            .regionBadgeAlignments[region] ??
                                        Alignment.center;
                                    final count = counts[region] ?? 0;
                                    final visited = visitedCounts[region] ?? 0;
                                    return Align(
                                      alignment: alignment,
                                      child: _buildMapBadge(
                                        region,
                                        count,
                                        visitedCount: visited,
                                      ),
                                    );
                                  })
                                else if (subRegionCoords.isNotEmpty) ...[
                                  // 선택되지 않은 구 배지 (스포트라이트 시 딤·블러 아래에 배치)
                                  ...subRegionCoords.entries
                                      .where(
                                        (entry) =>
                                            entry.key != _selectedSubRegion,
                                      )
                                      .map((entry) {
                                        final subName = entry.key;
                                        final coord = entry.value;
                                        final count = subCounts[subName] ?? 0;
                                        final visited =
                                            visitedSubCounts[subName] ?? 0;
                                        final isDimmed =
                                            _selectedSubRegion != null;
                                        return Align(
                                          alignment: Alignment(
                                            coord.x,
                                            coord.y,
                                          ),
                                          child: _buildSubRegionBadge(
                                            name: subName,
                                            count: count,
                                            visitedCount: visited,
                                            isSelected: false,
                                            isDimmed: isDimmed,
                                          ),
                                        );
                                      }),

                                  // 하위 구 선택 시 실제 지도 경계선 모양 그대로 강조 (나머지 영역은 깔끔하게 어둡게 처리)
                                  if (_selectedSubRegion != null &&
                                      subRegionCoords.containsKey(
                                        _selectedSubRegion!,
                                      )) ...[
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: ClipPath(
                                          clipper: selectedSubPolygon != null
                                              ? _DistrictPolygonHoleClipper(
                                                  polygon: selectedSubPolygon,
                                                )
                                              : _SpotlightHoleClipper(
                                                  alignment: Alignment(
                                                    subRegionCoords[
                                                            _selectedSubRegion!]!
                                                        .x,
                                                    subRegionCoords[
                                                            _selectedSubRegion!]!
                                                        .y,
                                                  ),
                                                  radiusFactor: 0.16,
                                                ),
                                          child: Container(
                                            color: const Color(
                                              0xFF191F28,
                                            ).withValues(alpha: 0.48),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: CustomPaint(
                                          painter: selectedSubPolygon != null
                                              ? _DistrictPolygonBorderPainter(
                                                  polygon: selectedSubPolygon,
                                                )
                                              : _SpotlightRingPainter(
                                                  alignment: Alignment(
                                                    subRegionCoords[
                                                            _selectedSubRegion!]!
                                                        .x,
                                                    subRegionCoords[
                                                            _selectedSubRegion!]!
                                                        .y,
                                                  ),
                                                  radiusFactor: 0.16,
                                                ),
                                        ),
                                      ),
                                    ),
                                    // 선택된 구 배지는 스포트라이트 위에서 선명하게 표시
                                    Align(
                                      alignment: Alignment(
                                        subRegionCoords[_selectedSubRegion!]!.x,
                                        subRegionCoords[_selectedSubRegion!]!.y,
                                      ),
                                      child: _buildSubRegionBadge(
                                        name: _selectedSubRegion!,
                                        count:
                                            subCounts[_selectedSubRegion!] ?? 0,
                                        visitedCount:
                                            visitedSubCounts[
                                                _selectedSubRegion!] ??
                                            0,
                                        isSelected: true,
                                        isDimmed: false,
                                      ),
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // ==================== [2. 상단 상태 바 & 우측 확대/축소 컨트롤] ====================
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (_selectedRegion != null)
                Flexible(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          elevation: 3,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onPressed: () => _selectRegion(null),
                        icon: const Icon(Icons.arrow_back, size: 17),
                        label: Text(
                          _selectedSubRegion == null
                              ? '전국 지도 ($_selectedRegion)'
                              : '$_selectedRegion · $_selectedSubRegion',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (_selectedSubRegion != null)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF191F28),
                            foregroundColor: Colors.white,
                            elevation: 2,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          onPressed: () => _selectSubRegion(null),
                          child: Text(
                            '$_selectedRegion 전체 보기',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    '저장 ${widget.placeItems.length}곳 · 정복 $conqueredRegionTotal/16',
                    style: const TextStyle(
                      color: Color(0xFF191F28),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: '확대',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add, size: 20),
                      onPressed: _zoomIn,
                    ),
                    const Divider(height: 1, thickness: 1),
                    IconButton(
                      tooltip: '축소',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove, size: 20),
                      onPressed: _zoomOut,
                    ),
                    const Divider(height: 1, thickness: 1),
                    IconButton(
                      tooltip: '지도 배율 초기화',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.center_focus_weak, size: 19),
                      onPressed: () {
                        setState(() {
                          _mapTransformController.value = Matrix4.identity();
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ==================== [3. 하단 슬라이드 시트 (드래그 및 제어 개선)] ====================
        DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: 0.34,
          minChildSize: 0.22,
          maxChildSize: 0.86,
          snap: true, // 에뮬레이터/모바일 터치 드래그 감도를 높이기 위해 snap 활성화 및 스냅포인트 지정
          snapSizes: const [0.22, 0.34, 0.58, 0.86],
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 14,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: CustomScrollView(
                controller: scrollController,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 42,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      _selectedRegion == null
                                          ? '전국 저장 장소 (${filteredItems.length})'
                                          : _selectedSubRegion == null
                                              ? '$_selectedRegion 저장 장소 (${filteredItems.length})'
                                              : '$_selectedRegion · $_selectedSubRegion (${filteredItems.length})',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (visitedInCurrentSelection > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF0E6),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          '✓ $visitedInCurrentSelection곳 정복',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFFFF6F0F),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (_selectedRegion != null)
                                TextButton(
                                  onPressed: () => _selectRegion(null),
                                  child: const Text('전체 지역 초기화'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 36,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                _buildRegionFilterChip(
                                  label: '전국 전체 (${widget.placeItems.length})',
                                  isSelected: _selectedRegion == null,
                                  onTap: () => _selectRegion(null),
                                ),
                                const SizedBox(width: 6),
                                ...AppPresets.regions.map((region) {
                                  final count = counts[region] ?? 0;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: _buildRegionFilterChip(
                                      label: '$region $count',
                                      isSelected: _selectedRegion == region,
                                      hasItems: count > 0,
                                      onTap: () => _selectRegion(region),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          if (_selectedRegion != null &&
                              subRegionList.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 34,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  _buildSubRegionFilterChip(
                                    label: '$_selectedRegion 전체',
                                    isSelected: _selectedSubRegion == null,
                                    onTap: () => _selectSubRegion(null),
                                  ),
                                  const SizedBox(width: 6),
                                  ...subRegionList.map((sub) {
                                    final subCount = subCounts[sub] ?? 0;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: _buildSubRegionFilterChip(
                                        label: subCount > 0
                                            ? '$sub $subCount'
                                            : sub,
                                        isSelected: _selectedSubRegion == sub,
                                        hasItems: subCount > 0,
                                        onTap: () => _selectSubRegion(sub),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          const Divider(height: 1),
                        ],
                      ),
                    ),
                  ),
                  if (filteredItems.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _selectedRegion == null
                                ? '저장된 장소가 없습니다.'
                                : '$_selectedRegion 지역에 저장된 장소가 없습니다.\n홈 화면에서 새 장소를 추가해 보세요!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = filteredItems[index];
                        return Material(
                          color: Colors.white,
                          child: ListTile(
                            onTap: () => widget.onItemTap(item),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
                            leading: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4F6F8),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: const Icon(
                                Icons.place,
                                color: Colors.black87,
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              '${item.displayLocation} · ${item.tags.join(" ")} · ${item.memoOrPrice}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: Colors.grey,
                            ),
                          ),
                        );
                      }, childCount: filteredItems.length),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // 시·도 상세 지도 위 하위 구/시·군 배지 (선택 시 오렌지 강조 + 확대, 방문 정복 시 ✓ 스탬프)
  Widget _buildSubRegionBadge({
    required String name,
    required int count,
    int visitedCount = 0,
    required bool isSelected,
    required bool isDimmed,
  }) {
    final bool hasItems = count > 0;
    final bool isConquered = visitedCount > 0;
    final shortName = name.endsWith('구') && name.length >= 3
        ? name.substring(0, name.length - 1)
        : name;

    return GestureDetector(
      onTap: () => _selectSubRegion(name),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: isDimmed ? 0.30 : 1.0,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 220),
          scale: 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: EdgeInsets.symmetric(
              horizontal: isSelected ? 6 : 5.5,
              vertical: 2.5,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF191F28)
                  : (hasItems || isConquered
                        ? const Color(0xFF333D4B)
                        : Colors.white.withValues(alpha: 0.90)),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: isSelected
                    ? Colors.white
                    : (isConquered
                          ? Colors.amberAccent
                          : (hasItems
                                ? Colors.white70
                                : const Color(0xFFD1D6DB))),
                width: isSelected ? 1.2 : 0.8,
              ),
              boxShadow: [
                if (isSelected || hasItems || isConquered)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isSelected ? 0.24 : 0.14),
                    blurRadius: isSelected ? 5 : 3,
                    offset: const Offset(0, 1.5),
                  ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isConquered) ...[
                  const Icon(
                    Icons.verified,
                    size: 10,
                    color: Colors.amberAccent,
                  ),
                  const SizedBox(width: 2),
                ],
                Text(
                  isSelected ? name : shortName,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: isSelected || hasItems || isConquered
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: isSelected || hasItems || isConquered
                        ? Colors.white
                        : const Color(0xFF333D4B),
                  ),
                ),
                if (hasItems) ...[
                  const SizedBox(width: 2.5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3.5,
                      vertical: 0.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6F0F),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubRegionFilterChip({
    required String label,
    required bool isSelected,
    bool hasItems = true,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFD9541E)
              : (hasItems ? const Color(0xFFF3EEE3) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFD9541E)
                : (hasItems ? const Color(0xFFE0D6C6) : Colors.grey.shade300),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected || hasItems
                ? FontWeight.w700
                : FontWeight.w500,
            color: isSelected
                ? Colors.white
                : (hasItems ? const Color(0xFF111111) : Colors.grey.shade600),
          ),
        ),
      ),
    );
  }

  Widget _buildMapBadge(String region, int count, {int visitedCount = 0}) {
    final bool hasItems = count > 0;
    final bool isConquered = visitedCount > 0;
    final bool isHighlighted = isConquered || hasItems;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => _selectRegion(region, expandSheet: true),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isHighlighted ? 6.5 : 5,
            vertical: isHighlighted ? 3 : 2,
          ),
          decoration: BoxDecoration(
            color: isConquered
                ? const Color(0xFFFF6F0F)
                : (hasItems
                      ? const Color(0xFF191F28)
                      : Colors.white.withValues(alpha: 0.92)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isHighlighted
                  ? Colors.white
                  : const Color(0xFFD1D6DB),
              width: isHighlighted ? 1.2 : 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isHighlighted ? 0.16 : 0.06),
                blurRadius: isHighlighted ? 5 : 2,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isConquered) ...[
                const Icon(Icons.verified, size: 10.5, color: Colors.white),
                const SizedBox(width: 2),
              ],
              Text(
                region,
                style: TextStyle(
                  fontSize: isHighlighted ? 10 : 9.5,
                  fontWeight: isHighlighted
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: isHighlighted
                      ? Colors.white
                      : const Color(0xFF4E5968),
                ),
              ),
              if (hasItems) ...[
                const SizedBox(width: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 0.5,
                  ),
                  decoration: BoxDecoration(
                    color: isConquered ? Colors.white : const Color(0xFFFF6F0F),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: isConquered
                          ? const Color(0xFFFF6F0F)
                          : Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegionFilterChip({
    required String label,
    required bool isSelected,
    bool hasItems = true,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? const Color(0xFF191F28) : const Color(0xFFF2F4F6),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? Colors.white
                  : (hasItems
                        ? const Color(0xFF333D4B)
                        : const Color(0xFF8B95A1)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMissingAssetGuide(String assetPath) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade900, // 👈 요청하신 Colors.grey.shade900 반영 완료
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.image_not_supported_outlined,
              color: Colors.amberAccent,
              size: 40,
            ),
            const SizedBox(height: 10),
            Text(
              '지도 이미지를 찾을 수 없습니다:\n$assetPath',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'assets/maps/ 폴더에 영문 파일명으로 이미지가 잘 들어 있는지 확인해 주세요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

/// 선택한 구 주변만 원형 스포트라이트로 뚫어 나머지를 어둡게/블러 처리하는 클리퍼
class _SpotlightHoleClipper extends CustomClipper<Path> {
  final Alignment alignment;
  final double radiusFactor;

  const _SpotlightHoleClipper({
    required this.alignment,
    required this.radiusFactor,
  });

  @override
  Path getClip(Size size) {
    final center = alignment.alongSize(size);
    final radius = size.shortestSide * radiusFactor;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(covariant _SpotlightHoleClipper oldClipper) {
    return oldClipper.alignment != alignment ||
        oldClipper.radiusFactor != radiusFactor;
  }
}

/// 스포트라이트 외곽을 부드럽게 감싸는 오렌지 링 페인터
class _SpotlightRingPainter extends CustomPainter {
  final Alignment alignment;
  final double radiusFactor;

  const _SpotlightRingPainter({
    required this.alignment,
    required this.radiusFactor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = alignment.alongSize(size);
    final radius = size.shortestSide * radiusFactor;

    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.transparent,
          const Color(0xFFFF6F0F).withValues(alpha: 0.14),
          const Color(0xFFFF6F0F).withValues(alpha: 0.0),
        ],
        stops: const [0.72, 0.96, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.15));
    canvas.drawCircle(center, radius * 1.15, haloPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFFFF6F0F).withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightRingPainter oldDelegate) {
    return oldDelegate.alignment != alignment ||
        oldDelegate.radiusFactor != radiusFactor;
  }
}

/// 선택한 구의 실제 행정경계선 폴리곤만 구멍 뚫어 나머지를 어둡게/블러 처리하는 클리퍼
class _DistrictPolygonHoleClipper extends CustomClipper<Path> {
  final List<({double x, double y})> polygon;

  const _DistrictPolygonHoleClipper({required this.polygon});

  @override
  Path getClip(Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    if (polygon.length >= 3) {
      final districtPath = Path()
        ..moveTo(polygon.first.x * size.width, polygon.first.y * size.height);
      for (int i = 1; i < polygon.length; i++) {
        districtPath.lineTo(
          polygon[i].x * size.width,
          polygon[i].y * size.height,
        );
      }
      districtPath.close();
      path.addPath(districtPath, Offset.zero);
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _DistrictPolygonHoleClipper oldClipper) {
    return oldClipper.polygon != polygon;
  }
}

/// 선택한 구의 실제 행정경계선 모양대로 오렌지 테두리 + 은은한 하이라이트를 그리는 페인터
class _DistrictPolygonBorderPainter extends CustomPainter {
  final List<({double x, double y})> polygon;

  const _DistrictPolygonBorderPainter({required this.polygon});

  @override
  void paint(Canvas canvas, Size size) {
    if (polygon.length < 3) return;

    final districtPath = Path()
      ..moveTo(polygon.first.x * size.width, polygon.first.y * size.height);
    for (int i = 1; i < polygon.length; i++) {
      districtPath.lineTo(
        polygon[i].x * size.width,
        polygon[i].y * size.height,
      );
    }
    districtPath.close();

    // 선택 구 내부를 은은하게 밝혀 주변 어두운 지도와 자연스럽게 대비
    final fillPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;
    canvas.drawPath(districtPath, fillPaint);

    // 실제 행정경계선 모양의 깔끔한 차콜 실선 테두리
    final borderPaint = Paint()
      ..color = const Color(0xFF191F28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(districtPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _DistrictPolygonBorderPainter oldDelegate) {
    return oldDelegate.polygon != polygon;
  }
}
