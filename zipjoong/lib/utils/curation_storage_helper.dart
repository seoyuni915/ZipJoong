import 'dart:convert';

/// 로컬 영구 저장(JSON 파싱), 외부 링크 URL 정규화, 항목 수정(Edit) 순수 로직 헬퍼
class CurationStorageHelper {
  /// 외부 브라우저 실행 전 URL을 검증·정규화한다.
  /// http/https 스킴이 아니거나 호스트가 비어 있으면 null을 반환한다.
  static Uri? normalizeLaunchUri(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(trimmed);
    final hasOtherScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(trimmed);

    final candidate = hasScheme
        ? trimmed
        : (hasOtherScheme ? trimmed : 'https://$trimmed');

    final uri = Uri.tryParse(candidate);
    if (uri == null) return null;

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;
    if (uri.host.isEmpty || !uri.host.contains('.')) return null;

    return uri;
  }

  /// 저장된 JSON 문자열을 안전하게 Map 리스트로 디코딩한다.
  /// 값이 없거나 JSON이 손상된 경우 null을 반환해 호출부가 기본값으로 폴백하도록 한다.
  static List<Map<String, dynamic>>? tryDecodeItemMaps(String? jsonString) {
    if (jsonString == null || jsonString.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! List) return null;
      final result = <Map<String, dynamic>>[];
      for (final entry in decoded) {
        if (entry is Map) {
          result.add(Map<String, dynamic>.from(entry));
        }
      }
      return result;
    } catch (_) {
      return null;
    }
  }

  /// 기존 항목의 고유 속성(id, isArchived, evaluation, createdAt)을 유지하면서
  /// 수정된 필드만 반영한 새 Map을 반환한다.
  static Map<String, dynamic> applyItemEdit({
    required Map<String, dynamic> original,
    required String typeName,
    required String title,
    required String url,
    required String platform,
    required String? region,
    required String? subRegion,
    required String memoOrPrice,
    required List<String> tags,
  }) {
    final isPlace = typeName == 'place';
    return {
      'id': original['id'],
      'type': typeName,
      'title': title.trim(),
      'url': url.trim(),
      'platform': platform,
      'region': isPlace ? region : null,
      'subRegion': isPlace ? subRegion : null,
      'memoOrPrice': memoOrPrice.trim(),
      'tags': List<String>.from(tags),
      'isArchived': original['isArchived'] ?? false,
      'evaluation': original['evaluation'],
      'createdAt': original['createdAt'],
    };
  }
}
