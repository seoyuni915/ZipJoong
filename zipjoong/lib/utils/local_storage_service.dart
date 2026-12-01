import 'package:shared_preferences/shared_preferences.dart';

import '../models/curation_item.dart';
import 'curation_storage_helper.dart';

class LocalStorageService {
  static const String _itemsKey = 'zipjoong_items_v1';
  static const String _placeTagsKey = 'zipjoong_place_tags_v1';
  static const String _itemTagsKey = 'zipjoong_item_tags_v1';

  static Future<
    ({
      List<CurationItem>? items,
      List<String>? placeTags,
      List<String>? itemTags,
    })
  >
  loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawItems = prefs.getString(_itemsKey);
      final decodedMaps = CurationStorageHelper.tryDecodeItemMaps(rawItems);
      final items = decodedMaps?.map(CurationItem.fromJson).toList();

      final placeTags = prefs.getStringList(_placeTagsKey);
      final itemTags = prefs.getStringList(_itemTagsKey);

      return (
        items: items,
        placeTags: (placeTags != null && placeTags.isNotEmpty)
            ? placeTags
            : null,
        itemTags: (itemTags != null && itemTags.isNotEmpty) ? itemTags : null,
      );
    } catch (_) {
      return (items: null, placeTags: null, itemTags: null);
    }
  }

  static Future<void> saveItems(List<CurationItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_itemsKey, CurationItem.encodeList(items));
    } catch (_) {
      // 로컬 저장소 미지원 환경에서는 조용히 무시
    }
  }

  static Future<void> saveTags({
    required List<String> placeTags,
    required List<String> itemTags,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_placeTagsKey, placeTags);
      await prefs.setStringList(_itemTagsKey, itemTags);
    } catch (_) {
      // 로컬 저장소 미지원 환경에서는 조용히 무시
    }
  }
}
