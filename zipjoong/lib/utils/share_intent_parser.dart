class SharedLinkPayload {
  final String url;
  final String suggestedTitle;
  final String platform;

  const SharedLinkPayload({
    required this.url,
    required this.suggestedTitle,
    required this.platform,
  });
}

class ShareIntentParser {
  static final RegExp _urlRegex = RegExp(
    r'https?://[^\s<>"\u2018\u2019\u201C\u201D]+',
    caseSensitive: false,
  );

  static final RegExp _trailingPunctuation = RegExp(r'[)\]>.,;!?]+$');

  static String detectPlatform(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('instagram.com') || lower.contains('instagr.am')) {
      return 'instagram';
    } else if (lower.contains('youtube.com') || lower.contains('youtu.be')) {
      return 'youtube';
    }
    return 'web';
  }

  /// 외부 앱(크롬·유튜브·인스타 등)에서 공유받은 텍스트/제목에서 URL과 추천 제목을 추출한다.
  /// 유효한 HTTP/HTTPS URL이 없으면 null을 반환한다.
  static SharedLinkPayload? parse({
    required String rawText,
    String? subject,
  }) {
    final trimmedText = rawText.trim();
    if (trimmedText.isEmpty) return null;

    final match = _urlRegex.firstMatch(trimmedText);
    if (match == null) return null;

    final rawUrl = match.group(0)!;
    final cleanedUrl = rawUrl.replaceAll(_trailingPunctuation, '');
    if (cleanedUrl.isEmpty) return null;

    final cleanedSubject = _cleanTitleCandidate(subject);
    final remainder = _cleanTitleCandidate(
      trimmedText.replaceFirst(rawUrl, ' '),
    );

    final suggestedTitle = cleanedSubject.isNotEmpty
        ? cleanedSubject
        : remainder;

    return SharedLinkPayload(
      url: cleanedUrl,
      suggestedTitle: suggestedTitle,
      platform: detectPlatform(cleanedUrl),
    );
  }

  static String _cleanTitleCandidate(String? value) {
    if (value == null) return '';
    final collapsed = value
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^[-|:·•\s]+|[-|:·•\s]+$'), '')
        .trim();
    if (collapsed.isEmpty || _urlRegex.hasMatch(collapsed)) {
      return '';
    }
    return collapsed;
  }
}
