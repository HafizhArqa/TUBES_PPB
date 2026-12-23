import 'package:flutter/foundation.dart';

/// Central REST API configuration connecting `tera_mobile` (`TUBES_PPB`) to the
/// shared `TUBES_PPWEB` NestJS + Prisma ORM + Neon PostgreSQL backend.
///
/// Override at run/build time via `--dart-define`:
/// ```bash
/// # Local Chrome / Edge / Windows desktop (default):
/// flutter run -d edge
///
/// # Physical phone on same Wi-Fi or deployed Render production URL:
/// flutter run --dart-define=API_BASE_URL=https://tera-backend.onrender.com/api
///
/// # Optional legacy Supabase fallback:
/// flutter run --dart-define=BACKEND_MODE=supabase
/// ```
class ApiConfig {
  ApiConfig._();

  /// Active backend mode: `'nestjs'` (default, shared with PPWEB) or `'supabase'`.
  static const String backendMode = String.fromEnvironment(
    'BACKEND_MODE',
    defaultValue: 'nestjs',
  );

  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static bool get useSupabaseBackend =>
      backendMode.trim().toLowerCase() == 'supabase';

  /// Effective base URL including the `/api` global prefix used by NestJS.
  ///
  /// Uses `http://10.0.2.2:3000/api` automatically on Android emulators and
  /// `http://localhost:3000/api` on Web, Windows, macOS, Linux, and iOS.
  static String get apiBaseUrl {
    final override = _configuredBaseUrl.trim();
    if (override.isNotEmpty) {
      return _stripTrailingSlash(override);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://localhost:3000/api';
  }

  /// Backend origin without the `/api` suffix (for static `/uploads/*` assets).
  static String get backendOrigin {
    final base = apiBaseUrl;
    if (base.endsWith('/api')) {
      return base.substring(0, base.length - 4);
    }
    return base;
  }

  /// Resolves an endpoint path relative to [apiBaseUrl] with optional query params.
  static Uri resolve(String path, [Map<String, dynamic>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$apiBaseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    final filtered = <String, String>{};
    for (final entry in queryParameters.entries) {
      final val = entry.value?.toString().trim() ?? '';
      if (val.isNotEmpty) {
        filtered[entry.key] = val;
      }
    }
    return filtered.isEmpty ? uri : uri.replace(queryParameters: filtered);
  }

  /// Resolves unit image URLs returned by NestJS (`gambar_url` / `gambar`).
  ///
  /// - Full `http(s)://` URLs are returned as-is.
  /// - Backend `/uploads/...` files are resolved against [backendOrigin].
  /// - Web-only `/images/units/...` paths return `null` so Flutter cleanly
  ///   displays its bundled `assets/images/units/*.png` fallback without 404.
  static String? resolveUnitImageUrl(String? rawPath) {
    if (rawPath == null) return null;
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/uploads/')) {
      return '$backendOrigin$trimmed';
    }
    if (trimmed.startsWith('uploads/')) {
      return '$backendOrigin/$trimmed';
    }
    return null;
  }

  static String _stripTrailingSlash(String value) {
    var result = value;
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }
}
