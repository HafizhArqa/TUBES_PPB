import 'package:flutter/foundation.dart';

import '../api/api_models.dart';
import '../api/tera_repository.dart';

/// Global live counter store (`badgeStore`) driving Top App Bar & Bottom Nav badges.
class BadgeStore extends ChangeNotifier {
  BadgeStore({required this._repository});

  final TeraRepository _repository;

  int _cartCount = 0;
  int _unpaidInvoiceCount = 0;
  int _unreadNotifCount = 0;

  int get cartCount => _cartCount;
  int get unpaidInvoiceCount => _unpaidInvoiceCount;
  int get unreadNotifCount => _unreadNotifCount;

  /// Synchronizes all 3 badge counts for the given active `idPelanggan`.
  Future<DashboardSummaryDto> syncForCompany(int idPelanggan) async {
    final summary = await _repository.getDashboard(idPelanggan);
    _cartCount = summary.cartCount;
    _unpaidInvoiceCount = summary.unpaidInvoiceCount;
    _unreadNotifCount = summary.unreadNotifCount;
    notifyListeners();
    return summary;
  }

  void setCartCount(int count) {
    final normalized = count < 0 ? 0 : count;
    if (_cartCount == normalized) return;
    _cartCount = normalized;
    notifyListeners();
  }

  void setUnpaidInvoiceCount(int count) {
    final normalized = count < 0 ? 0 : count;
    if (_unpaidInvoiceCount == normalized) return;
    _unpaidInvoiceCount = normalized;
    notifyListeners();
  }

  void setUnreadNotifCount(int count) {
    final normalized = count < 0 ? 0 : count;
    if (_unreadNotifCount == normalized) return;
    _unreadNotifCount = normalized;
    notifyListeners();
  }

  void decrementUnreadNotif() {
    if (_unreadNotifCount <= 0) return;
    _unreadNotifCount--;
    notifyListeners();
  }

  void markAllNotifRead() {
    if (_unreadNotifCount == 0) return;
    _unreadNotifCount = 0;
    notifyListeners();
  }

  /// Resets all badge counts on logout.
  void reset() {
    if (_cartCount == 0 &&
        _unpaidInvoiceCount == 0 &&
        _unreadNotifCount == 0) {
      return;
    }
    _cartCount = 0;
    _unpaidInvoiceCount = 0;
    _unreadNotifCount = 0;
    notifyListeners();
  }
}
