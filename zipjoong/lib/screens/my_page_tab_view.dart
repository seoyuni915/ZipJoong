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

  // 저장된 데이터를 기반으로 동적 취향 페르소나 계산
  ({String badge, String title, String subtitle}) _computePersona() {
    if (widget.allItems.isEmpty) {
      return (
        badge: 'NEW CURATOR',
        title: '취향을 모으기 시작한 탐험가',
        subtitle: '링크를 하나씩 저장하면 나만의 취향 리포트가 채워집니다.',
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
        badge: 'WISH COLLECTOR',
        title: '감각적인 위시리스트 큐레이터',
        subtitle:
            '${topTag ?? "#쇼핑"} 아이템에 특히 눈길이 가는 스타일이에요.',
      );
    }

    if (topTag == '#카페') {
      return (
        badge: 'CAFE EXPLORER',
        title: '${topRegion ?? "전국"} 감성 카페 탐험가',
        subtitle: '분위기 좋은 공간과 커피 한 잔의 여유를 놓치지 않아요.',
      );
    }

    if (topTag == '#맛집') {
      return (
        badge: 'GOURMET HUNTER',
        title: '${topRegion ?? "전국"} 숨은 맛집 헌터',
        subtitle: '웨이팅도 마다하지 않는 확실한 미식 취향을 가졌어요.',
      );
    }

    return (
      badge: 'SPOT CURATOR',
      title: '${topRegion ?? "전국"} 라이프스타일 큐레이터',
      subtitle: '장소와 물건을 균형 있게 수집하며 일상을 채워가고 있어요.',
    );
  }

  // 물건 위시리스트 예상 예산 합계 계산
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
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF111111),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      children: [
        // ==================== [1. 취향 페르소나 카드] ====================
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF201D1A), Color(0xFF111111)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 8),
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
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9541E),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      persona.badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Text(
                    '전국 16개 시·도 중 $conqueredRegions곳 기록',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                persona.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                persona.subtitle,
                style: const TextStyle(
                  color: Color(0xFFF3EEE3),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              // 3단 요약 수치
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _buildStatColumn('전체 수집', '$totalCount건'),
                    _buildVerticalDivider(),
                    _buildStatColumn('완료 스탬프', '$archivedCount개'),
                    _buildVerticalDivider(),
                    _buildStatColumn(
                      '추천 만족도',
                      archivedCount == 0 ? '-' : '$satisfactionRate%',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ==================== [2. 위시리스트 예산 & 인기 태그 요약] ====================
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF3EEE3),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🛍️ 구매 예정 위시리스트 예산',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    wishBudget > 0 ? _formatWon(wishBudget) : '등록된 예산 없음',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111111),
                    ),
                  ),
                ],
              ),
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 28,
                color: Color(0xFFD9541E),
              ),
            ],
          ),
        ),

        if (topTags.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Text(
            '자주 모으는 취향 태그',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...topTags.map((entry) {
            final ratio = totalCount == 0 ? 0.0 : entry.value / totalCount;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: Text(
                      entry.key,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0.0, 1.0),
                        minHeight: 10,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF111111),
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
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],

        const SizedBox(height: 24),

        // ==================== [3. 내 태그 관리] ====================
        const Text(
          '내 태그 관리',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            ChoiceChip(
              label: const Text('📍 장소 태그'),
              selected: _managingTagType == ItemType.place,
              onSelected: (_) =>
                  setState(() => _managingTagType = ItemType.place),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('🛍️ 물건 태그'),
              selected: _managingTagType == ItemType.item,
              onSelected: (_) =>
                  setState(() => _managingTagType = ItemType.item),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _newTagCtrl,
                decoration: const InputDecoration(
                  hintText: '새 태그 입력 (예: 데이트, 캠핑)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF111111),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
              ),
              onPressed: () {
                final raw = _newTagCtrl.text.trim();
                if (raw.isEmpty) return;
                widget.onAddTag(_managingTagType, raw);
                _newTagCtrl.clear();
              },
              child: const Text('추가'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: currentTagList.map((tag) {
            final canDelete = currentTagList.length > 1;
            return InputChip(
              label: Text(tag, style: const TextStyle(fontSize: 12)),
              onDeleted: canDelete
                  ? () => widget.onRemoveTag(_managingTagType, tag)
                  : null,
            );
          }).toList(),
        ),

        const SizedBox(height: 28),
        const Divider(),
        const SizedBox(height: 12),

        // ==================== [4. 데이터 관리] ====================
        const Text(
          '데이터 관리',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.restore),
          title: const Text('샘플 데이터 복원'),
          subtitle: const Text('시연용 기본 장소/물건 데이터를 다시 불러옵니다.'),
          onTap: () => _confirmAction(
            title: '샘플 데이터 복원',
            content: '현재 목록을 초기 샘플 데이터로 되돌릴까요?',
            confirmLabel: '복원',
            onConfirm: widget.onResetSampleData,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.delete_sweep_outlined, color: Colors.red),
          title: const Text(
            '저장된 항목 전체 비우기',
            style: TextStyle(color: Colors.red),
          ),
          subtitle: const Text('홈과 보관함의 모든 항목을 삭제합니다.'),
          onTap: () => _confirmAction(
            title: '전체 데이터 삭제',
            content: '저장된 모든 링크와 완료 스탬프를 삭제할까요?',
            confirmLabel: '전체 삭제',
            onConfirm: widget.onClearAllData,
          ),
        ),
      ],
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withValues(alpha: 0.16),
    );
  }
}
