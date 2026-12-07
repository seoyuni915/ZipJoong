import 'dart:convert';

import 'package:flutter/material.dart';

enum ItemType { place, item }

class CurationItem {
  final String id;
  final ItemType type; // place(장소) 또는 item(물건)
  final String title;
  final String url;
  final String platform; // instagram, youtube, web
  final String? region; // 장소일 때 16개 시/도 중 하나
  final String? subRegion; // 장소일 때 하위 구/시/군 (예: 광진구, 성동구)
  final String memoOrPrice; // 장소: 한 줄 메모 / 물건: 가격·예산
  final List<String> tags; // 세부 해시태그 목록
  final bool isArchived; // 방문/구매 완료 여부
  final String? evaluation; // 'good'(👍) 또는 'bad'(👎)
  final DateTime createdAt;

  CurationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.url,
    required this.platform,
    this.region,
    this.subRegion,
    required this.memoOrPrice,
    required this.tags,
    this.isArchived = false,
    this.evaluation,
    required this.createdAt,
  });

  String get displayLocation {
    if (type == ItemType.item) return '온라인';
    final r = region ?? '지역 미지정';
    if (subRegion != null && subRegion!.isNotEmpty) {
      return '$r · $subRegion';
    }
    return r;
  }

  static String detectPlatform(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('instagram.com') || lower.contains('instagr.am')) {
      return 'instagram';
    } else if (lower.contains('youtube.com') || lower.contains('youtu.be')) {
      return 'youtube';
    }
    return 'web';
  }

  CurationItem copyWith({
    String? title,
    String? url,
    String? region,
    String? subRegion,
    String? memoOrPrice,
    List<String>? tags,
    bool? isArchived,
    String? evaluation,
  }) {
    return CurationItem(
      id: id,
      type: type,
      title: title ?? this.title,
      url: url ?? this.url,
      platform: url != null ? detectPlatform(url) : platform,
      region: region ?? this.region,
      subRegion: subRegion ?? this.subRegion,
      memoOrPrice: memoOrPrice ?? this.memoOrPrice,
      tags: tags ?? this.tags,
      isArchived: isArchived ?? this.isArchived,
      evaluation: evaluation ?? this.evaluation,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'url': url,
      'platform': platform,
      'region': region,
      'subRegion': subRegion,
      'memoOrPrice': memoOrPrice,
      'tags': tags,
      'isArchived': isArchived,
      'evaluation': evaluation,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CurationItem.fromJson(Map<String, dynamic> json) {
    return CurationItem(
      id: json['id'] as String,
      type: (json['type'] as String) == 'place'
          ? ItemType.place
          : ItemType.item,
      title: json['title'] as String,
      url: json['url'] as String,
      platform: json['platform'] as String? ?? 'web',
      region: json['region'] as String?,
      subRegion: json['subRegion'] as String?,
      memoOrPrice: json['memoOrPrice'] as String? ?? '',
      tags: List<String>.from(json['tags'] ?? []),
      isArchived: json['isArchived'] as bool? ?? false,
      evaluation: json['evaluation'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static String encodeList(List<CurationItem> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<CurationItem> decodeList(String jsonString) {
    final List<dynamic> decoded = jsonDecode(jsonString);
    return decoded
        .map((item) => CurationItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

/// 16개 행정구역 프리셋, 지도 이미지 경로 및 배지 좌표 매핑
class AppPresets {
  // 전국 시도 전체 지도 경로
  static const String nationalMapAsset = 'assets/maps/korea.png';

  // 16개 행정구역 목록
  static const List<String> regions = [
    '서울',
    '경기',
    '인천',
    '강원',
    '충북',
    '충남',
    '세종',
    '대전',
    '전북',
    '광주/전남',
    '경북',
    '대구',
    '경남',
    '부산',
    '울산',
    '제주',
  ];

  // 각 지역 선택 시 보여줄 상세 시·도 지도 이미지 파일 매핑 (보내주신 파일명 그대로 반영)
  static const Map<String, String> regionMapAssets = {
    '서울': 'assets/maps/seoul.png',
    '경기': 'assets/maps/gyeonggi.png',
    '인천': 'assets/maps/incheon.png',
    '강원': 'assets/maps/gangwon.png',
    '충북': 'assets/maps/chungbuk.png',
    '충남': 'assets/maps/chungnam.png',
    '세종': 'assets/maps/sejong.png',
    '대전': 'assets/maps/daejeon.png',
    '전북': 'assets/maps/jeonbuk.png',
    '광주/전남': 'assets/maps/jeonnam.png',
    '경북': 'assets/maps/gyeongbuk.png',
    '대구': 'assets/maps/daegu.png',
    '경남': 'assets/maps/gyeongnam.png',
    '부산': 'assets/maps/busan.png',
    '울산': 'assets/maps/ulsan.png',
    '제주': 'assets/maps/jeju.png',
  };

  // '전국 시도' 이미지 위에서의 16개 시·도 배지 위치 (402x874 모바일 비율 겹침 방지 조정)
  static const Map<String, Alignment> regionBadgeAlignments = {
    '서울': Alignment(-0.18, -0.57),
    '인천': Alignment(-0.58, -0.56),
    '경기': Alignment(-0.08, -0.39),
    '강원': Alignment(0.24, -0.56),
    '충남': Alignment(-0.44, -0.18),
    '세종': Alignment(-0.18, -0.25),
    '충북': Alignment(0.08, -0.25),
    '대전': Alignment(-0.08, -0.07),
    '경북': Alignment(0.34, -0.14),
    '전북': Alignment(-0.24, 0.08),
    '대구': Alignment(0.26, 0.06),
    '울산': Alignment(0.48, 0.16),
    '광주/전남': Alignment(-0.26, 0.36),
    '경남': Alignment(0.12, 0.28),
    '부산': Alignment(0.40, 0.33),
    '제주': Alignment(-0.36, 0.77),
  };

  static const List<String> defaultPlaceTags = [
    '#맛집',
    '#카페',
    '#여행/명소',
    '#전시/팝업',
  ];

  static const List<String> defaultItemTags = [
    '#쇼핑',
    '#패션/의류',
    '#IT/데스크',
    '#위시리스트',
  ];

  static List<CurationItem> getInitialDummyItems() {
    final now = DateTime.now();
    return [
      CurationItem(
        id: 'sample_1',
        type: ItemType.place,
        title: '성수동 핫플 소금빵 맛집',
        url: 'https://www.instagram.com/p/sample_seongsu_bread',
        platform: 'instagram',
        region: '서울',
        subRegion: '성동구',
        memoOrPrice: '웨이팅 길음 (오픈런 추천)',
        tags: ['#맛집', '#카페'],
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      CurationItem(
        id: 'sample_2',
        type: ItemType.item,
        title: '애플 에어팟 5세대 사용기',
        url: 'https://www.youtube.com/watch?v=sample_airpods5',
        platform: 'youtube',
        region: null,
        memoOrPrice: '155,000원',
        tags: ['#IT/데스크', '#쇼핑'],
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      CurationItem(
        id: 'sample_3',
        type: ItemType.place,
        title: '광안리 오션뷰 야외 테라스',
        url: 'https://www.instagram.com/p/sample_busan_terrace',
        platform: 'instagram',
        region: '부산',
        subRegion: '수영구',
        memoOrPrice: '노을 맛집',
        tags: ['#카페', '#여행/명소'],
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      CurationItem(
        id: 'sample_4',
        type: ItemType.place,
        title: '건대입구 숯불 야키토리 & 라멘',
        url: 'https://www.instagram.com/p/sample_gwangjin_yakitori',
        platform: 'instagram',
        region: '서울',
        subRegion: '광진구',
        memoOrPrice: '저녁 오픈런 추천 · 바 좌석 분위기 좋음',
        tags: ['#맛집'],
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      CurationItem(
        id: 'sample_5',
        type: ItemType.place,
        title: '서울숲 주말 디자인 팝업스토어',
        url: 'https://www.instagram.com/p/sample_seoulforest_popup',
        platform: 'instagram',
        region: '서울',
        subRegion: '성동구',
        memoOrPrice: '무료 입장 · 굿즈 한정판',
        tags: ['#전시/팝업', '#여행/명소'],
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      CurationItem(
        id: 'sample_6',
        type: ItemType.place,
        title: '해운대 해리단길 수제버거',
        url: 'https://www.youtube.com/watch?v=sample_busan_burger',
        platform: 'youtube',
        region: '부산',
        subRegion: '해운대구',
        memoOrPrice: '점심 브레이크타임 15시 체크',
        tags: ['#맛집'],
        createdAt: now.subtract(const Duration(days: 6)),
      ),
      CurationItem(
        id: 'sample_7',
        type: ItemType.item,
        title: '로지텍 로우프로파일 기계식 키보드',
        url: 'https://www.youtube.com/watch?v=sample_keyboard',
        platform: 'youtube',
        region: null,
        memoOrPrice: '189,000원',
        tags: ['#IT/데스크', '#위시리스트'],
        createdAt: now.subtract(const Duration(days: 7)),
      ),
      CurationItem(
        id: 'sample_8',
        type: ItemType.place,
        title: '한남동 현대미술 갤러리 기획전',
        url: 'https://www.instagram.com/p/sample_hannam_gallery',
        platform: 'instagram',
        region: '서울',
        subRegion: '용산구',
        memoOrPrice: '주말 얼리버드 티켓 예매 추천',
        tags: ['#전시/팝업'],
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      CurationItem(
        id: 'sample_9',
        type: ItemType.place,
        title: '서촌 한옥 솥밥 & 제철 한정식',
        url: 'https://www.instagram.com/p/sample_seochon_sotbap',
        platform: 'instagram',
        region: '서울',
        subRegion: '종로구',
        memoOrPrice: '점심 웨이팅 필수 · 도미 솥밥 추천',
        tags: ['#맛집'],
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      CurationItem(
        id: 'sample_10',
        type: ItemType.place,
        title: '애월 해안도로 노을 전망대',
        url: 'https://www.instagram.com/p/sample_jeju_aewol_sunset',
        platform: 'instagram',
        region: '제주',
        subRegion: '제주시',
        memoOrPrice: '일몰 30분 전 도착 추천 · 포토스팟',
        tags: ['#여행/명소'],
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      CurationItem(
        id: 'sample_11',
        type: ItemType.place,
        title: '강릉 아르떼뮤지엄 미디어아트 전시',
        url: 'https://www.youtube.com/watch?v=sample_gangneung_artemuseum',
        platform: 'youtube',
        region: '강원',
        subRegion: '강릉시',
        memoOrPrice: '실내 데이트 코스 · 비 오는 날 추천',
        tags: ['#전시/팝업', '#여행/명소'],
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      CurationItem(
        id: 'sample_12',
        type: ItemType.item,
        title: '코닥 미니샷 레트로 즉석카메라',
        url: 'https://www.youtube.com/watch?v=sample_kodak_minishot',
        platform: 'youtube',
        region: null,
        memoOrPrice: '139,000원',
        tags: ['#쇼핑', '#위시리스트'],
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      CurationItem(
        id: 'sample_archived_1',
        type: ItemType.place,
        title: '연남동 트러플 생면 파스타',
        url: 'https://www.instagram.com/p/sample_yeonnam_pasta',
        platform: 'instagram',
        region: '서울',
        subRegion: '마포구',
        memoOrPrice: '재방문 의사 100%, 예약 필수',
        tags: ['#맛집'],
        isArchived: true,
        evaluation: 'good',
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      CurationItem(
        id: 'sample_archived_2',
        type: ItemType.item,
        title: '미니멀 데스크 무선 조명 스탠드',
        url: 'https://example.com/desk-lamp',
        platform: 'web',
        region: null,
        memoOrPrice: '49,000원',
        tags: ['#IT/데스크', '#쇼핑'],
        isArchived: true,
        evaluation: 'good',
        createdAt: now.subtract(const Duration(days: 12)),
      ),
      CurationItem(
        id: 'sample_archived_3',
        type: ItemType.place,
        title: '청사포 조개구이 오션뷰 본점',
        url: 'https://www.instagram.com/p/sample_cheongsapo_clam',
        platform: 'instagram',
        region: '부산',
        subRegion: '해운대구',
        memoOrPrice: '노을 시간대 창가 자리 최고',
        tags: ['#맛집', '#여행/명소'],
        isArchived: true,
        evaluation: 'good',
        createdAt: now.subtract(const Duration(days: 14)),
      ),
      CurationItem(
        id: 'sample_archived_4',
        type: ItemType.place,
        title: '압구정 팝업 디저트 카페',
        url: 'https://www.instagram.com/p/sample_apgujeong_dessert',
        platform: 'instagram',
        region: '서울',
        subRegion: '강남구',
        memoOrPrice: '분위기는 좋지만 웨이팅 대비 가격대가 아쉬움',
        tags: ['#카페', '#전시/팝업'],
        isArchived: true,
        evaluation: 'bad',
        createdAt: now.subtract(const Duration(days: 16)),
      ),
    ];
  }
}
