/// 피드 카드·상세 화면에서 태그·유형·플랫폼별 아이콘과 모던 뉴트럴 컬러를 결정하는 순수 헬퍼
class CategoryVisualStyle {
  final String iconKey;
  final int bgStartHex;
  final int bgEndHex;
  final int iconColorHex;

  const CategoryVisualStyle({
    required this.iconKey,
    required this.bgStartHex,
    required this.bgEndHex,
    required this.iconColorHex,
  });
}

class PlatformVisualStyle {
  final String label;
  final int accentHex;

  const PlatformVisualStyle({
    required this.label,
    required this.accentHex,
  });
}

class CategoryVisualHelper {
  static CategoryVisualStyle resolveCategory({
    required bool isPlace,
    required List<String> tags,
  }) {
    final joined = tags.join(' ').toLowerCase();

    if (isPlace) {
      if (joined.contains('카페') || joined.contains('커피')) {
        return const CategoryVisualStyle(
          iconKey: 'cafe',
          bgStartHex: 0xFFF2F4F6,
          bgEndHex: 0xFFF2F4F6,
          iconColorHex: 0xFF4E5968,
        );
      }
      if (joined.contains('맛집') || joined.contains('식당') || joined.contains('파스타')) {
        return const CategoryVisualStyle(
          iconKey: 'restaurant',
          bgStartHex: 0xFFFFF4EC,
          bgEndHex: 0xFFFFF4EC,
          iconColorHex: 0xFFFF6F0F,
        );
      }
      if (joined.contains('전시') || joined.contains('팝업')) {
        return const CategoryVisualStyle(
          iconKey: 'exhibition',
          bgStartHex: 0xFFF2F4F6,
          bgEndHex: 0xFFF2F4F6,
          iconColorHex: 0xFF3182F6,
        );
      }
      if (joined.contains('여행') || joined.contains('명소') || joined.contains('바다')) {
        return const CategoryVisualStyle(
          iconKey: 'travel',
          bgStartHex: 0xFFEFF6FF,
          bgEndHex: 0xFFEFF6FF,
          iconColorHex: 0xFF3182F6,
        );
      }
      return const CategoryVisualStyle(
        iconKey: 'place',
        bgStartHex: 0xFFF2F4F6,
        bgEndHex: 0xFFF2F4F6,
        iconColorHex: 0xFF4E5968,
      );
    }

    if (joined.contains('it') || joined.contains('데스크') || joined.contains('전자')) {
      return const CategoryVisualStyle(
        iconKey: 'tech',
        bgStartHex: 0xFFF2F4F6,
        bgEndHex: 0xFFF2F4F6,
        iconColorHex: 0xFF333D4B,
      );
    }
    if (joined.contains('패션') || joined.contains('의류')) {
      return const CategoryVisualStyle(
        iconKey: 'fashion',
        bgStartHex: 0xFFF2F4F6,
        bgEndHex: 0xFFF2F4F6,
        iconColorHex: 0xFF4E5968,
      );
    }
    return const CategoryVisualStyle(
      iconKey: 'shopping',
      bgStartHex: 0xFFF2F4F6,
      bgEndHex: 0xFFF2F4F6,
      iconColorHex: 0xFF4E5968,
    );
  }

  static PlatformVisualStyle resolvePlatform(String platform) {
    switch (platform.toLowerCase()) {
      case 'instagram':
        return const PlatformVisualStyle(
          label: 'Instagram',
          accentHex: 0xFFE1306C,
        );
      case 'youtube':
        return const PlatformVisualStyle(
          label: 'YouTube',
          accentHex: 0xFFFF0000,
        );
      default:
        return const PlatformVisualStyle(
          label: 'Web',
          accentHex: 0xFF4E5968,
        );
    }
  }
}
