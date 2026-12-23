/// Central Supabase configuration for TERA Mobile Client Portal.
///
/// Connects to the shared `FlutterTest101` Supabase project (`ooijlsvbjttpudvmlult`)
/// used by the `TUBES_PPWEB` Admin & Client Web Portal so all units, customers,
/// rental requests, contracts, invoices, SLA tickets, and storage files stay
/// synchronized in real time.
///
/// Can be overridden at build/run time via `--dart-define`:
/// ```bash
/// flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
/// ```
class SupabaseConfig {
  SupabaseConfig._();

  static const String projectRef = 'ooijlsvbjttpudvmlult';

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ooijlsvbjttpudvmlult.supabase.co',
  );

  /// Publishable API key (safe for client-side use; protected by Postgres RLS).
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_SSKMrhsPafipaupmwFZ5Pw_GZ0jzePX',
  );

  /// Private bucket for payment proofs, contract PDFs, and SLA attachments.
  static const String privateFilesBucket = 'tera-files';

  /// Public bucket for unit catalog images uploaded from Web Admin.
  static const String unitImagesBucket = 'tera-unit-images';

  /// Edge Function name for client self-delete and admin account lifecycle.
  static const String accountAdminFunction = 'tera-account-admin';

  /// Builds a public URL for an image stored in `tera-unit-images` if [path]
  /// is already an HTTP(S) URL or a Supabase storage path.
  static String? resolvePublicUnitImageUrl(String? path) {
    if (path == null) return null;
    final trimmed = path.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return '$url/storage/v1/object/public/$unitImagesBucket/$trimmed';
  }
}

