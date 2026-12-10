import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_models.dart';
import '../../core/api/tera_repository.dart';
import '../../core/router/app_router.dart';
import '../../core/state/company_store.dart';
import '../../core/state/toast_store.dart';
import '../../core/theme/tera_theme.dart';
import '../components/bottom_sheet_frame.dart';
import '../components/status_pill.dart';

/// Pusat Bantuan TERA bottom sheet (Marta Clean Look with B2B-gated bank info).
Future<void> showPusatBantuanSheet(BuildContext context) {
  return showTeraBottomSheet<void>(
    context: context,
    builder: (_) => const PusatBantuanBottomSheet(),
  );
}

class PusatBantuanBottomSheet extends StatelessWidget {
  const PusatBantuanBottomSheet({super.key});

  static const String whatsappDisplay = '0813-8154-1032';
  static const String whatsappNumberE164 = '6281381541032';
  static const String financeEmail = 'teraapp6@gmail.com';

  Future<void> _openWhatsApp(BuildContext context) async {
    final rootNav = Navigator.of(context, rootNavigator: true);
    final company =
        context.read<CompanyStore>().activePelanggan?.namaPerusahaan ?? '';
    final message = Uri.encodeComponent(
      'Halo Admin TERA PT Utama Telekomindo, saya dari $company membutuhkan bantuan Portal Klien.',
    );
    final uri = Uri.parse('https://wa.me/$whatsappNumberE164?text=$message');

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await Clipboard.setData(const ClipboardData(text: whatsappDisplay));
        if (rootNav.mounted) {
          ToastStore.showInfo(
            rootNav.context,
            'Nomor WhatsApp Admin ($whatsappDisplay) disalin ke clipboard.',
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: whatsappDisplay));
      if (rootNav.mounted) {
        ToastStore.showInfo(
          rootNav.context,
          'Nomor WhatsApp Admin ($whatsappDisplay) disalin ke clipboard.',
        );
      }
    }
  }

  Future<void> _copyText(
    BuildContext context, {
    required String value,
    required String successMessage,
  }) async {
    final rootNav = Navigator.of(context, rootNavigator: true);
    await Clipboard.setData(ClipboardData(text: value));
    if (rootNav.mounted) {
      ToastStore.showSuccess(rootNav.context, successMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final companyStore = context.watch<CompanyStore>();
    final bankAccounts = context.read<TeraRepository>().getOfficialBankAccounts();

    return BottomSheetFrame(
      title: 'Pusat Bantuan TERA',
      subtitle: 'Support resmi PT Utama Telekomindo',
      titleIcon: Icons.support_agent_rounded,
      contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Marta-style Navy-to-Blue Support Hero Banner
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[
                  Color(0xFF0B1C38),
                  Color(0xFF143C8A),
                  Color(0xFF1D63ED),
                ],
                stops: <double>[0.0, 0.55, 1.0],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: TeraShadows.primaryGlow,
            ),
            child: Stack(
              children: <Widget>[
                Positioned(
                  right: -16,
                  bottom: -20,
                  child: Icon(
                    Icons.support_agent_rounded,
                    size: 112,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: TeraRadius.pillBorder,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: Color(0xFF34D399),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Admin Online',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Flexible(
                            child: Text(
                              'Senin–Sabtu • 08.00–17.00',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFBFDBFE),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Ada yang bisa kami bantu?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Konsultasi sewa radio komunikasi, klaim SLA 1×24 jam, dan verifikasi faktur B2B.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.86),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Marta-style 2 highlight badges
          Row(
            children: const <Widget>[
              Expanded(
                child: _ServiceHighlightTile(
                  icon: Icons.bolt_rounded,
                  title: 'Respon Cepat',
                  subtitle: 'Estimasi < 15 menit',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _ServiceHighlightTile(
                  icon: Icons.verified_user_outlined,
                  title: 'Support Teknis',
                  subtitle: 'Garansi & SLA unit',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // WhatsApp Hotline Card
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: TeraColors.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TeraColors.border),
              boxShadow: TeraShadows.soft,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: TeraColors.success,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.chat_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'WhatsApp Hotline Admin',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: TeraColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            whatsappDisplay,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: TeraColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _copyText(
                        context,
                        value: whatsappDisplay,
                        successMessage: 'Nomor WhatsApp Admin disalin.',
                      ),
                      tooltip: 'Salin nomor WhatsApp',
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: TeraColors.actionBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ElevatedButton.icon(
                    onPressed: () => _openWhatsApp(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TeraColors.success,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 42),
                    ),
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 17,
                    ),
                    label: const Text('Chat WhatsApp Admin'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Email Keuangan Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              color: TeraColors.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: TeraColors.border),
              boxShadow: TeraShadows.soft,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: TeraColors.infoSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.mail_outline_rounded,
                    size: 20,
                    color: TeraColors.actionBlue,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Email Keuangan & Administrasi',
                        style: TextStyle(
                          fontSize: 12,
                          color: TeraColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        financeEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: TeraColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => _copyText(
                    context,
                    value: financeEmail,
                    successMessage: 'Email keuangan berhasil disalin.',
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: TeraColors.infoSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: TeraColors.actionBlue,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Salin',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: TeraColors.actionBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Official Bank Accounts — Golden Rule #2 Gate
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'REKENING RESMI PT UTAMA TELEKOMINDO',
                  style: TeraTextStyles.uppercaseCaption(),
                ),
              ),
              if (companyStore.canShowOfficialBankAccounts)
                const StatusPill(
                  label: 'B2B Verified',
                  variant: StatusPillVariant.info,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: 10),

          if (companyStore.canShowOfficialBankAccounts)
            Container(
              decoration: BoxDecoration(
                color: TeraColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: TeraColors.border),
                boxShadow: TeraShadows.soft,
              ),
              child: Column(
                children: <Widget>[
                  for (var i = 0; i < bankAccounts.length; i++) ...<Widget>[
                    _BankAccountRow(
                      account: bankAccounts[i],
                      onCopy: () => _copyText(
                        context,
                        value: bankAccounts[i].accountNumber,
                        successMessage:
                            'Nomor rekening ${bankAccounts[i].bankName} disalin ke clipboard.',
                      ),
                    ),
                    if (i < bankAccounts.length - 1)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                  ],
                ],
              ),
            )
          else if (!companyStore.isProfileComplete)
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: TeraColors.warningSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: TeraColors.warningDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rekening Terkunci (${companyStore.completedFieldCount}/4 Profil B2B)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: TeraColors.warningDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Lengkapi ${companyStore.missingProfileLabels.join(', ')} di halaman Profil untuk membuka nomor rekening resmi.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: TeraColors.warningDark,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: OutlinedButton(
                      onPressed: () {
                        final rootNav = Navigator.of(
                          context,
                          rootNavigator: true,
                        );
                        Navigator.of(context).pop();
                        rootNav.pushNamed(AppRoutes.profile);
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        backgroundColor: Colors.white,
                        foregroundColor: TeraColors.warningDark,
                        side: const BorderSide(color: TeraColors.warningBorder),
                      ),
                      child: const Text('Lengkapi Profil B2B'),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TeraColors.pageBackground,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: <Widget>[
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: TeraColors.textSecondary,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tidak ada tagihan aktif saat ini. Rekening Mandiri & BCA otomatis tampil saat ada tagihan berjalan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: TeraColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ServiceHighlightTile extends StatelessWidget {
  const _ServiceHighlightTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: TeraColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TeraColors.border),
        boxShadow: TeraShadows.soft,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: TeraColors.infoSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: TeraColors.actionBlue),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: TeraColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: TeraColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BankAccountRow extends StatelessWidget {
  const _BankAccountRow({required this.account, required this.onCopy});

  final BankAccountDto account;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: <Widget>[
          StatusPill(
            label: account.bankCode,
            variant: StatusPillVariant.info,
            compact: true,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              account.accountNumber,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TeraTextStyles.code(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: TeraColors.textPrimary,
              ),
            ),
          ),
          InkWell(
            onTap: onCopy,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: TeraColors.infoSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: TeraColors.actionBlue,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Salin',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: TeraColors.actionBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
