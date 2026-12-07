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

  String _pickFilter = 'all';
  String _selectedRegion = '전체';
  String? _pickedItemId;
  int _pickRollCount = 0;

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

  List<String> get _availableRegions {
    final regions = <String>{};
    for (final item in widget.activeItems) {
      if (item.type == ItemType.place && item.region != null) {
        regions.add(item.region!);
      }
    }
    return ['전체', ...regions];
  }

  CurationItem? get _currentPickedItem {
    final list = _candidates;
    if (list.isEmpty) return null;
    if (_pickedItemId != null) {
      final found = list.where((e) => e.id == _pickedItemId);
      if (found.isNotEmpty) return found.first;
    }
    return list.first;
  }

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

    return Container(
      color: const Color(0xFFF2F4F6),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          // 섹션 1: 랜덤 카드 뽑기 (토스 스타일 화이트 카드)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '오늘 어디 갈지 고민된다면',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: Color(0xFF191F28),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '저장해둔 항목 중에서 랜덤으로 하나 골라드려요',
                  style: TextStyle(fontSize: 13.5, color: Color(0xFF8B95A1)),
                ),
                const SizedBox(height: 16),

                // 1차 필터
                Row(
                  children: [
                    _buildFilterChip('전체', 'all'),
                    const SizedBox(width: 6),
                    _buildFilterChip('장소', 'place'),
                    const SizedBox(width: 6),
                    _buildFilterChip('물건', 'item'),
                  ],
                ),

                // 2차 지역 필터
                if (_pickFilter != 'item' && availableRegions.length > 1) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 32,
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
                            padding: const EdgeInsets.symmetric(horizontal: 11),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFFFFF0E6)
                                  : const Color(0xFFF2F4F6),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              region == '전체' ? '전 지역' : region,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? const Color(0xFFFF6F0F)
                                    : const Color(0xFF4E5968),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                if (picked == null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      children: [
                        Text(
                          '조건에 맞는 항목이 없어요',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF333D4B),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '홈에서 링크를 추가하거나 다른 조건을 골라보세요',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8B95A1),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                    child: _buildPickCard(
                      picked,
                      key: ValueKey('${picked.id}_$_pickRollCount'),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 섹션 2: 지역별 하루 코스 자동 묶기
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '지역별 하루 코스',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: Color(0xFF191F28),
                      ),
                    ),
                    Text(
                      '${courses.length}개 지역',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8B95A1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  '같은 지역에 저장한 장소를 동선 순으로 묶어봤어요',
                  style: TextStyle(fontSize: 13, color: Color(0xFF8B95A1)),
                ),
                const SizedBox(height: 16),

                if (courses.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      '장소 링크를 추가하면 지역별 코스가 자동으로 만들어져요',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF8B95A1)),
                    ),
                  )
                else
                  ...courses.map(
                    (entry) => _buildRegionCourseCard(entry.key, entry.value),
                  ),
              ],
            ),
          ),
        ],
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF191F28)
              : const Color(0xFFF2F4F6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF4E5968),
          ),
        ),
      ),
    );
  }

  Widget _buildPickCard(CurationItem item, {required Key key}) {
    final isPlace = item.type == ItemType.place;
    return Container(
      key: key,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0E6),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPlace ? item.displayLocation : '온라인 물건',
                  style: const TextStyle(
                    color: Color(0xFFFF6F0F),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '후보 ${_candidates.length}건',
                style: const TextStyle(
                  color: Color(0xFF8B95A1),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.title,
            style: const TextStyle(
              color: Color(0xFF191F28),
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
          if (item.memoOrPrice.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.memoOrPrice,
              style: const TextStyle(
                color: Color(0xFF4E5968),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (item.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.tags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tag,
                        style: const TextStyle(
                          color: Color(0xFF6B7684),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE5E8EB),
                      foregroundColor: const Color(0xFF333D4B),
                    ),
                    onPressed: _rollRandomPick,
                    child: const Text(
                      '다시 뽑기',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6F0F),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => widget.onItemTap(item),
                    child: const Text(
                      '자세히 보기',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$region 코스',
                style: const TextStyle(
                  color: Color(0xFF191F28),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                isFullCourse ? '${spots.length}곳 조합' : '1곳 저장됨',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isFullCourse
                      ? const Color(0xFFFF6F0F)
                      : const Color(0xFF8B95A1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(spots.length, (index) {
            final spot = spots[index];
            final isLast = index == spots.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 22,
                    child: Column(
                      children: [
                        const SizedBox(height: 10),
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Color(0xFF191F28),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 1.5,
                              color: const Color(0xFFD1D6DB),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () => widget.onItemTap(spot),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _courseStepLabel(spot, index),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFFF6F0F),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  spot.title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF191F28),
                                  ),
                                ),
                                if (spot.memoOrPrice.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    spot.memoOrPrice,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF8B95A1),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
