import 'package:flutter/material.dart';

import '../models/curation_item.dart';

class MyPageTabView extends StatefulWidget {
  final List<CurationItem> allItems;
  final List<String> placeTags;
  final List<String> itemTags;
  final void Function(ItemType type, String tag) onAddTag;
  final void Function(ItemType type, String tag) onRemoveTag;
  final VoidCallback onResetSampleData;
  final VoidCallback onClearAllData;

  const MyPageTabView({
    super.key,
    required this.allItems,
    required this.placeTags,
    required this.itemTags,
    required this.onAddTag,
    required this.onRemoveTag,
    required this.onResetSampleData,
    required this.onClearAllData,
  });

  @override
  State<MyPageTabView> createState() => _MyPageTabViewState();
}

class _MyPageTabViewState extends State<MyPageTabView> {
  final TextEditingController _newTagCtrl = TextEditingController();
  ItemType _managingTagType = ItemType.place;

  @override
  void dispose() {
    _newTagCtrl.dispose();
    super.dispose();
  }

  ({String title, String subtitle}) _computePersona() {
    if (widget.allItems.isEmpty) {
      return (
        title: '취향을 모으기 시작한 탐험가',
        subtitle: '링크를 저장하면 나만의 취향 요약이 채워져요',
      );
    }

    final placeCount = widget.allItems
        .where((e) => e.type == ItemType.place)
        .length;
    final itemCount = widget.allItems
        .where((e) => e.type == ItemType.item)
        .length;

    final tagCounts = <String, int>{};
    final regionCounts = <String, int>{};
    for (final item in widget.allItems) {
      for (final tag in item.tags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
      if (item.region != null) {
        regionCounts[item.region!] = (regionCounts[item.region!] ?? 0) + 1;
      }
    }

    final topTag = tagCounts.entries.isEmpty
        ? null
        : (tagCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .first
              .key;
    final topRegion = regionCounts.entries.isEmpty
        ? null
        : (regionCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .first
              .key;

    if (itemCount > placeCount) {
      return (
        title: '위시리스트 컬렉터',
        subtitle: '${topTag ?? "#쇼핑"} 아이템에 가장 관심이 많아요',
      );
    }

    if (topTag == '#카페') {
      return (
        title: '${topRegion ?? "전국"} 카페 탐험가',
        subtitle: '분위기 좋은 카페와 공간을 꾸준히 모으고 있어요',
      );
    }

    if (topTag == '#맛집') {
      return (
        title: '${topRegion ?? "전국"} 맛집 탐험가',
        subtitle: '가고 싶은 맛집을 지역별로 꼼꼼히 정리하고 있어요',
      );
    }

    return (
      title: '${topRegion ?? "전국"} 라이프스타일 큐레이터',
      subtitle: '장소와 물건을 균형 있게 모으고 있어요',
    );
  }

  int _calculateTotalWishBudget() {
    int sum = 0;
    for (final item in widget.allItems) {
      if (item.type == ItemType.item && !item.isArchived) {
        final digitsOnly = item.memoOrPrice.replaceAll(RegExp(r'[^0-9]'), '');
        if (digitsOnly.isNotEmpty) {
          sum += int.tryParse(digitsOnly) ?? 0;
        }
      }
    }
    return sum;
  }

  String _formatWon(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return '${buffer.toString()}원';
  }

  List<MapEntry<String, int>> _topTags() {
    final counts = <String, int>{};
    for (final item in widget.allItems) {
      for (final tag in item.tags) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(4).toList();
  }

  void _confirmAction({
    required String title,
    required String content,
    required String confirmLabel,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: Color(0xFF191F28),
          ),
        ),
        content: Text(
          content,
          style: const TextStyle(fontSize: 14, color: Color(0xFF4E5968)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소', style: TextStyle(color: Color(0xFF8B95A1))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF191F28),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final persona = _computePersona();
    final totalCount = widget.allItems.length;
    final archivedCount = widget.allItems.where((e) => e.isArchived).length;
    final goodCount = widget.allItems
        .where((e) => e.isArchived && e.evaluation == 'good')
        .length;
    final conqueredRegions = widget.allItems
        .where((e) => e.type == ItemType.place && e.region != null)
        .map((e) => e.region!)
        .toSet()
        .length;
    final wishBudget = _calculateTotalWishBudget();
    final topTags = _topTags();
    final currentTagList = _managingTagType == ItemType.place
        ? widget.placeTags
        : widget.itemTags;

    final satisfactionRate = archivedCount == 0
        ? 0
        : ((goodCount / archivedCount) * 100).round();

    return Container(
      color: const Color(0xFFF2F4F6),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          // 1. 내 취향 요약 카드 (토스 스타일 순백 카드)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '전국 16개 시·도 중 $conqueredRegions곳 기록 중',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFF6F0F),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  persona.title,
                  style: const TextStyle(
                    color: Color(0xFF191F28),
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  persona.subtitle,
                  style: const TextStyle(
                    color: Color(0xFF6B7684),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      _buildStatColumn('전체 수집', '$totalCount건'),
                      _buildVerticalDivider(),
                      _buildStatColumn('완료 기록', '$archivedCount개'),
                      _buildVerticalDivider(),
                      _buildStatColumn(
                        '추천 비율',
                        archivedCount == 0 ? '-' : '$satisfactionRate%',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. 위시리스트 예산 & 인기 태그 카드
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '구매 예정 위시리스트 예산',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF8B95A1),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          wishBudget > 0 ? _formatWon(wishBudget) : '등록된 예산 없음',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: Color(0xFF191F28),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0E6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 21,
                        color: Color(0xFFFF6F0F),
                      ),
                    ),
                  ],
                ),
                if (topTags.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Divider(height: 1, color: Color(0xFFF2F4F6)),
                  const SizedBox(height: 16),
                  const Text(
                    '자주 저장한 태그',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF191F28),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...topTags.map((entry) {
                    final ratio = totalCount == 0
                        ? 0.0
                        : entry.value / totalCount;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 86,
                            child: Text(
                              entry.key,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4E5968),
                              ),
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 8,
                                backgroundColor: const Color(0xFFF2F4F6),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFFFF6F0F),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 32,
                            child: Text(
                              '${entry.value}건',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6B7684),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. 내 태그 관리 카드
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
                  '태그 관리',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF191F28),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ChoiceChip(
                      showCheckmark: false,
                      label: Text(
                        '장소 태그',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _managingTagType == ItemType.place
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _managingTagType == ItemType.place
                              ? Colors.white
                              : const Color(0xFF4E5968),
                        ),
                      ),
                      selected: _managingTagType == ItemType.place,
                      onSelected: (_) =>
                          setState(() => _managingTagType = ItemType.place),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      showCheckmark: false,
                      label: Text(
                        '물건 태그',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: _managingTagType == ItemType.item
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _managingTagType == ItemType.item
                              ? Colors.white
                              : const Color(0xFF4E5968),
                        ),
                      ),
                      selected: _managingTagType == ItemType.item,
                      onSelected: (_) =>
                          setState(() => _managingTagType = ItemType.item),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTagCtrl,
                        decoration: const InputDecoration(
                          hintText: '새 태그 입력 (예: 데이트)',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF191F28),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        onPressed: () {
                          final raw = _newTagCtrl.text.trim();
                          if (raw.isEmpty) return;
                          widget.onAddTag(_managingTagType, raw);
                          _newTagCtrl.clear();
                        },
                        child: const Text(
                          '추가',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: currentTagList.map((tag) {
                    final canDelete = currentTagList.length > 1;
                    return Chip(
                      backgroundColor: const Color(0xFFF2F4F6),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      label: Text(
                        tag,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF333D4B),
                        ),
                      ),
                      deleteIcon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Color(0xFF8B95A1),
                      ),
                      onDeleted: canDelete
                          ? () => widget.onRemoveTag(_managingTagType, tag)
                          : null,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 4. 데이터 관리 카드 (ListTile에 Material 조상 제공)
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.restore_rounded,
                      color: Color(0xFF4E5968),
                    ),
                    title: const Text(
                      '샘플 데이터 복원',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF191F28),
                      ),
                    ),
                    subtitle: const Text(
                      '기본 장소/물건 예시 데이터를 다시 불러와요',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF8B95A1)),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFB0B8C1),
                    ),
                    onTap: () => _confirmAction(
                      title: '샘플 데이터 복원',
                      content: '현재 목록을 초기 샘플 데이터로 되돌릴까요?',
                      confirmLabel: '복원',
                      onConfirm: widget.onResetSampleData,
                    ),
                  ),
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: Color(0xFFF2F4F6),
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFF04452),
                    ),
                    title: const Text(
                      '저장된 항목 전체 비우기',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFF04452),
                      ),
                    ),
                    subtitle: const Text(
                      '홈과 보관함의 모든 기록을 삭제해요',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF8B95A1)),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFB0B8C1),
                    ),
                    onTap: () => _confirmAction(
                      title: '전체 데이터 삭제',
                      content: '저장된 모든 링크와 완료 기록을 삭제할까요?',
                      confirmLabel: '삭제',
                      onConfirm: widget.onClearAllData,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF191F28),
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(color: Color(0xFF8B95A1), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      width: 1,
      height: 28,
      color: const Color(0xFFE5E8EB),
    );
  }
}
