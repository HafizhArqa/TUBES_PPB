import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/badge_store.dart';
import '../../core/state/company_store.dart';
import '../../core/state/tera_sync_service.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';
import '../../models/app_state.dart' show AppState;
import '../components/bottom_sheet_frame.dart';
import '../components/status_pill.dart';
import 'help_sheet.dart';
import 'logout_dialog.dart';

/// Account & Quick Menu bottom sheet with Multi-PT Switcher (Marta Clean Look).
Future<void> showAccountQuickMenuSheet(BuildContext context) {
  return showTeraBottomSheet<void>(
    context: context,
    builder: (_) => const AccountQuickMenuBottomSheet(),
  );
}

class AccountQuickMenuBottomSheet extends StatefulWidget {
  const AccountQuickMenuBottomSheet({super.key});

  @override
  State<AccountQuickMenuBottomSheet> createState() =>
      _AccountQuickMenuBottomSheetState();
}

class _AccountQuickMenuBottomSheetState
    extends State<AccountQuickMenuBottomSheet> {
  bool _showCompanySwitcher = false;

  static String _initialsFromName(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'JK';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _selectCompany(PelangganDto company) async {
    final companyStore = context.read<CompanyStore>();
    final badgeStore = context.read<BadgeStore>();
    final rootNav = Navigator.of(context, rootNavigator: true);
    final navigator = Navigator.of(context);

    if (companyStore.activePelanggan?.idPelanggan == company.idPelanggan) {
      setState(() => _showCompanySwitcher = false);
      return;
    }

    try {
      final repo = context.read<TeraRepository>();
      final switched = await companyStore.switchCompany(company.idPelanggan);
      if (repo.isLiveBackend) {
        final session = await repo.getCurrentSession();
        await TeraSyncService.hydrateAll(
          repository: repo,
          companyStore: companyStore,
          badgeStore: badgeStore,
          session: session,
          resetCartOnCompanyChange: true,
        );
      } else {
        final summary = await badgeStore.syncForCompany(switched.idPelanggan);
        companyStore.setHasActiveUnpaidBills(summary.unpaidInvoiceCount > 0);
      }
      if (navigator.canPop()) {
        navigator.pop();
      }
      if (rootNav.mounted) {
        ToastStore.showSuccess(
          rootNav.context,
          'Konteks aktif beralih ke ${switched.namaPerusahaan}.',
        );
      }
    } catch (e) {
      if (rootNav.mounted) {
        ToastStore.showError(rootNav.context, 'Gagal mengganti perusahaan: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authStore = context.watch<AuthStore>();
    final appState = context.watch<AppState>();
    final companyStore = context.watch<CompanyStore>();
    final picName = authStore.user?.nama ?? appState.picName;
    final activeCompany = companyStore.activePelanggan;
    final textTheme = Theme.of(context).textTheme;

    return BottomSheetFrame(
      showCloseButton: false,
      contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Marta-styled Identity Header with gradient avatar & verified indicator
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: <Widget>[
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: TeraColors.actionBlue,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _initialsFromName(picName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (companyStore.isProfileComplete)
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: TeraColors.success,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        picName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeCompany?.namaPerusahaan ?? 'Belum ada perusahaan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TeraTextStyles.secondaryLabel(),
                      ),
                      const SizedBox(height: 7),
                      StatusPill(
                        label: companyStore.isProfileComplete
                            ? 'Profil B2B 4/4 Lengkap'
                            : 'Profil B2B ${companyStore.completedFieldCount}/4',
                        variant: companyStore.isProfileComplete
                            ? StatusPillVariant.success
                            : StatusPillVariant.warning,
                        showDot: true,
                        compact: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 6),

          // Menu 1: Profil Akun & NPWP
          _QuickMenuRow(
            icon: Icons.person_outline_rounded,
            iconBg: TeraColors.infoSoft,
            iconColor: TeraColors.actionBlue,
            label: 'Profil Akun & NPWP',
            onTap: () {
              final rootNav = Navigator.of(context, rootNavigator: true);
              Navigator.of(context).pop();
              rootNav.pushNamed(AppRoutes.profile);
            },
          ),
          const Divider(height: 1),

          // Menu 2: Ganti / Lihat Perusahaan (Multi-PT Switcher)
          _QuickMenuRow(
            icon: Icons.apartment_rounded,
            iconBg: TeraColors.infoSoft,
            iconColor: TeraColors.actionBlue,
            label: 'Ganti / Lihat Perusahaan',
            trailingText: '${companyStore.companies.length} PT',
            isExpanded: _showCompanySwitcher,
            onTap: () {
              setState(() => _showCompanySwitcher = !_showCompanySwitcher);
            },
          ),

          if (_showCompanySwitcher) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 12),
              child: Column(
                children: <Widget>[
                  for (final company in companyStore.companies)
                    _CompanySwitcherTile(
                      company: company,
                      isActive:
                          activeCompany?.idPelanggan == company.idPelanggan,
                      isSwitching: companyStore.isSwitching,
                      onTap: () => _selectCompany(company),
                    ),
                ],
              ),
            ),
          ],
          const Divider(height: 1),

          // Menu 3: Pusat Bantuan TERA
          _QuickMenuRow(
            icon: Icons.headset_mic_outlined,
            iconBg: TeraColors.successSoft,
            iconColor: TeraColors.successDark,
            label: 'Pusat Bantuan TERA',
            onTap: () {
              final rootNav = Navigator.of(context, rootNavigator: true);
              Navigator.of(context).pop();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (rootNav.mounted) {
                  showPusatBantuanSheet(rootNav.context);
                }
              });
            },
          ),
          const SizedBox(height: 14),

          // Clean pure-white bordered shadowed Logout Button
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextButton.icon(
              onPressed: () {
                final rootNav = Navigator.of(context, rootNavigator: true);
                Navigator.of(context).pop();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (rootNav.mounted) {
                    showLogoutConfirmationDialog(rootNav.context);
                  }
                });
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: TeraColors.danger,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text(
                'Keluar dari Portal Klien',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMenuRow extends StatelessWidget {
  const _QuickMenuRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.trailingText,
    this.isExpanded = false,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;
  final String? trailingText;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: TeraColors.textPrimary,
                ),
              ),
            ),
            if (trailingText != null) ...<Widget>[
              StatusPill(
                label: trailingText!,
                variant: StatusPillVariant.info,
                compact: true,
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              isExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.chevron_right_rounded,
              size: 21,
              color: TeraColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _CompanySwitcherTile extends StatelessWidget {
  const _CompanySwitcherTile({
    required this.company,
    required this.isActive,
    required this.isSwitching,
    required this.onTap,
  });

  final PelangganDto company;
  final bool isActive;
  final bool isSwitching;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: isActive ? TeraColors.infoSoft : TeraColors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: isSwitching ? null : onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive
                    ? TeraColors.actionBlue.withValues(alpha: 0.35)
                    : TeraColors.border,
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        company.namaPerusahaan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: isActive
                              ? TeraColors.primaryNavy
                              : TeraColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        company.isProfileComplete
                            ? 'NPWP: ${company.npwp}'
                            : 'Profil B2B belum lengkap (${company.completedProfileCount}/4)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: company.isProfileComplete
                              ? TeraColors.textSecondary
                              : TeraColors.warningDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isActive
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: isActive
                      ? TeraColors.actionBlue
                      : TeraColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
