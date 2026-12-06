/// 피드 카드·상세 화면에서 태그·유형·플랫폼별 아이콘과 웜 에디토리얼 컬러를 결정하는 순수 헬퍼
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
          bgStartHex: 0xFFF7F0E6,
          bgEndHex: 0xFFEDE0CE,
          iconColorHex: 0xFF6B4423,
        );
      }
      if (joined.contains('맛집') || joined.contains('식당') || joined.contains('파스타')) {
        return const CategoryVisualStyle(
          iconKey: 'restaurant',
          bgStartHex: 0xFFFDF0E8,
          bgEndHex: 0xFFF7DDD0,
          iconColorHex: 0xFFD9541E,
        );
      }
      if (joined.contains('전시') || joined.contains('팝업')) {
        return const CategoryVisualStyle(
          iconKey: 'exhibition',
          bgStartHex: 0xFFEEF1F7,
          bgEndHex: 0xFFDFE5F0,
          iconColorHex: 0xFF334766,
        );
      }
      if (joined.contains('여행') || joined.contains('명소') || joined.contains('바다')) {
        return const CategoryVisualStyle(
          iconKey: 'travel',
          bgStartHex: 0xFFEAF3F5,
          bgEndHex: 0xFFD9E9EE,
          iconColorHex: 0xFF235B6E,
        );
      }
      return const CategoryVisualStyle(
        iconKey: 'place',
        bgStartHex: 0xFFF5F1E8,
        bgEndHex: 0xFFE9E2D4,
        iconColorHex: 0xFF3D352E,
      );
    }

    if (joined.contains('it') || joined.contains('데스크') || joined.contains('전자')) {
      return const CategoryVisualStyle(
        iconKey: 'tech',
        bgStartHex: 0xFFEEEFF4,
        bgEndHex: 0xFFE0E2EC,
        iconColorHex: 0xFF2C3245,
      );
    }
    if (joined.contains('패션') || joined.contains('의류')) {
      return const CategoryVisualStyle(
        iconKey: 'fashion',
        bgStartHex: 0xFFF8EFEF,
        bgEndHex: 0xFFEEE0DF,
        iconColorHex: 0xFF7A3E48,
      );
    }
    return const CategoryVisualStyle(
      iconKey: 'shopping',
      bgStartHex: 0xFFF6F1E9,
      bgEndHex: 0xFFEBE2D3,
      iconColorHex: 0xFF4A3D31,
    );
  }

  static PlatformVisualStyle resolvePlatform(String platform) {
    switch (platform.toLowerCase()) {
      case 'instagram':
        return const PlatformVisualStyle(
          label: 'Instagram',
          accentHex: 0xFFD62976,
        );
      case 'youtube':
        return const PlatformVisualStyle(
          label: 'YouTube',
          accentHex: 0xFFD93025,
        );
      default:
        return const PlatformVisualStyle(
          label: 'Web',
          accentHex: 0xFF111111,
        );
    }
  }
}
