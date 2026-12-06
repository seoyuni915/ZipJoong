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
  // 'all' | 'good' | 'bad' | 'place' | 'item'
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 상단 도장깨기 요약 헤더
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF6F1E6), Color(0xFFEDE5D5)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE3D9C8)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.verified_outlined,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '완료 스탬프 $total개 획득',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111111),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '👍 추천 $goodCount건  ·  👎 아쉬움 $badCount건',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // 필터 칩 바
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              _buildFilterChip('전체', 'all'),
              const SizedBox(width: 6),
              _buildFilterChip('👍 추천', 'good'),
              const SizedBox(width: 6),
              _buildFilterChip('👎 아쉬움', 'bad'),
              const SizedBox(width: 6),
              _buildFilterChip('📍 방문 완료', 'place'),
              const SizedBox(width: 6),
              _buildFilterChip('🛍️ 구매 완료', 'item'),
            ],
          ),
        ),
        const SizedBox(height: 6),

        // 완료 스탬프 기록 리스트
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bookmark_border,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          total == 0
                              ? '아직 찍은 완료 스탬프가 없어요.\n홈이나 지도에서 카드를 눌러 👍/👎 평가를 남겨보세요!'
                              : '선택한 조건에 맞는 완료 기록이 없습니다.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _buildStampCard(items[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF111111) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? const Color(0xFF111111) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildStampCard(CurationItem item) {
    final isGood = item.evaluation == 'good';
    final isPlace = item.type == ItemType.place;

    return InkWell(
      onTap: () => widget.onItemTap(item),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 좌측 스탬프 배지
            Transform.rotate(
              angle: -0.08,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: isGood
                      ? const Color(0xFF111111)
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isGood
                        ? const Color(0xFFD9541E)
                        : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isGood ? '👍' : '👎',
                      style: const TextStyle(fontSize: 22),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isGood ? '추천' : '아쉬움',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isGood ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),

            // 우측 내용
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3EEE3),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isPlace
                              ? '방문 완료 · ${item.region ?? "지역 미지정"}'
                              : '구매 완료 · 온라인',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111111),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  if (item.memoOrPrice.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.memoOrPrice,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: item.tags
                              .map(
                                (t) => Text(
                                  t,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade600,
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
                                horizontal: 8,
                              ),
                              minimumSize: const Size(0, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => widget.onRestoreItem(item),
                            child: const Text(
                              '다시 꺼내기',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Colors.grey,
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
    );
  }
}
