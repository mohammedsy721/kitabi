// إعدادات عنوان الخادم والمهلات وروابط الوسائط

abstract final class AppConfig {
  // عدّل عنوان الـ IP هنا ليطابق شبكة جهازك المحلي
  static const String serverIp = '10.71.226.207';
  static const int serverPort = 8000;

  static const String baseUrl = String.fromEnvironment(
    'KITABI_API_URL',
    defaultValue: 'http://$serverIp:$serverPort/api',
  );

  static String activeBaseUrl = baseUrl;

  static const String onboardingCompletedStorageKey =
      'kitabi_onboarding_completed_v1';

  static String normalizeApiBaseUrl(String rawUrl) {
    var normalized = rawUrl.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized.isEmpty ? baseUrl : normalized;
  }

  static String serverBaseOrigin([String? apiUrl]) {
    var normalized = normalizeApiBaseUrl(apiUrl ?? activeBaseUrl);
    if (normalized.toLowerCase().endsWith('/api')) {
      normalized = normalized.substring(0, normalized.length - 4);
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  static bool isAssetPath(String? path) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    return trimmed.startsWith('assets/');
  }

  static bool isLocalFilePath(String? path) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return false;
    }
    if (lower.startsWith('file://') || lower.startsWith('content://')) {
      return true;
    }

    if (RegExp(r'^[a-zA-Z]:[/\\]').hasMatch(trimmed)) {
      return true;
    }

    const localPrefixes = <String>[
      '/data/',
      '/storage/emulated/',
      '/storage/self/',
      '/sdcard/',
      '/mnt/',
      '/users/',
      '/var/',
      '/tmp/',
      '/private/',
      '/home/',
    ];
    return localPrefixes.any(lower.startsWith);
  }

  static String toLocalFilePath(String path) {
    final trimmed = path.trim();
    if (trimmed.toLowerCase().startsWith('file://')) {
      try {
        return Uri.parse(trimmed).toFilePath();
      } catch (_) {
        return trimmed.substring(7);
      }
    }
    return trimmed;
  }

  // تحويل المسار النسبي من الخادم إلى رابط كامل للوسائط
  static String? resolveMediaUrl(String? path, {String? baseUrl}) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        isAssetPath(trimmed) ||
        isLocalFilePath(trimmed)) {
      return trimmed;
    }

    final origin = serverBaseOrigin(baseUrl);
    final relative = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    if (origin.isEmpty) return '/$relative';
    return '$origin/$relative';
  }

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);

  static const Duration splashDuration = Duration(milliseconds: 2800);

  static const String defaultLocaleCode = 'en';
  static const List<String> supportedLocaleCodes = ['en', 'ar'];
  static const String localeStorageKey = 'kitabi_locale_code';

  static const String secureTokenKey = 'kitabi_sanctum_token';

  static const String splashBackgroundAsset = 'assets/images/splash_bg.jpg';

  static const String ownerShamCashAssetPath =
      'assets/images/owner_sham_cash.jpg';

  static const String appNameEn = 'Kitabi';
  static const String appNameAr = 'كتابي';
  static const String appVersion = '1.0.0';
}
