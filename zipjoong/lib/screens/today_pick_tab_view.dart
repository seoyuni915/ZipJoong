import 'dart:math';

import 'package:flutter/material.dart';

import '../models/curation_item.dart';

class TodayPickTabView extends StatefulWidget {
  final List<CurationItem> activeItems;
  final ValueChanged<CurationItem> onItemTap;

  const TodayPickTabView({
    super.key,
    required this.activeItems,
    required this.onItemTap,
  });

  @override
  State<TodayPickTabView> createState() => _TodayPickTabViewState();
}

class _TodayPickTabViewState extends State<TodayPickTabView> {
  final Random _random = Random();

  // 'all' | 'place' | 'item'
  String _pickFilter = 'all';
  String _selectedRegion = '전체';
  String? _pickedItemId;
  int _pickRollCount = 0;

  // 현재 필터 조건에 맞는 후보 리스트
  List<CurationItem> get _candidates {
    return widget.activeItems.where((item) {
      if (_pickFilter == 'place' && item.type != ItemType.place) return false;
      if (_pickFilter == 'item' && item.type != ItemType.item) return false;
      if (_pickFilter != 'item' &&
          _selectedRegion != '전체' &&
          item.region != _selectedRegion) {
        return false;
      }
      return true;
    }).toList();
  }

  // 저장된 장소가 있는 지역 목록
  List<String> get _availableRegions {
    final regions = <String>{};
    for (final item in widget.activeItems) {
      if (item.type == ItemType.place && item.region != null) {
        regions.add(item.region!);
      }
    }
    return ['전체', ...regions];
  }

  // 현재 선택되어 화면에 보여줄 픽 아이템
  CurationItem? get _currentPickedItem {
    final list = _candidates;
    if (list.isEmpty) return null;
    if (_pickedItemId != null) {
      final found = list.where((e) => e.id == _pickedItemId);
      if (found.isNotEmpty) return found.first;
    }
    return list.first;
  }

  // 랜덤 다시 뽑기
  void _rollRandomPick() {
    final list = _candidates;
    if (list.isEmpty) return;

    CurationItem next;
    if (list.length == 1) {
      next = list.first;
    } else {
      final others = list.where((e) => e.id != _currentPickedItem?.id).toList();
      next = others[_random.nextInt(others.length)];
    }

    setState(() {
      _pickedItemId = next.id;
      _pickRollCount++;
    });
  }

  // 지역별 하루 코스 자동 묶기 (장소 아이템을 지역별로 묶고 맛집 -> 카페 -> 전시/여행 순으로 정렬)
  List<MapEntry<String, List<CurationItem>>> get _regionalCourses {
    final Map<String, List<CurationItem>> grouped = {};
    for (final item in widget.activeItems) {
      if (item.type != ItemType.place || item.region == null) continue;
      grouped.putIfAbsent(item.region!, () => []).add(item);
    }

    int coursePriority(CurationItem item) {
      if (item.tags.any((t) => t.contains('맛집'))) return 0;
      if (item.tags.any((t) => t.contains('카페'))) return 1;
      if (item.tags.any((t) => t.contains('전시') || t.contains('팝업'))) {
        return 2;
      }
      return 3;
    }

    for (final entry in grouped.entries) {
      entry.value.sort(
        (a, b) => coursePriority(a).compareTo(coursePriority(b)),
      );
    }

    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return entries;
  }

  String _courseStepLabel(CurationItem item, int index) {
    if (item.tags.any((t) => t.contains('맛집'))) return '식사 · 맛집';
    if (item.tags.any((t) => t.contains('카페'))) return '디저트 · 카페';
    if (item.tags.any((t) => t.contains('전시') || t.contains('팝업'))) {
      return '구경 · 전시/팝업';
    }
    if (item.tags.any((t) => t.contains('여행') || t.contains('명소'))) {
      return '산책 · 명소';
    }
    return '코스 ${index + 1}';
  }

  @override
  Widget build(BuildContext context) {
    final picked = _currentPickedItem;
    final courses = _regionalCourses;
    final availableRegions = _availableRegions;

    if (!availableRegions.contains(_selectedRegion)) {
      _selectedRegion = '전체';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      children: [
        // ==================== [섹션 1: 오늘 여기 어때? 랜덤 카드 뽑기] ====================
        const Text(
          '오늘의 픽',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '저장만 해두고 고민될 때, 버튼 한 번으로 오늘의 선택을 뽑아보세요.',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 16),

        // 1차 필터 (전체 / 장소 / 물건)
        Row(
          children: [
            _buildFilterChip('전체', 'all'),
            const SizedBox(width: 8),
            _buildFilterChip('📍 장소', 'place'),
            const SizedBox(width: 8),
            _buildFilterChip('🛍️ 물건', 'item'),
          ],
        ),

        // 2차 지역 필터 (물건 전용이 아닐 때)
        if (_pickFilter != 'item' && availableRegions.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: availableRegions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final region = availableRegions[index];
                final selected = _selectedRegion == region;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedRegion = region;
                      _pickedItemId = null;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFD9541E)
                          : const Color(0xFFF3EEE3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      region == '전체' ? '전 지역' : region,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 16),

        // 랜덤 픽 결과 카드
        if (picked == null)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xFFF3EEE3),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  size: 40,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(height: 10),
                const Text(
                  '조건에 맞는 저장 항목이 없어요',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '홈 탭에서 링크를 추가하거나 다른 조건을 선택해 보세요.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          )
        else
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, anim) {
              return FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                  child: child,
                ),
              );
            },
            child: _buildPickHeroCard(
              picked,
              key: ValueKey('${picked.id}_$_pickRollCount'),
            ),
          ),

        const SizedBox(height: 32),

        // ==================== [섹션 2: 지역별 하루 코스 자동 묶기] ====================
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '지역별 하루 코스',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EEE3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '총 ${courses.length}개 지역',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111111),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '같은 지역에 모아둔 맛집·카페·전시를 하루 동선으로 묶어드려요.',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 14),

        if (courses.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '아직 저장된 장소가 없습니다.\n장소 링크를 추가하면 지역별 코스가 자동으로 만들어집니다.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          )
        else
          ...courses.map(
            (entry) => _buildRegionCourseCard(entry.key, entry.value),
          ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _pickFilter == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _pickFilter = value;
          _pickedItemId = null;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF111111) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF111111) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildPickHeroCard(CurationItem item, {required Key key}) {
    final isPlace = item.type == ItemType.place;
    return Container(
      key: key,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1D1B), Color(0xFF111111)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD9541E),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isPlace
                      ? '📍 오늘 여기 어때요 · ${item.region ?? "지역 미지정"}'
                      : '🛍️ 오늘의 위시 픽 · 온라인',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '후보 ${_candidates.length}건',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            item.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          if (item.memoOrPrice.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              isPlace ? '"${item.memoOrPrice}"' : '예상 예산 · ${item.memoOrPrice}',
              style: const TextStyle(
                color: Color(0xFFF3EEE3),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: item.tags
                .map(
                  (tag) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _rollRandomPick,
                  icon: const Icon(Icons.casino_outlined, size: 18),
                  label: const Text(
                    '다시 뽑기',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF3EEE3),
                    foregroundColor: const Color(0xFF111111),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => widget.onItemTap(item),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text(
                    '이걸로 보기',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRegionCourseCard(String region, List<CurationItem> spots) {
    final isFullCourse = spots.length >= 2;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F6F1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7E1D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111111),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$region 코스',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isFullCourse
                        ? '${spots.length}곳 자동 조합'
                        : '1곳 저장됨 (장소 추가 시 코스 완성)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isFullCourse
                          ? const Color(0xFFD9541E)
                          : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(spots.length, (index) {
            final spot = spots[index];
            final isLast = index == spots.length - 1;
            return InkWell(
              onTap: () => widget.onItemTap(spot),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Color(0xFF111111),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (!isLast)
                          Container(
                            width: 2,
                            height: 36,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: Colors.grey.shade300,
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _courseStepLabel(spot, index),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFD9541E),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              spot.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            if (spot.memoOrPrice.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                spot.memoOrPrice,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
