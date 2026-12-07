import 'package:flutter/material.dart';

import '../models/curation_item.dart';

class ArchiveTabView extends StatefulWidget {
  final List<CurationItem> archivedItems;
  final ValueChanged<CurationItem> onItemTap;
  final ValueChanged<CurationItem> onRestoreItem;
  final ValueChanged<CurationItem> onDeleteItem;

  const ArchiveTabView({
    super.key,
    required this.archivedItems,
    required this.onItemTap,
    required this.onRestoreItem,
    required this.onDeleteItem,
  });

  @override
  State<ArchiveTabView> createState() => _ArchiveTabViewState();
}

class _ArchiveTabViewState extends State<ArchiveTabView> {
  String _filter = 'all';

  List<CurationItem> get _filteredItems {
    return widget.archivedItems.where((item) {
      switch (_filter) {
        case 'good':
          return item.evaluation == 'good';
        case 'bad':
          return item.evaluation == 'bad';
        case 'place':
          return item.type == ItemType.place;
        case 'item':
          return item.type == ItemType.item;
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.archivedItems.length;
    final goodCount = widget.archivedItems
        .where((e) => e.evaluation == 'good')
        .length;
    final badCount = widget.archivedItems
        .where((e) => e.evaluation == 'bad')
        .length;
    final items = _filteredItems;

    return Container(
      color: const Color(0xFFF2F4F6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 상단 요약 + 필터 영역 (토스 스타일 플랫 화이트 헤더)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '완료한 기록 $total개',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: Color(0xFF191F28),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '추천 $goodCount건 · 아쉬움 $badCount건',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF8B95A1),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildFilterChip('전체', 'all'),
                      const SizedBox(width: 6),
                      _buildFilterChip('추천', 'good'),
                      const SizedBox(width: 6),
                      _buildFilterChip('아쉬움', 'bad'),
                      const SizedBox(width: 6),
                      _buildFilterChip('방문 완료', 'place'),
                      const SizedBox(width: 6),
                      _buildFilterChip('구매 완료', 'item'),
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
                            Icons.bookmark_border_rounded,
                            size: 44,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            total == 0
                                ? '아직 완료한 기록이 없어요\n홈에서 카드를 눌러 평가를 남겨보세요'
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
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF191F28)
              : const Color(0xFFF2F4F6),
          borderRadius: BorderRadius.circular(18),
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
