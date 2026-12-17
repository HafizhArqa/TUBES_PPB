import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/app_state.dart';
import '../../models/catalog_cart_state.dart';
import '../api/api_models.dart';
import '../api/tera_repository.dart';
import 'auth_store.dart';
import 'badge_store.dart';
import 'company_store.dart';

/// Unified helper that synchronizes all 4 modules' stores (`AuthStore`,
/// `CompanyStore`, `BadgeStore`, `AppState`, `CatalogCartState`) from the
/// active [TeraRepository] (live Supabase or mock in tests).
class TeraSyncService {
  TeraSyncService._();

  static Future<void> hydrateAll({
    required TeraRepository repository,
    required CompanyStore companyStore,
    required BadgeStore badgeStore,
    required AuthSessionDto session,
    bool resetCartOnCompanyChange = false,
  }) async {
    String? authUid;
    if (repository.isLiveBackend) {
      try {
        authUid = Supabase.instance.client.auth.currentUser?.id;
      } catch (_) {
        authUid = null;
      }
    }

    AuthStore.instance.setAuthenticatedSession(session, authUid: authUid);
    companyStore.hydrateFromSession(session);

    final activeCompany = companyStore.activePelanggan;
    final activeId = activeCompany?.idPelanggan ?? session.activePelangganId;

    DashboardSummaryDto? summary;
    List<NotificationItemDto>? notifs;
    List<UnitDto>? units;

    if (activeId > 0) {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        badgeStore.syncForCompany(activeId),
        repository.getNotifications(activeId),
        repository.getUnits(),
      ]);
      summary = results[0] as DashboardSummaryDto;
      notifs = results[1] as List<NotificationItemDto>;
      units = results[2] as List<UnitDto>;
      companyStore.setHasActiveUnpaidBills(summary.unpaidInvoiceCount > 0);
    } else {
      units = await repository.getUnits();
    }

    AppState.instance.syncFromBackend(
      session: session,
      activeCompany: activeCompany,
      dashboard: summary,
      remoteNotifications: notifs,
      units: units,
    );

    CatalogCartState.instance.syncFromBackend(
      session: session,
      activeCompany: activeCompany,
      units: units,
      unreadNotifCount: summary?.unreadNotifCount ?? 0,
      resetCartOnCompanyChange: resetCartOnCompanyChange,
    );
  }

  /// Refreshes active company dashboard, units, notifications, and badges.
  static Future<void> refreshActiveCompany(BuildContext context) async {
    final repo = context.read<TeraRepository>();
    final companyStore = context.read<CompanyStore>();
    final badgeStore = context.read<BadgeStore>();
    if (!repo.isLiveBackend && !AuthStore.instance.isAuthenticated) return;

    final session = await repo.getCurrentSession();
    await hydrateAll(
      repository: repo,
      companyStore: companyStore,
      badgeStore: badgeStore,
      session: session,
    );
  }

  /// Signs out cleanly across Supabase Auth and clears all module stores.
  static Future<void> signOutAll(BuildContext context) async {
    TeraRepository? repo;
    CompanyStore? companyStore;
    BadgeStore? badgeStore;
    try {
      repo = Provider.of<TeraRepository>(context, listen: false);
    } catch (_) {}
    try {
      companyStore = Provider.of<CompanyStore>(context, listen: false);
    } catch (_) {}
    try {
      badgeStore = Provider.of<BadgeStore>(context, listen: false);
    } catch (_) {}

    if (repo != null) {
      try {
        await repo.logout();
      } catch (_) {}
    }
    AuthStore.instance.logout();
    companyStore?.clear();
    badgeStore?.reset();
    AppState.instance.clearBackendSession();
    CatalogCartState.instance.clearCart();
  }
}

