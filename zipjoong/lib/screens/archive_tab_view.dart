import 'package:flutter/material.dart';

import '../models/curation_item.dart';

class ArchiveTabView extends StatefulWidget {
  final List<CurationItem> archivedItems;
  final String searchQuery;
  final ValueChanged<CurationItem> onItemTap;
  final ValueChanged<CurationItem> onRestoreItem;
  final ValueChanged<CurationItem> onDeleteItem;

  const ArchiveTabView({
    super.key,
    required this.archivedItems,
    this.searchQuery = '',
    required this.onItemTap,
    required this.onRestoreItem,
    required this.onDeleteItem,
  });

  @override
  State<ArchiveTabView> createState() => _ArchiveTabViewState();
}

class _ArchiveTabViewState extends State<ArchiveTabView> {
  // 홈 화면과 동일하게 장소(방문 완료) | 위시템(구매 완료) 1줄 밑줄 탭 분리
  ItemType _archiveMode = ItemType.place;
  String _evalFilter = 'all';

  List<CurationItem> get _modeItems =>
      widget.archivedItems.where((e) => e.type == _archiveMode).toList();

  List<CurationItem> get _filteredItems {
    final q = widget.searchQuery.trim().toLowerCase();
    return _modeItems.where((item) {
      if (_evalFilter == 'good' && item.evaluation != 'good') return false;
      if (_evalFilter == 'bad' && item.evaluation != 'bad') return false;
      if (q.isNotEmpty) {
        final match = item.title.toLowerCase().contains(q) ||
            item.memoOrPrice.toLowerCase().contains(q) ||
            (item.region ?? '').toLowerCase().contains(q) ||
            (item.subRegion ?? '').toLowerCase().contains(q) ||
            item.tags.any((t) => t.toLowerCase().contains(q));
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  void _onArchiveModeChanged(ItemType mode) {
    if (_archiveMode == mode) return;
    setState(() {
      _archiveMode = mode;
      _evalFilter = 'all';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPlaceMode = _archiveMode == ItemType.place;
    final placeCount = widget.archivedItems
        .where((e) => e.type == ItemType.place)
        .length;
    final itemCount = widget.archivedItems
        .where((e) => e.type == ItemType.item)
        .length;
    final modeItems = _modeItems;
    final goodCount = modeItems.where((e) => e.evaluation == 'good').length;
    final badCount = modeItems.where((e) => e.evaluation == 'bad').length;
    final items = _filteredItems;

    return Container(
      color: const Color(0xFFF2F4F6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 홈과 동일한 1줄 밑줄 탭 (장소 | 위시템)
          Container(
            color: Colors.white,
            child: Column(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFF2F4F6), width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _onArchiveModeChanged(ItemType.place),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: isPlaceMode
                                      ? const Color(0xFF191F28)
                                      : Colors.transparent,
                                  width: 2.2,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '장소',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isPlaceMode
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isPlaceMode
                                        ? const Color(0xFF191F28)
                                        : const Color(0xFF8B95A1),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$placeCount',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isPlaceMode
                                        ? const Color(0xFFFF6F0F)
                                        : const Color(0xFFB0B8C1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _onArchiveModeChanged(ItemType.item),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: !isPlaceMode
                                      ? const Color(0xFF191F28)
                                      : Colors.transparent,
                                  width: 2.2,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '위시템',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: !isPlaceMode
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: !isPlaceMode
                                        ? const Color(0xFF191F28)
                                        : const Color(0xFF8B95A1),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$itemCount',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: !isPlaceMode
                                        ? const Color(0xFFFF6F0F)
                                        : const Color(0xFFB0B8C1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. 깔끔한 1줄 평가 필터 + 요약
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _buildFilterChip('전체', 'all'),
                          const SizedBox(width: 6),
                          _buildFilterChip('추천', 'good'),
                          const SizedBox(width: 6),
                          _buildFilterChip('아쉬움', 'bad'),
                        ],
                      ),
                      Text(
                        '${isPlaceMode ? "방문" : "구매"} ${modeItems.length} · 추천 $goodCount · 아쉬움 $badCount',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF8B95A1),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 완료 기록 리스트
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPlaceMode
                                ? Icons.place_outlined
                                : Icons.shopping_bag_outlined,
                            size: 44,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            modeItems.isEmpty
                                ? (isPlaceMode
                                      ? '아직 방문 완료한 장소가 없어요\n홈에서 장소를 눌러 평가를 남겨보세요'
                                      : '아직 구매 완료한 위시템이 없어요\n홈 위시템에서 평가를 남겨보세요')
                                : '선택한 조건에 맞는 기록이 없어요',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF8B95A1),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _buildRecordCard(items[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _evalFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _evalFilter = value),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF191F28)
              : const Color(0xFFF2F4F6),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF4E5968),
          ),
        ),
      ),
    );
  }

  Widget _buildRecordCard(CurationItem item) {
    final isGood = item.evaluation == 'good';
    final isPlace = item.type == ItemType.place;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => widget.onItemTap(item),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 깔끔한 원형/라운드 평가 아이콘
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isGood
                      ? const Color(0xFFFFF0E6)
                      : const Color(0xFFF2F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isGood
                      ? Icons.thumb_up_rounded
                      : Icons.thumb_down_alt_rounded,
                  size: 20,
                  color: isGood
                      ? const Color(0xFFFF6F0F)
                      : const Color(0xFF8B95A1),
                ),
              ),
              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isGood ? '추천' : '아쉬움',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isGood
                                ? const Color(0xFFFF6F0F)
                                : const Color(0xFF8B95A1),
                          ),
                        ),
                        const Text(
                          ' · ',
                          style: TextStyle(color: Color(0xFFB0B8C1)),
                        ),
                        Expanded(
                          child: Text(
                            isPlace
                                ? '방문 완료 · ${item.displayLocation}'
                                : '구매 완료 · 온라인',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF8B95A1),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF191F28),
                      ),
                    ),
                    if (item.memoOrPrice.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.memoOrPrice,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF4E5968),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: item.tags
                                .map(
                                  (t) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF2F4F6),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      t,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF6B7684),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                minimumSize: const Size(0, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                foregroundColor: const Color(0xFF4E5968),
                              ),
                              onPressed: () => widget.onRestoreItem(item),
                              child: const Text(
                                '다시 꺼내기',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: Color(0xFFB0B8C1),
                              ),
                              onPressed: () => widget.onDeleteItem(item),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
