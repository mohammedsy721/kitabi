/// Application-wide static configuration and Laravel API endpoints for Kitabi.
abstract final class AppConfig {
  /// عنوان IP الشبكة المحلية لسيرفر Laravel (عدّله هنا فقط إذا تغيّر IP الـ Wi-Fi)
  static const String serverIp = '10.71.226.207';

  /// منفذ سيرفر Laravel (`php artisan serve --host=0.0.0.0 --port=8000`)
  static const int serverPort = 8000;

  /// Base URL for the Laravel Sanctum REST API (`/api`).
  static const String baseUrl = String.fromEnvironment(
    'KITABI_API_URL',
    defaultValue: 'http://$serverIp:$serverPort/api',
  );

  /// Active API base URL synchronized by `RepositoryRegistry`.
  static String activeBaseUrl = baseUrl;

  /// SharedPreferences flag tracking whether the user has completed onboarding.
  static const String onboardingCompletedStorageKey =
      'kitabi_onboarding_completed_v1';

  /// Strips trailing slashes from an API base URL cleanly.
  static String normalizeApiBaseUrl(String rawUrl) {
    var normalized = rawUrl.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized.isEmpty ? baseUrl : normalized;
  }

  /// Derives the Laravel server origin (`http://host:port`) from [apiUrl]
  /// (defaulting to [activeBaseUrl]) by stripping any trailing `/api` suffix.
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

  /// Returns `true` when [path] points to a bundled Flutter asset.
  static bool isAssetPath(String? path) {
    final trimmed = path?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    return trimmed.startsWith('assets/');
  }

  /// Returns `true` when [path] points to a local device file (e.g. a cover
  /// image uploaded from device files) rather than a remote URL or Laravel
  /// relative `/storage/...` path.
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
    // Windows drive letter paths (e.g. C:\Users\... or D:/images/...)
    if (RegExp(r'^[a-zA-Z]:[/\\]').hasMatch(trimmed)) {
      return true;
    }
    // Unix / Android / iOS absolute device paths (excluding Laravel `/storage/`).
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

  /// Strips a `file://` URI scheme if present so [File] can open [path].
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

  /// Resolves a media path or URL returned by Laravel into a full HTTP(S) URL,
  /// while preserving local uploaded device file paths untouched.
  ///
  /// - `null` or empty -> returns `null` (rendering warm classic book fallbacks)
  /// - `http://...` or `https://...` -> returned unmodified
  /// - Local device file path (`file://...`, `/data/...`, `C:\...`) -> returned unmodified
  /// - Relative path (`/storage/books/cover.jpg` or `books/cover.jpg`) ->
  ///   cleanly joined with [serverBaseOrigin].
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

  /// Network request timeouts.
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);

  /// Duration before the splash screen transitions into the app.
  static const Duration splashDuration = Duration(milliseconds: 2800);

  /// Localization persistence & defaults.
  static const String defaultLocaleCode = 'en';
  static const List<String> supportedLocaleCodes = ['en', 'ar'];
  static const String localeStorageKey = 'kitabi_locale_code';

  /// Secure storage key for Laravel Sanctum Bearer tokens.
  static const String secureTokenKey = 'kitabi_sanctum_token';

  /// Optional custom splash background asset path.
  static const String splashBackgroundAsset = 'assets/images/splash_bg.jpg';

  /// Fixed bundled asset path for the single Library Owner's Sham Cash QR/account
  /// image shown to customers when topping up their digital wallet.
  static const String ownerShamCashAssetPath =
      'assets/images/owner_sham_cash.jpg';

  /// Brand & release metadata.
  static const String appNameEn = 'Kitabi';
  static const String appNameAr = 'كتابي';
  static const String appVersion = '1.0.0';
}
