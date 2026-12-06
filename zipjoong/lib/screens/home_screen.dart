import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/curation_item.dart';
import '../models/region_subdivisions.dart';
import '../utils/category_visual_helper.dart';
import '../utils/curation_storage_helper.dart';
import '../utils/local_storage_service.dart';
import '../utils/share_intent_parser.dart';
import 'archive_tab_view.dart';
import 'map_tab_view.dart';
import 'my_page_tab_view.dart';
import 'today_pick_tab_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // 하단 5탭 현재 인덱스 (0: 홈, 1: 지도, 2: 오늘의 픽, 3: 보관함, 4: 마이페이지)
  int _currentTabIndex = 0;

  // 홈 피드 1단 칩 필터 ('all' | 'place' | 'item')
  String _selectedPrimaryFilter = 'all';

  // 홈 피드 2단 세부 태그 필터 ('전체' 또는 '#맛집' 등)
  String _selectedSecondaryTag = '전체';

  // 검색창 활성화 여부 및 검색어
  bool _isSearching = false;
  String _searchQuery = '';

  // 데이터 목록 (메모리 동작 + 초기 예시 3건 탑재)
  late List<CurationItem> _items;
  late List<String> _placeTags;
  late List<String> _itemTags;

  static const MethodChannel _shareChannel = MethodChannel('zipjoong/share');

  @override
  void initState() {
    super.initState();
    _items = AppPresets.getInitialDummyItems();
    _placeTags = List<String>.from(AppPresets.defaultPlaceTags);
    _itemTags = List<String>.from(AppPresets.defaultItemTags);
    _loadPersistedData();
    _initShareIntentListener();
  }

  // SharedPreferences에서 저장된 항목과 커스텀 태그 불러오기
  Future<void> _loadPersistedData() async {
    final loaded = await LocalStorageService.loadAll();
    if (!mounted) return;
    setState(() {
      if (loaded.items != null) {
        _items = loaded.items!;
      }
      if (loaded.placeTags != null) {
        _placeTags = loaded.placeTags!;
      }
      if (loaded.itemTags != null) {
        _itemTags = loaded.itemTags!;
      }
    });
  }

  void _persistItems() {
    LocalStorageService.saveItems(_items);
  }

  void _persistTags() {
    LocalStorageService.saveTags(placeTags: _placeTags, itemTags: _itemTags);
  }

  // 실제 외부 브라우저/앱으로 원본 링크 열기 (url_launcher)
  Future<void> _launchOriginalUrl(String rawUrl) async {
    final uri = CurationStorageHelper.normalizeLaunchUri(rawUrl);
    if (uri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('열 수 없는 링크 형식입니다. URL을 확인해 주세요.')),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('외부 앱에서 링크를 열 수 없습니다: ${uri.toString()}')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('링크 실행 중 오류가 발생했습니다.')),
      );
    }
  }

  // 안드로이드 외부 앱 공유하기(ACTION_SEND) 수신 리스너 등록
  Future<void> _initShareIntentListener() async {
    _shareChannel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedPayload' && call.arguments is Map) {
        _handleIncomingSharePayload(
          Map<String, dynamic>.from(call.arguments as Map),
        );
      }
    });

    try {
      final initial = await _shareChannel.invokeMethod<dynamic>(
        'getInitialSharedPayload',
      );
      if (initial is Map) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handleIncomingSharePayload(Map<String, dynamic>.from(initial));
        });
      }
    } catch (_) {
      // 웹/데스크톱 등 미지원 플랫폼에서는 무시
    }
  }

  void _handleIncomingSharePayload(Map<String, dynamic> payload) {
    final rawText = (payload['text'] as String?) ?? '';
    final subject = payload['subject'] as String?;
    final parsed = ShareIntentParser.parse(rawText: rawText, subject: subject);
    if (parsed == null) return;

    setState(() => _currentTabIndex = 0);
    _openAddLinkBottomSheet(
      sharedUrl: parsed.url,
      sharedTitle: parsed.suggestedTitle,
    );
  }

  // 현재 1단 선택에 따라 2단 칩 바에 보여줄 태그 목록 반환
  List<String> get _currentAvailableTags {
    if (_selectedPrimaryFilter == 'place') {
      return ['전체', ..._placeTags];
    } else if (_selectedPrimaryFilter == 'item') {
      return ['전체', ..._itemTags];
    } else {
      // '전체'일 때는 장소+물건 태그 중복 제거 후 합산
      final combined = <String>{'전체', ..._placeTags, ..._itemTags};
      return combined.toList();
    }
  }

  // 홈 탭에 표시할 필터링된 아이템 목록 (보관함 이동 항목 제외)
  List<CurationItem> get _filteredHomeItems {
    return _items.where((item) {
      if (item.isArchived) return false;

      // 1단 대분류 필터
      if (_selectedPrimaryFilter == 'place' && item.type != ItemType.place) {
        return false;
      }
      if (_selectedPrimaryFilter == 'item' && item.type != ItemType.item) {
        return false;
      }

      // 2단 세부 태그 필터
      if (_selectedSecondaryTag != '전체' &&
          !item.tags.contains(_selectedSecondaryTag)) {
        return false;
      }

      // 검색어 필터
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchMemo = item.memoOrPrice.toLowerCase().contains(q);
        final matchRegion = (item.region ?? '').toLowerCase().contains(q);
        final matchSubRegion = (item.subRegion ?? '').toLowerCase().contains(q);
        if (!matchTitle && !matchMemo && !matchRegion && !matchSubRegion) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // 보관함 탭에 표시할 완료된 아이템 목록
  List<CurationItem> get _archivedItems =>
      _items.where((item) => item.isArchived).toList();

  // 상대 시간 포맷 ('2시간 전', '1일 전' 등)
  String _formatRelativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return '방금 전';
    if (diff.inHours < 1) return '${diff.inMinutes}분 전';
    if (diff.inDays < 1) return '${diff.inHours}시간 전';
    return '${diff.inDays}일 전';
  }

  // 1단 칩 변경 시 반응 (화면 밀림 없이 2단 태그만 갱신)
  void _onPrimaryFilterChanged(String value) {
    setState(() {
      _selectedPrimaryFilter = value;
      // 바뀐 대분류에 현재 선택된 2단 태그가 없으면 '전체'로 리셋
      if (!_currentAvailableTags.contains(_selectedSecondaryTag)) {
        _selectedSecondaryTag = '전체';
      }
    });
  }

  // 아이템 완료 및 평가(👍/👎) 처리 -> 보관함으로 이동
  void _evaluateAndArchiveItem(CurationItem item, String evaluation) {
    setState(() {
      final index = _items.indexWhere((e) => e.id == item.id);
      if (index != -1) {
        _items[index] = _items[index].copyWith(
          isArchived: true,
          evaluation: evaluation,
        );
      }
    });
    _persistItems();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          evaluation == 'good'
              ? '👍 추천 평가와 함께 [보관함]으로 이동했습니다.'
              : '👎 비추천 평가와 함께 [보관함]으로 이동했습니다.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // 보관함 항목을 다시 활성 피드(홈)로 복원
  void _restoreArchivedItem(CurationItem item) {
    setState(() {
      final index = _items.indexWhere((e) => e.id == item.id);
      if (index != -1) {
        _items[index] = CurationItem(
          id: item.id,
          type: item.type,
          title: item.title,
          url: item.url,
          platform: item.platform,
          region: item.region,
          subRegion: item.subRegion,
          memoOrPrice: item.memoOrPrice,
          tags: item.tags,
          isArchived: false,
          evaluation: null,
          createdAt: item.createdAt,
        );
      }
    });
    _persistItems();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('항목을 홈 피드로 다시 꺼냈습니다.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // 마이페이지에서 커스텀 태그 추가
  void _addCustomTag(ItemType type, String rawTag) {
    final trimmed = rawTag.trim();
    if (trimmed.isEmpty) return;
    final formatted = trimmed.startsWith('#') ? trimmed : '#$trimmed';
    setState(() {
      if (type == ItemType.place && !_placeTags.contains(formatted)) {
        _placeTags.add(formatted);
      } else if (type == ItemType.item && !_itemTags.contains(formatted)) {
        _itemTags.add(formatted);
      }
    });
    _persistTags();
  }

  // 마이페이지에서 커스텀 태그 삭제
  void _removeCustomTag(ItemType type, String tag) {
    setState(() {
      if (type == ItemType.place && _placeTags.length > 1) {
        _placeTags.remove(tag);
      } else if (type == ItemType.item && _itemTags.length > 1) {
        _itemTags.remove(tag);
      }
      if (!_currentAvailableTags.contains(_selectedSecondaryTag)) {
        _selectedSecondaryTag = '전체';
      }
    });
    _persistTags();
  }

  // 샘플 데이터 복원
  void _resetSampleData() {
    setState(() {
      _items = AppPresets.getInitialDummyItems();
      _placeTags = List<String>.from(AppPresets.defaultPlaceTags);
      _itemTags = List<String>.from(AppPresets.defaultItemTags);
      _selectedSecondaryTag = '전체';
    });
    _persistItems();
    _persistTags();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('초기 샘플 데이터를 복원했습니다.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // 전체 데이터 삭제
  void _clearAllData() {
    setState(() {
      _items.clear();
    });
    _persistItems();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('저장된 모든 항목을 삭제했습니다.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // 아이템 삭제
  void _deleteItem(CurationItem item) {
    setState(() {
      _items.removeWhere((e) => e.id == item.id);
    });
    _persistItems();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('항목이 삭제되었습니다.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeItems = _items.where((e) => !e.isArchived).toList();

    return Scaffold(
      appBar: _buildAppBar(),
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          _buildHomeTab(),
          MapTabView(
            placeItems: activeItems
                .where((e) => e.type == ItemType.place)
                .toList(),
            archivedPlaceItems: _archivedItems
                .where((e) => e.type == ItemType.place)
                .toList(),
            onItemTap: _openItemDetailBottomSheet,
          ),
          TodayPickTabView(
            activeItems: activeItems,
            onItemTap: _openItemDetailBottomSheet,
          ),
          ArchiveTabView(
            archivedItems: _archivedItems,
            onItemTap: _openItemDetailBottomSheet,
            onRestoreItem: _restoreArchivedItem,
            onDeleteItem: _deleteItem,
          ),
          MyPageTabView(
            allItems: _items,
            placeTags: _placeTags,
            itemTags: _itemTags,
            onAddTag: _addCustomTag,
            onRemoveTag: _removeCustomTag,
            onResetSampleData: _resetSampleData,
            onClearAllData: _clearAllData,
          ),
        ],
      ),
      floatingActionButton: _currentTabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openAddLinkBottomSheet(),
              backgroundColor: const Color(0xFF111111),
              foregroundColor: Colors.white,
              elevation: 4,
              shape: const StadiumBorder(),
              icon: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFFD9541E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, size: 16, color: Colors.white),
              ),
              label: const Text(
                '링크 추가',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: Color(0xFFEAE4D8), width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTabIndex,
          onTap: (idx) => setState(() => _currentTabIndex = idx),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF111111),
          unselectedItemColor: const Color(0xFF8E887E),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          items: [
            _buildNavItem(Icons.home_outlined, Icons.home, '홈'),
            _buildNavItem(Icons.location_on_outlined, Icons.location_on, '지도'),
            _buildNavItem(
              Icons.auto_awesome_outlined,
              Icons.auto_awesome,
              '오늘의 픽',
            ),
            _buildNavItem(Icons.bookmark_border, Icons.bookmark, '보관함'),
            _buildNavItem(Icons.person_outline, Icons.person, '마이페이지'),
          ],
        ),
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem(
    IconData icon,
    IconData activeIcon,
    String label,
  ) {
    return BottomNavigationBarItem(
      icon: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Icon(icon, size: 22),
      ),
      activeIcon: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFF3EEE3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(activeIcon, size: 20, color: const Color(0xFFD9541E)),
      ),
      label: label,
    );
  }

  // 상단 앱바: 커스텀 브랜드 마크 + 둥근 필 검색바
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      titleSpacing: 18,
      title: _isSearching
          ? Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0ECE2),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: TextField(
                autofocus: true,
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(
                  hintText: '제목, 지역, 구/시·군, 메모 검색...',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            )
          : Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF111111),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.center_focus_strong,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD9541E),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFFAF8F4),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                const Text(
                  '집중',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 21,
                    letterSpacing: -0.6,
                    color: Color(0xFF111111),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EEE3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'CURATION',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: Color(0xFF7A6F62),
                    ),
                  ),
                ),
              ],
            ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton(
            tooltip: '검색',
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF0ECE2),
              foregroundColor: const Color(0xFF111111),
              fixedSize: const Size(38, 38),
            ),
            icon: Icon(_isSearching ? Icons.close : Icons.search, size: 20),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchQuery = '';
              });
            },
          ),
        ),
      ],
    );
  }

  // ==================== [Tab 1: 홈 화면 (요약 스트립 + 2단 고정 칩 바 + 카드 피드)] ====================
  Widget _buildHomeTab() {
    final items = _filteredHomeItems;
    final activePlaces = _items
        .where((e) => !e.isArchived && e.type == ItemType.place)
        .length;
    final activeItemsCount = _items
        .where((e) => !e.isArchived && e.type == ItemType.item)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 슬림 홈 요약 스트립 (검색 중에는 숨김)
        if (!_isSearching)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EEE3),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE7DFD0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFFD9541E),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '모아둔 장소 $activePlaces곳 · 위시 물건 $activeItemsCount개',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2B2620),
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _currentTabIndex = 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111111),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '오늘의 픽 →',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // 1단 대분류 칩 바 (높이 고정: 46px)
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              _buildPrimaryChip(label: '전체', value: 'all'),
              const SizedBox(width: 8),
              _buildPrimaryChip(
                label: '장소',
                value: 'place',
                icon: Icons.place_outlined,
              ),
              const SizedBox(width: 8),
              _buildPrimaryChip(
                label: '물건',
                value: 'item',
                icon: Icons.shopping_bag_outlined,
              ),
            ],
          ),
        ),

        // 2단 세부 태그 칩 바 (높이 고정: 42px -> Layout Shift 완전 방지)
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            itemCount: _currentAvailableTags.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final tag = _currentAvailableTags[index];
              final isSelected = _selectedSecondaryTag == tag;
              return GestureDetector(
                onTap: () => setState(() => _selectedSecondaryTag = tag),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFD9541E)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFD9541E)
                          : const Color(0xFFE5DDD0),
                    ),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF4A443C),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 6),

        // 메인 카드 리스트 피드 영역
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 28),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFEAE4D8)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3EEE3),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.inbox_outlined,
                            size: 28,
                            color: Color(0xFF6B6257),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          '조건에 맞는 저장 항목이 없어요',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111111),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '우측 하단 [+ 링크 추가]로 가고 싶은 장소나\n사고 싶은 물건을 모아보세요.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _buildFeedCard(items[index]);
                  },
                ),
        ),
      ],
    );
  }

  // 1단 대분류 칩 위젯
  Widget _buildPrimaryChip({
    required String label,
    required String value,
    IconData? icon,
  }) {
    final isSelected = _selectedPrimaryFilter == value;
    return GestureDetector(
      onTap: () => _onPrimaryFilterChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF111111) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF111111)
                : const Color(0xFFDCD3C4),
            width: 1.1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: isSelected ? Colors.white : const Color(0xFF3E3830),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : const Color(0xFF2B2620),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _categoryIconData(String iconKey) {
    switch (iconKey) {
      case 'cafe':
        return Icons.local_cafe_outlined;
      case 'restaurant':
        return Icons.restaurant_outlined;
      case 'exhibition':
        return Icons.palette_outlined;
      case 'travel':
        return Icons.landscape_outlined;
      case 'tech':
        return Icons.devices_other_outlined;
      case 'fashion':
        return Icons.checkroom_outlined;
      case 'shopping':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.place_outlined;
    }
  }

  // 에디토리얼 큐레이션 피드 카드
  Widget _buildFeedCard(CurationItem item) {
    final isPlace = item.type == ItemType.place;
    final subLocation = item.displayLocation;
    final relativeTime = _formatRelativeTime(item.createdAt);
    final visual = CategoryVisualHelper.resolveCategory(
      isPlace: isPlace,
      tags: item.tags,
    );
    final platformStyle = CategoryVisualHelper.resolvePlatform(item.platform);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _openItemDetailBottomSheet(item),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEAE4D8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 좌측 카테고리 맞춤 웜 그라데이션 썸네일 + 플랫폼 뱃지
              Stack(
                children: [
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(visual.bgStartHex),
                          Color(visual.bgEndHex),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.05),
                      ),
                    ),
                    child: Icon(
                      _categoryIconData(visual.iconKey),
                      size: 34,
                      color: Color(visual.iconColorHex),
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4.5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Icon(
                        _getPlatformIcon(item.platform),
                        size: 13,
                        color: Color(platformStyle.accentHex),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              // 우측 텍스트 정보 영역
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1줄: 지역/온라인 · 상대 시간
                    Row(
                      children: [
                        Icon(
                          isPlace
                              ? Icons.location_on_outlined
                              : Icons.shopping_bag_outlined,
                          size: 13,
                          color: const Color(0xFFD9541E),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '$subLocation · $relativeTime',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF7B7266),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),

                    // 2줄: 제목
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        height: 1.28,
                        letterSpacing: -0.3,
                        color: Color(0xFF111111),
                      ),
                    ),
                    const SizedBox(height: 7),

                    // 3줄: 해시태그 칩
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: item.tags
                          .map(
                            (t) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7.5,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3EEE3),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                t,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF473F37),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),

                    // 4줄: 강조 텍스트 (장소=한 줄 메모 / 물건=가격·예산)
                    if (item.memoOrPrice.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isPlace ? 8 : 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isPlace
                              ? const Color(0xFFFAF7F2)
                              : const Color(0xFFF3EEE3),
                          borderRadius: BorderRadius.circular(8),
                          border: isPlace
                              ? const Border(
                                  left: BorderSide(
                                    color: Color(0xFFD9541E),
                                    width: 2.5,
                                  ),
                                )
                              : null,
                        ),
                        child: Text(
                          item.memoOrPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isPlace
                                ? FontWeight.w600
                                : FontWeight.w800,
                            color: const Color(0xFF1D1A17),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getPlatformIcon(String platform) {
    switch (platform) {
      case 'instagram':
        return Icons.camera_alt_outlined;
      case 'youtube':
        return Icons.smart_display_outlined;
      default:
        return Icons.language_outlined;
    }
  }

  // ==================== [카드 클릭 시: 상세 바텀시트] ====================
  void _openItemDetailBottomSheet(CurationItem item) {
    final isPlace = item.type == ItemType.place;
    final platformStyle = CategoryVisualHelper.resolvePlatform(item.platform);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 상단 핸들바
                Center(
                  child: Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDED7CA),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // 구분 뱃지 & 수정/삭제 버튼
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3EEE3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isPlace
                            ? '📍 장소 · ${item.displayLocation}'
                            : '🛍️ 물건 · 온라인',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111111),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '항목 수정',
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFF5F2EB),
                            foregroundColor: const Color(0xFF111111),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openAddLinkBottomSheet(editingItem: item);
                          },
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: '삭제',
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFFDF0EE),
                            foregroundColor: const Color(0xFFC93B2B),
                          ),
                          icon: const Icon(Icons.delete_outline, size: 19),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _deleteItem(item);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 제목
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                    height: 1.25,
                    color: Color(0xFF111111),
                  ),
                ),
                const SizedBox(height: 10),

                // 태그 칩
                if (item.tags.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: item.tags
                        .map(
                          (tag) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F2EB),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF473F37),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],

                // 메모 또는 가격
                if (item.memoOrPrice.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF7F2),
                      borderRadius: BorderRadius.circular(12),
                      border: const Border(
                        left: BorderSide(color: Color(0xFFD9541E), width: 3),
                      ),
                    ),
                    child: Text(
                      isPlace
                          ? item.memoOrPrice
                          : '예상 예산 · ${item.memoOrPrice}',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D1A17),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // 원본 URL 표시 + 플랫폼 뱃지
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F2EB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          platformStyle.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(platformStyle.accentHex),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // [원본 링크 열기] 버튼 (실제 외부 브라우저/앱 연결)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _launchOriginalUrl(item.url);
                    },
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text(
                      '원본 링크 열기',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // [방문/구매 완료 및 평가(👍/👎)] 버튼
                if (!item.isArchived) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF7F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEAE4D8)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPlace
                              ? '방문하셨나요? 스탬프를 남기면 보관함과 지도에 기록됩니다.'
                              : '구매하셨나요? 평가를 남기면 보관함에 기록됩니다.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6B6257),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF111111),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _evaluateAndArchiveItem(item, 'good');
                                  },
                                  icon: const Icon(
                                    Icons.thumb_up_alt_outlined,
                                    size: 17,
                                  ),
                                  label: const Text(
                                    '👍 추천 완료',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEDE8DD),
                                    foregroundColor: const Color(0xFF111111),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _evaluateAndArchiveItem(item, 'bad');
                                  },
                                  icon: const Icon(
                                    Icons.thumb_down_alt_outlined,
                                    size: 17,
                                  ),
                                  label: const Text(
                                    '👎 아쉬움 완료',
                                    style: TextStyle(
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
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF111111),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _restoreArchivedItem(item);
                      },
                      icon: const Icon(Icons.replay, size: 18),
                      label: const Text(
                        '홈 피드로 다시 꺼내기',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ==================== [+ 링크 추가 / 수정 / 외부 공유 수신 가변 입력 바텀시트] ====================
  void _openAddLinkBottomSheet({
    CurationItem? editingItem,
    String? sharedUrl,
    String? sharedTitle,
  }) {
    final bool isEditing = editingItem != null;
    ItemType selectedType = editingItem?.type ?? ItemType.place;
    final urlCtrl = TextEditingController(
      text: editingItem?.url ?? sharedUrl ?? '',
    );
    final initialTitle = isEditing
        ? editingItem.title
        : ((sharedTitle != null && sharedTitle.trim().isNotEmpty)
              ? sharedTitle.trim()
              : (sharedUrl != null && sharedTitle == null
                    ? '[공유됨] 성수동 감성 로스터리 카페'
                    : ''));
    final titleCtrl = TextEditingController(text: initialTitle);
    final memoOrPriceCtrl = TextEditingController(
      text: editingItem?.memoOrPrice ?? '',
    );
    final customTagCtrl = TextEditingController();

    String selectedRegion =
        (editingItem?.region != null &&
            AppPresets.regions.contains(editingItem!.region))
        ? editingItem.region!
        : AppPresets.regions.first;
    String? selectedSubRegion = editingItem?.subRegion;
    final Set<String> selectedTags = editingItem != null &&
            editingItem.tags.isNotEmpty
        ? Set<String>.from(editingItem.tags)
        : {selectedType == ItemType.place ? _placeTags.first : _itemTags.first};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 760),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final currentTagPool = selectedType == ItemType.place
                ? _placeTags
                : _itemTags;
            final screenHeight = MediaQuery.of(context).size.height;

            return ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: screenHeight * 0.75,
                maxHeight: screenHeight * 0.92,
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  left: 28,
                  right: 28,
                  top: 20,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 28,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 상단 핸들바
                      Center(
                        child: Container(
                          width: 48,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 상단 타이틀 (공유 시연 여부 표시)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isEditing
                                ? '✏️ 항목 수정'
                                : (sharedUrl != null
                                      ? '🔗 외부 앱 공유 링크 빠르게 저장'
                                      : '+ 새로운 링크 추가'),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 26),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // 1. 대분류 선택 (장소 vs 물건 가변 스위치)
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              label: const Center(
                                child: Text(
                                  '📍 장소',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              selected: selectedType == ItemType.place,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedType = ItemType.place;
                                  selectedTags
                                    ..clear()
                                    ..add(_placeTags.first);
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ChoiceChip(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              label: const Center(
                                child: Text(
                                  '🛍️ 물건',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              selected: selectedType == ItemType.item,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedType = ItemType.item;
                                  selectedTags
                                    ..clear()
                                    ..add(_itemTags.first);
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // 2. URL 입력 + [제목 자동 추출] 보조 버튼
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: urlCtrl,
                              decoration: const InputDecoration(
                                labelText: '링크 (URL)',
                                hintText: 'https://...',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            height: 52,
                            child: OutlinedButton(
                              onPressed: () {
                                final rawUrl = urlCtrl.text.trim();
                                if (rawUrl.isEmpty) {
                                  urlCtrl.text =
                                      'https://www.youtube.com/watch?v=demo';
                                }
                                setModalState(() {
                                  titleCtrl.text = selectedType == ItemType.place
                                      ? '연남동 숨은 파스타 맛집 정리'
                                      : '로지텍 무선 기계식 키보드 추천';
                                });
                              },
                              child: const Text('제목 자동추출'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // 3. 제목 입력
                      TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: '제목 (필수)',
                          hintText: '저장할 장소나 물건 이름',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // 4. 가변 영역: [장소]일 때만 2단계 지역 선택 (시·도 -> 구/시·군)
                      if (selectedType == ItemType.place) ...[
                        const Text(
                          '지역 선택 (시·도)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppPresets.regions.map((region) {
                            final isSelected = selectedRegion == region;
                            return ChoiceChip(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              label: Text(
                                region,
                                style: const TextStyle(fontSize: 13),
                              ),
                              selected: isSelected,
                              onSelected: (_) => setModalState(() {
                                selectedRegion = region;
                                selectedSubRegion = null;
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '세부 지역 ($selectedRegion 구/시·군)',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 40,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: const Text(
                                    '선택 안 함',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  selected: selectedSubRegion == null,
                                  onSelected: (_) => setModalState(
                                    () => selectedSubRegion = null,
                                  ),
                                ),
                              ),
                              ...RegionSubdivisions.getSubRegions(
                                selectedRegion,
                              ).map((sub) {
                                final isSubSelected = selectedSubRegion == sub;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(
                                      sub,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    selected: isSubSelected,
                                    onSelected: (_) => setModalState(
                                      () => selectedSubRegion = sub,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // 5. 세부 해시태그 선택 + 커스텀 태그 직접 추가
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '세부 태그 선택',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(
                            width: 180,
                            child: TextField(
                              controller: customTagCtrl,
                              decoration: InputDecoration(
                                hintText: '+ 새 태그 입력',
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.add, size: 20),
                                  onPressed: () {
                                    final raw = customTagCtrl.text.trim();
                                    if (raw.isEmpty) return;
                                    final formatted = raw.startsWith('#')
                                        ? raw
                                        : '#$raw';
                                    setState(() {
                                      if (selectedType == ItemType.place &&
                                          !_placeTags.contains(formatted)) {
                                        _placeTags.add(formatted);
                                      } else if (selectedType == ItemType.item &&
                                          !_itemTags.contains(formatted)) {
                                        _itemTags.add(formatted);
                                      }
                                    });
                                    _persistTags();
                                    setModalState(() {
                                      selectedTags.add(formatted);
                                      customTagCtrl.clear();
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: currentTagPool.map((tag) {
                          final isSelected = selectedTags.contains(tag);
                          return FilterChip(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            label: Text(
                              tag,
                              style: const TextStyle(fontSize: 13),
                            ),
                            selected: isSelected,
                            onSelected: (val) {
                              setModalState(() {
                                if (val) {
                                  selectedTags.add(tag);
                                } else if (selectedTags.length > 1) {
                                  selectedTags.remove(tag);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),

                      // 6. 가변 입력란: 장소=한 줄 메모 / 물건=가격·예산
                      TextField(
                        controller: memoOrPriceCtrl,
                        decoration: InputDecoration(
                          labelText: selectedType == ItemType.place
                              ? '한 줄 메모 (예: 주말 웨이팅 필수)'
                              : '가격 / 예산 (예: 155,000원)',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // 7. 저장 버튼
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            final title = titleCtrl.text.trim();
                            final url = urlCtrl.text.trim().isEmpty
                                ? 'https://example.com'
                                : urlCtrl.text.trim();

                            if (title.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('제목을 입력해 주세요.')),
                              );
                              return;
                            }

                            if (isEditing) {
                              final updatedMap =
                                  CurationStorageHelper.applyItemEdit(
                                    original: editingItem.toJson(),
                                    typeName: selectedType.name,
                                    title: title,
                                    url: url,
                                    platform: CurationItem.detectPlatform(url),
                                    region: selectedRegion,
                                    subRegion: selectedSubRegion,
                                    memoOrPrice: memoOrPriceCtrl.text.trim(),
                                    tags: selectedTags.toList(),
                                  );
                              final updatedItem = CurationItem.fromJson(
                                updatedMap,
                              );
                              setState(() {
                                final idx = _items.indexWhere(
                                  (e) => e.id == editingItem.id,
                                );
                                if (idx != -1) {
                                  _items[idx] = updatedItem;
                                }
                              });
                              _persistItems();
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('항목이 수정되었습니다.'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                              return;
                            }

                            final newItem = CurationItem(
                              id: DateTime.now().millisecondsSinceEpoch
                                  .toString(),
                              type: selectedType,
                              title: title,
                              url: url,
                              platform: CurationItem.detectPlatform(url),
                              region: selectedType == ItemType.place
                                  ? selectedRegion
                                  : null,
                              subRegion: selectedType == ItemType.place
                                  ? selectedSubRegion
                                  : null,
                              memoOrPrice: memoOrPriceCtrl.text.trim(),
                              tags: selectedTags.toList(),
                              createdAt: DateTime.now(),
                            );

                            setState(() {
                              _items.insert(0, newItem);
                            });
                            _persistItems();
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            isEditing ? '수정 저장' : '저장하기',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
