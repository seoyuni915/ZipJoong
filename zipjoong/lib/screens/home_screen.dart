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

  // 홈 피드 모드 (안 3: 장소 메인 + 위시템 1탭 분리)
  ItemType _homeMode = ItemType.place;

  // 홈 장소 모드 1단 지역 필터 ('전체' 또는 '서울', '부산' 등)
  String _selectedHomeRegion = '전체';

  // 홈 피드 세부 태그 필터 ('전체' 또는 '#맛집' 등)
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

  // 활성 위시템(물건) 목록 및 총 예산 계산
  List<CurationItem> get _activeWishItems =>
      _items.where((e) => !e.isArchived && e.type == ItemType.item).toList();

  int get _totalWishBudget {
    int sum = 0;
    for (final item in _activeWishItems) {
      final digitsOnly = item.memoOrPrice.replaceAll(RegExp(r'[^0-9]'), '');
      if (digitsOnly.isNotEmpty) {
        sum += int.tryParse(digitsOnly) ?? 0;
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

  // 현재 활성 장소에 존재하는 시·도 목록 (AppPresets.regions 순서 유지)
  List<String> get _availableHomeRegions {
    final existing = <String>{};
    for (final item in _items) {
      if (!item.isArchived &&
          item.type == ItemType.place &&
          item.region != null &&
          item.region!.isNotEmpty) {
        existing.add(item.region!);
      }
    }
    final ordered = AppPresets.regions
        .where((r) => existing.contains(r))
        .toList();
    return ['전체', ...ordered];
  }

  // 현재 홈 모드(장소 vs 위시템)에 맞는 세부 태그 목록 반환
  List<String> get _currentAvailableTags {
    if (_homeMode == ItemType.place) {
      return ['전체', ..._placeTags];
    }
    return ['전체', ..._itemTags];
  }

  // 홈 탭에 표시할 필터링된 아이템 목록 (보관함 이동 항목 제외)
  List<CurationItem> get _filteredHomeItems {
    return _items.where((item) {
      if (item.isArchived) return false;

      // 홈 모드 필터 (장소 메인 vs 위시템 서브)
      if (item.type != _homeMode) {
        return false;
      }

      // 장소 모드 1단 지역 필터
      if (_homeMode == ItemType.place &&
          _selectedHomeRegion != '전체' &&
          item.region != _selectedHomeRegion) {
        return false;
      }

      // 세부 태그 필터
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

  // 홈 상단 장소(메인) / 위시템(서브) 1탭 전환
  void _onHomeModeChanged(ItemType mode) {
    if (_homeMode == mode) return;
    setState(() {
      _homeMode = mode;
      _selectedSecondaryTag = '전체';
      if (!_availableHomeRegions.contains(_selectedHomeRegion)) {
        _selectedHomeRegion = '전체';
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
            searchQuery: _currentTabIndex == 1 ? _searchQuery : '',
            onItemTap: _openItemDetailBottomSheet,
          ),
          TodayPickTabView(
            activeItems: activeItems,
            searchQuery: _currentTabIndex == 2 ? _searchQuery : '',
            onItemTap: _openItemDetailBottomSheet,
          ),
          ArchiveTabView(
            archivedItems: _archivedItems,
            searchQuery: _currentTabIndex == 3 ? _searchQuery : '',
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
          ? SizedBox(
              width: 112,
              height: 44,
              child: FloatingActionButton.extended(
                onPressed: () => _openAddLinkBottomSheet(initialType: _homeMode),
                backgroundColor: _homeMode == ItemType.place
                    ? const Color(0xFFFF6F0F)
                    : const Color(0xFF191F28),
                foregroundColor: Colors.white,
                elevation: 2,
                highlightElevation: 4,
                extendedPadding: const EdgeInsets.symmetric(horizontal: 10),
                extendedIconLabelSpacing: 4,
                shape: const StadiumBorder(),
                icon: const Icon(Icons.add, size: 17),
                label: Text(
                  _homeMode == ItemType.place ? '장소 추가' : '위시템 추가',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            )
          : null,
      bottomNavigationBar: Container(
        clipBehavior: Clip.hardEdge,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFF2F4F6), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTabIndex,
          onTap: (idx) => setState(() {
            if (idx != _currentTabIndex && _isSearching) {
              _isSearching = false;
              _searchQuery = '';
            }
            _currentTabIndex = idx;
          }),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF191F28),
          unselectedItemColor: const Color(0xFFB0B8C1),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined, size: 24),
              activeIcon: Icon(Icons.home_rounded, size: 24),
              label: '홈',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.location_on_outlined, size: 24),
              activeIcon: Icon(Icons.location_on_rounded, size: 24),
              label: '지도',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_outlined, size: 23),
              activeIcon: Icon(Icons.auto_awesome_rounded, size: 23),
              label: '오늘의 픽',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bookmark_border_rounded, size: 24),
              activeIcon: Icon(Icons.bookmark_rounded, size: 24),
              label: '보관함',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded, size: 24),
              activeIcon: Icon(Icons.person_rounded, size: 24),
              label: '마이',
            ),
          ],
        ),
      ),
    );
  }

  // 상단 앱바: 최상단에 앱 로고 + 탭명 표시 (검색은 마이페이지 제외 전 탭 제공)
  PreferredSizeWidget _buildAppBar() {
    final canSearch = _currentTabIndex != 4;
    final showSearchBar = canSearch && _isSearching;
    final isPlaceMode = _homeMode == ItemType.place;
    const tabTitles = ['집중', '지도', '오늘의 픽', '보관함', '마이'];

    String searchHint() {
      switch (_currentTabIndex) {
        case 0:
          return isPlaceMode ? '장소, 지역, 메모 검색' : '위시템, 가격, 메모 검색';
        case 1:
          return '지도 장소, 구/시·군, #태그 검색';
        case 2:
          return '뽑기·코스 장소, 지역, #태그 검색';
        case 3:
          return '완료한 기록, 메모, #태그 검색';
        default:
          return '검색';
      }
    }

    return AppBar(
      titleSpacing: 16,
      title: showSearchBar
          ? Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: TextField(
                autofocus: true,
                style: const TextStyle(fontSize: 14.5, color: Color(0xFF191F28)),
                decoration: InputDecoration(
                  hintText: searchHint(),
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
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icons/app_logo.png',
                    width: 28,
                    height: 28,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF191F28),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '집',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  tabTitles[_currentTabIndex],
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    letterSpacing: -0.5,
                    color: Color(0xFF191F28),
                  ),
                ),
              ],
            ),
      actions: [
        if (canSearch) ...[
          IconButton(
            tooltip: showSearchBar ? '검색 닫기' : '검색',
            icon: Icon(
              showSearchBar ? Icons.close_rounded : Icons.search_rounded,
              size: 24,
              color: const Color(0xFF191F28),
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchQuery = '';
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ],
    );
  }

  // 홈 장소 모드 지역 선택 바텀시트 ([전 지역 ▾] 클릭 시)
  void _openRegionPickerSheet(List<String> regions) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E8EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '지역 선택',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF191F28),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: regions.map((region) {
                    final isSelected = _selectedHomeRegion == region;
                    return ChoiceChip(
                      showCheckmark: false,
                      label: Text(
                        region == '전체' ? '전 지역' : region,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF4E5968),
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() => _selectedHomeRegion = region);
                        Navigator.pop(ctx);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==================== [Tab 1: 홈 화면 (1줄 밑줄 탭 + 1줄 압축 필터)] ====================
  Widget _buildHomeTab() {
    final isPlaceMode = _homeMode == ItemType.place;
    final availableRegions = _availableHomeRegions;
    if (!availableRegions.contains(_selectedHomeRegion)) {
      _selectedHomeRegion = '전체';
    }
    final wishCount = _activeWishItems.length;
    final placeCount = _items
        .where((e) => !e.isArchived && e.type == ItemType.place)
        .length;
    final items = _filteredHomeItems;

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1줄 깔끔한 밑줄 탭 (장소 | 위시템)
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
                    onTap: () => _onHomeModeChanged(ItemType.place),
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
                    onTap: () => _onHomeModeChanged(ItemType.item),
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
                            '$wishCount',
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

          if (!isPlaceMode)
            // 위시템 서브: 슬림 예산 요약 바
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '사고 싶은 위시템 예산',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7684),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _totalWishBudget > 0
                          ? _formatWon(_totalWishBudget)
                          : '등록된 예산 없음',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: Color(0xFF191F28),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 1줄 압축 필터 바 (장소: [전 지역 ▾] + 태그 칩 1줄 / 위시템: 태그 칩 1줄)
          SizedBox(
            height: 48,
            child: Row(
              children: [
                if (isPlaceMode) ...[
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: () => _openRegionPickerSheet(availableRegions),
                    child: Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: _selectedHomeRegion != '전체'
                            ? const Color(0xFF191F28)
                            : const Color(0xFFF2F4F6),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedHomeRegion == '전체'
                                ? '전 지역'
                                : _selectedHomeRegion,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _selectedHomeRegion != '전체'
                                  ? Colors.white
                                  : const Color(0xFF333D4B),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: _selectedHomeRegion != '전체'
                                ? Colors.white
                                : const Color(0xFF6B7684),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 1,
                    height: 16,
                    color: const Color(0xFFE5E8EB),
                  ),
                ],
                Expanded(
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.fromLTRB(
                      isPlaceMode ? 8 : 16,
                      8,
                      16,
                      8,
                    ),
                    itemCount: _currentAvailableTags.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final tag = _currentAvailableTags[index];
                      final isSelected = _selectedSecondaryTag == tag;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedSecondaryTag = tag),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFFFF0E6)
                                : const Color(0xFFF2F4F6),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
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
            ),
          ),

          const Divider(height: 1, thickness: 1, color: Color(0xFFF2F4F6)),

          // 메인 리스트 피드
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPlaceMode
                                ? Icons.place_outlined
                                : Icons.shopping_bag_outlined,
                            size: 44,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isPlaceMode
                                ? '저장된 장소가 없어요'
                                : '담아둔 위시템이 없어요',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF333D4B),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isPlaceMode
                                ? '아래 장소 추가 버튼으로\n가고 싶은 맛집이나 카페를 모아보세요'
                                : '아래 위시템 추가 버튼으로\n사고 싶은 물건과 예산을 기록해 보세요',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              color: Color(0xFF8B95A1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(top: 4, bottom: 104),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      thickness: 1,
                      indent: 20,
                      endIndent: 20,
                      color: Color(0xFFF2F4F6),
                    ),
                    itemBuilder: (context, index) {
                      return _buildFeedCard(items[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  IconData _categoryIconData(String iconKey) {
    switch (iconKey) {
      case 'cafe':
        return Icons.local_cafe_rounded;
      case 'restaurant':
        return Icons.restaurant_rounded;
      case 'exhibition':
        return Icons.palette_rounded;
      case 'travel':
        return Icons.landscape_rounded;
      case 'tech':
        return Icons.devices_other_rounded;
      case 'fashion':
        return Icons.checkroom_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      default:
        return Icons.place_rounded;
    }
  }

  // 당근 스타일 깔끔한 세로 피드 리스트 아이템
  Widget _buildFeedCard(CurationItem item) {
    final isPlace = item.type == ItemType.place;
    final subLocation = item.displayLocation;
    final relativeTime = _formatRelativeTime(item.createdAt);
    final visual = CategoryVisualHelper.resolveCategory(
      isPlace: isPlace,
      tags: item.tags,
    );
    final platformStyle = CategoryVisualHelper.resolvePlatform(item.platform);

    return InkWell(
      onTap: () => _openItemDetailBottomSheet(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 좌측 플랫 썸네일
            Stack(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Color(visual.bgStartHex),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _categoryIconData(visual.iconKey),
                    size: 32,
                    color: Color(visual.iconColorHex),
                  ),
                ),
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(7),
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
            const SizedBox(width: 16),

            // 우측 텍스트 위계 (제목 -> 지역·시간 -> 가격/메모 -> 태그)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.32,
                      letterSpacing: -0.3,
                      color: Color(0xFF191F28),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$subLocation · $relativeTime',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF8B95A1),
                    ),
                  ),
                  if (item.memoOrPrice.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.memoOrPrice,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isPlace ? 14 : 15,
                        fontWeight: isPlace ? FontWeight.w500 : FontWeight.w700,
                        color: const Color(0xFF191F28),
                      ),
                    ),
                  ],
                  if (item.tags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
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
                  ],
                ],
              ),
            ),
          ],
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

  // ==================== [카드 클릭 시: 상세 바텀시트 (토스/당근 스타일)] ====================
  void _openItemDetailBottomSheet(CurationItem item) {
    final isPlace = item.type == ItemType.place;
    final platformStyle = CategoryVisualHelper.resolvePlatform(item.platform);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E8EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F4F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isPlace ? item.displayLocation : '온라인 물건',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4E5968),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '항목 수정',
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 20,
                            color: Color(0xFF4E5968),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openAddLinkBottomSheet(editingItem: item);
                          },
                        ),
                        IconButton(
                          tooltip: '삭제',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: Color(0xFFF04452),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _deleteItem(item);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    height: 1.3,
                    color: Color(0xFF191F28),
                  ),
                ),

                if (item.memoOrPrice.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    item.memoOrPrice,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333D4B),
                    ),
                  ),
                ],

                if (item.tags.isNotEmpty) ...[
                  const SizedBox(height: 12),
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
                              color: const Color(0xFFF2F4F6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF4E5968),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 14),

                // 원본 URL 표시
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F4F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        platformStyle.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(platformStyle.accentHex),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF6B7684),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _launchOriginalUrl(item.url);
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text(
                      '원본 링크 열기',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                if (!item.isArchived) ...[
                  Text(
                    isPlace
                        ? '다녀오셨다면 평가를 남겨 보관함에 기록해 보세요'
                        : '구매하셨다면 평가를 남겨 보관함에 기록해 보세요',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF8B95A1),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF6F0F),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _evaluateAndArchiveItem(item, 'good');
                            },
                            child: const Text(
                              '추천 완료',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF2F4F6),
                              foregroundColor: const Color(0xFF4E5968),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _evaluateAndArchiveItem(item, 'bad');
                            },
                            child: const Text(
                              '아쉬웠어요',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF191F28),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _restoreArchivedItem(item);
                      },
                      child: const Text(
                        '홈 피드로 다시 꺼내기',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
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
    ItemType? initialType,
    String? sharedUrl,
    String? sharedTitle,
  }) {
    final bool isEditing = editingItem != null;
    ItemType selectedType = editingItem?.type ?? initialType ?? ItemType.place;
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
                maxHeight: screenHeight * 0.88,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 고정 상단 핸들 + 타이틀 헤더
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5E8EB),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isEditing
                                    ? '항목 수정'
                                    : (sharedUrl != null
                                          ? '공유 링크 빠르게 저장'
                                          : '새로운 링크 추가'),
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                  color: Color(0xFF191F28),
                                ),
                              ),
                              IconButton(
                                tooltip: '닫기',
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 23,
                                  color: Color(0xFF4E5968),
                                ),
                                onPressed: () => Navigator.pop(ctx),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // 스크롤 입력 영역
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. 대분류 선택 (장소 vs 물건 플랫 토글)
                            Row(
                              children: [
                                Expanded(
                                  child: ChoiceChip(
                                    showCheckmark: false,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    label: Center(
                                      child: Text(
                                        '장소',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: selectedType == ItemType.place
                                              ? Colors.white
                                              : const Color(0xFF4E5968),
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
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ChoiceChip(
                                    showCheckmark: false,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    label: Center(
                                      child: Text(
                                        '물건',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: selectedType == ItemType.item
                                              ? Colors.white
                                              : const Color(0xFF4E5968),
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
                            const SizedBox(height: 16),

                            // 2. URL 입력 + [제목 자동추출] 보조 버튼 (높이 48px 정렬)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: TextField(
                                      controller: urlCtrl,
                                      style: const TextStyle(fontSize: 14),
                                      decoration: const InputDecoration(
                                        hintText: '링크 (https://...)',
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 48,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    onPressed: () {
                                      final rawUrl = urlCtrl.text.trim();
                                      if (rawUrl.isEmpty) {
                                        urlCtrl.text =
                                            'https://www.youtube.com/watch?v=demo';
                                      }
                                      setModalState(() {
                                        titleCtrl.text =
                                            selectedType == ItemType.place
                                            ? '연남동 숨은 파스타 맛집 정리'
                                            : '로지텍 무선 기계식 키보드 추천';
                                      });
                                    },
                                    child: const Text(
                                      '제목 자동추출',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // 3. 제목 입력
                            TextField(
                              controller: titleCtrl,
                              style: const TextStyle(fontSize: 14.5),
                              decoration: const InputDecoration(
                                hintText: '제목 (필수) · 저장할 장소나 물건 이름',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // 4. 가변 영역: [장소]일 때만 2단계 지역 선택 (컴팩트 1줄 가로 스크롤)
                            if (selectedType == ItemType.place) ...[
                              const Text(
                                '지역 선택 (시·도)',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF333D4B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 38,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: AppPresets.regions.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 6),
                                  itemBuilder: (context, index) {
                                    final region = AppPresets.regions[index];
                                    final isSelected = selectedRegion == region;
                                    return ChoiceChip(
                                      showCheckmark: false,
                                      label: Text(
                                        region,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? Colors.white
                                              : const Color(0xFF4E5968),
                                        ),
                                      ),
                                      selected: isSelected,
                                      onSelected: (_) => setModalState(() {
                                        selectedRegion = region;
                                        selectedSubRegion = null;
                                      }),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '세부 지역 ($selectedRegion 구/시·군)',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF333D4B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 38,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        showCheckmark: false,
                                        label: Text(
                                          '선택 안 함',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight:
                                                selectedSubRegion == null
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: selectedSubRegion == null
                                                ? Colors.white
                                                : const Color(0xFF4E5968),
                                          ),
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
                                      final isSubSelected =
                                          selectedSubRegion == sub;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          right: 6,
                                        ),
                                        child: ChoiceChip(
                                          showCheckmark: false,
                                          label: Text(
                                            sub,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: isSubSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: isSubSelected
                                                  ? Colors.white
                                                  : const Color(0xFF4E5968),
                                            ),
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
                              const SizedBox(height: 16),
                            ],

                            // 5. 세부 해시태그 선택 + 커스텀 태그 직접 추가
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  '세부 태그 선택',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF333D4B),
                                  ),
                                ),
                                SizedBox(
                                  width: 170,
                                  height: 36,
                                  child: TextField(
                                    controller: customTagCtrl,
                                    style: const TextStyle(fontSize: 12.5),
                                    decoration: InputDecoration(
                                      hintText: '+ 새 태그 입력',
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                      suffixIcon: IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        icon: const Icon(Icons.add, size: 18),
                                        onPressed: () {
                                          final raw = customTagCtrl.text.trim();
                                          if (raw.isEmpty) return;
                                          final formatted = raw.startsWith('#')
                                              ? raw
                                              : '#$raw';
                                          setState(() {
                                            if (selectedType ==
                                                    ItemType.place &&
                                                !_placeTags.contains(
                                                  formatted,
                                                )) {
                                              _placeTags.add(formatted);
                                            } else if (selectedType ==
                                                    ItemType.item &&
                                                !_itemTags.contains(
                                                  formatted,
                                                )) {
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
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: currentTagPool.map((tag) {
                                final isSelected = selectedTags.contains(tag);
                                return FilterChip(
                                  showCheckmark: false,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  label: Text(
                                    tag,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF4E5968),
                                    ),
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
                            const SizedBox(height: 16),

                            // 6. 가변 입력란: 장소=한 줄 메모 / 물건=가격·예산
                            TextField(
                              controller: memoOrPriceCtrl,
                              style: const TextStyle(fontSize: 14),
                              decoration: InputDecoration(
                                hintText: selectedType == ItemType.place
                                    ? '한 줄 메모 (예: 주말 웨이팅 필수)'
                                    : '가격 / 예산 (예: 155,000원)',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 7. 하단 고정(sticky) 저장 버튼
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFF2F4F6), width: 1),
                        ),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        12,
                        20,
                        MediaQuery.of(context).viewInsets.bottom + 16,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF6F0F),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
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
                              _homeMode = selectedType;
                              _selectedSecondaryTag = '전체';
                              if (selectedType == ItemType.place) {
                                _selectedHomeRegion = '전체';
                              }
                            });
                            _persistItems();
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            isEditing ? '수정 저장' : '저장하기',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
