import 'api_models.dart';

/// Abstract data contract shared between Phase 0-1 (`MockTeraRepository`)
/// and Phase 2 (`HttpTeraRepository` talking to Laravel `TERA-research`).
abstract class TeraRepository {
  // ---- Auth ----
  Future<AuthSessionDto> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  });

  Future<void> register({
    required String namaPic,
    required String namaPerusahaan,
    required String email,
    required String nomorWa,
    required String password,
    required String passwordConfirmation,
  });

  Future<AuthSessionDto> verifyRegisterOtp({
    required String email,
    required String otpCode,
  });

  Future<void> resendRegisterOtp({required String email});

  Future<void> requestPasswordReset({required String identifier});

  Future<String> verifyResetOtp({
    required String email,
    required String otpCode,
  });

  Future<void> resendResetOtp({required String email});

  Future<void> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  });

  Future<void> logout();

  // ---- Dashboard, Multi-PT & Profile ----
  Future<AuthSessionDto> getCurrentSession();

  Future<DashboardSummaryDto> getDashboard(int idPelanggan);

  Future<PelangganDto> switchPerusahaan(int idPelanggan);

  Future<UserDto> updatePicProfile({
    required String nama,
    required String username,
    required String email,
    required String telepon,
  });

  Future<PelangganDto> updateCompanyProfile({
    required int idPelanggan,
    required String namaPerusahaan,
    required String npwp,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
  });

  Future<PelangganDto> createCompanyProfile({
    required String namaPerusahaan,
    required String npwp,
    required String picNama,
    required String telepon,
    required String alamat,
    String teleponKantor = '',
  });

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  });

  Future<void> deleteAccount({required String password});

  // ---- Catalog & Cart ----
  Future<List<UnitDto>> getUnits({
    String? search,
    String? kategori,
    bool? inStockOnly,
    String? sortBy,
  });

  Future<List<CartItemDto>> getCart(int idPelanggan);

  Future<List<CartItemDto>> addToCart({
    required int idPelanggan,
    required int idUnit,
    int qty = 1,
  });

  Future<List<CartItemDto>> updateCartItemQty({
    required int idPelanggan,
    required int idUnit,
    required int qty,
  });

  Future<List<CartItemDto>> removeCartItem({
    required int idPelanggan,
    required int idUnit,
  });

  Future<void> clearCart(int idPelanggan);

  Future<KontrakSewaDto> submitRentalRequest({
    required int idPelanggan,
    required String jenisTransaksi,
    required int durasiBulan,
    required String skemaBayar,
    required String lokasiSite,
    String catatanTeknis = '',
  });

  // ---- Installments, Contracts & SLA ----
  Future<List<PembayaranInvoiceDto>> getInstallments(
    int idPelanggan, {
    InvoiceStatus? status,
    String? search,
  });

  Future<PembayaranInvoiceDto> submitPaymentConfirmation({
    required int idInvoice,
    required DateTime tanggalTransfer,
    required int nominalTransfer,
    required String namaPengirim,
    required String bankPengirim,
    required String kodeTransfer,
    String? buktiTransferPath,
  });

  Future<List<KontrakSewaDto>> getContracts(
    int idPelanggan, {
    ContractStatus? status,
  });

  Future<KontrakSewaDto> getContractDetail(int idRequest);

  Future<KontrakSewaDto> approveOffer(int idRequest);

  Future<KontrakSewaDto> extendContract({
    required int idRequest,
    required int tambahanBulan,
    String catatan = '',
  });

  Future<KontrakSewaDto> requestAddendum({
    required int idRequest,
    required String judul,
    required String deskripsi,
  });

  Future<KontrakSewaDto> uploadContractDocument({
    required int idRequest,
    required String fileName,
    required String filePath,
    required int fileSizeBytes,
  });

  Future<KontrakSewaDto> removeContractDocument(int idRequest);

  Future<List<SlaPolicyDto>> getSlaPolicies();

  Future<List<SlaTicketDto>> getSlaTickets(int idPelanggan);

  Future<SlaTicketDto> createSlaTicket({
    required int idPelanggan,
    required int idRequest,
    required SlaPriority prioritas,
    required String kategoriGangguan,
    required String kodeUnit,
    required String namaUnit,
    required int jumlahUnit,
    required String lokasiSite,
    required String ringkasanKendala,
    required String kronologi,
    required bool klaimTukarUnit,
    String? buktiLampiranNama,
    String? buktiLampiranPath,
  });

  Future<SlaTicketDto> confirmSlaTicket({
    required int idTicket,
    required int rating,
    String ulasan = '',
  });

  Future<CompanyRatingDto?> getCompanyPerformanceRating(int idPelanggan);

  Future<CompanyRatingDto> submitCompanyPerformanceRating({
    required int idPelanggan,
    required int rating,
    String ulasan = '',
  });

  // ---- Notifications & Official Contact Data ----
  Future<List<NotificationItemDto>> getNotifications(int idPelanggan);

  Future<void> markNotificationRead(int idNotification);

  Future<void> markAllNotificationsRead(int idPelanggan);

  List<BankAccountDto> getOfficialBankAccounts();
}
