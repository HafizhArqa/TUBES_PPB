/// Official REST API endpoint paths for Laravel backend `TERA-research`.
abstract final class ApiEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'TERA_API_BASE_URL',
    defaultValue: 'https://tera.utamatelekomindo.co.id',
  );

  // Auth (`routes/auth.php`)
  static const String login = '/login';
  static const String register = '/register';
  static const String registerVerifyOtp = '/register/verify-otp';
  static const String registerResendOtp = '/register/resend-otp';
  static const String forgotPassword = '/forgot-password';
  static const String verifyOtp = '/verify-otp';
  static const String verifyOtpResend = '/verify-otp/resend';
  static const String resetPassword = '/reset-password';
  static const String logout = '/logout';

  // Dashboard & Profile (`routes/web.php`)
  static const String dashboard = '/pelanggan/dashboard';
  static const String switchPerusahaan = '/pelanggan/switch-perusahaan';
  static const String profile = '/profile';
  static const String password = '/password';

  // Catalog & Cart
  static const String units = '/pelanggan/unit';
  static const String cart = '/pelanggan/keranjang';
  static String cartAdd(int idUnit) => '/pelanggan/keranjang/tambah/$idUnit';
  static String cartUpdate(int idUnit) => '/pelanggan/keranjang/update/$idUnit';
  static String cartDelete(int idUnit) => '/pelanggan/keranjang/hapus/$idUnit';
  static const String cartClear = '/pelanggan/keranjang/kosongkan';
  static const String submitRentalRequest = '/pelanggan/permintaan';

  // Installments, History, Contract Detail & SLA
  static const String installments = '/pelanggan/angsuran';
  static String payInstallment(int idInvoice) =>
      '/pelanggan/angsuran/$idInvoice/bayar';

  static const String history = '/pelanggan/riwayat';
  static String contractDetail(int idRequest) =>
      '/pelanggan/permintaan/$idRequest';
  static String approveOffer(int idRequest) =>
      '/pelanggan/permintaan/$idRequest/setujui-penawaran';
  static String extendContract(int idRequest) =>
      '/pelanggan/permintaan/$idRequest/perpanjang';
  static String requestAddendum(int idRequest) =>
      '/pelanggan/permintaan/$idRequest/ajukan-addendum';

  static const String sla = '/pelanggan/sla';
  static String confirmSla(int idTicket) => '/pelanggan/sla/$idTicket/konfirmasi';

  // Private secure files (requires `Authorization: Bearer <token>`)
  static String privateFile(String type, int id, [String? field]) {
    if (field == null || field.isEmpty) {
      return '/files/$type/$id';
    }
    return '/files/$type/$id/$field';
  }

  /// Resolves a relative endpoint path to a full URI string.
  static Uri resolve(String path, [Map<String, dynamic>? queryParameters]) {
    final normalizedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$normalizedBase$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    final filtered = <String, String>{};
    for (final entry in queryParameters.entries) {
      if (entry.value != null && entry.value.toString().trim().isNotEmpty) {
        filtered[entry.key] = entry.value.toString();
      }
    }
    return uri.replace(queryParameters: filtered);
  }
}
