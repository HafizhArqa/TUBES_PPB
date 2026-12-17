import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/app_colors.dart';
import '../core/state/company_store.dart';
import '../models/app_state.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/tera_brand_header.dart';
import 'edit_pic_screen.dart';
import 'edit_company_screen.dart';
import 'security_password_screen.dart';
import 'help_center_screen.dart';

// Halaman profil akun
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _showChecklistDetail = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        CompanyStore? companyStore;
        try {
          companyStore = context.watch<CompanyStore>();
        } catch (_) {
          companyStore = null;
        }
        final hasCompanyName = state.companyName.trim().isNotEmpty;
        final hasNpwp = state.companyNpwp.trim().isNotEmpty;
        final hasPhone = state.picWhatsapp.trim().isNotEmpty ||
            state.companyPhone.trim().isNotEmpty;
        final hasAddress = state.companyAddress.trim().isNotEmpty;
        final completedCount = companyStore?.activePelanggan != null
            ? companyStore!.completedFieldCount
            : (hasCompanyName ? 1 : 0) +
                (hasNpwp ? 1 : 0) +
                (hasPhone ? 1 : 0) +
                (hasAddress ? 1 : 0);
        final isComplete = completedCount >= 4;
        final progressValue = (completedCount / 4.0).clamp(0.0, 1.0);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: TeraBrandHeader.headerColor,
            body: Column(
              children: [
                TeraSubPageHeader(
                  title: 'Profil Akun',
                  subtitle: state.companyName.isNotEmpty
                      ? state.companyName
                      : 'Portal Klien TERA',
                ),
                Expanded(
                  child: TeraCurvedContentSheet(
                    backgroundColor: AppColors.scaffoldBg,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Card identitas akun & progress kelengkapan profil
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppColors.cardShadow,
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    // Avatar inisial flat solid-blue (selaras dengan Dashboard)
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          width: 54,
                                          height: 54,
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryBlue,
                                            borderRadius:
                                                BorderRadius.circular(18),
                                          ),
                                          child: Center(
                                            child: Text(
                                              state.initials,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 18,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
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
                                              color: AppColors.greenSuccess,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.picName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: AppFontSize.title,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  state.picEmail,
                                  style: const TextStyle(
                                    fontSize: AppFontSize.description,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),
                      const Divider(height: 1, color: AppColors.divider),
                      const SizedBox(height: 12),

                      // Bar progress kelengkapan data (bisa diklik buat lihat detail)
                      InkWell(
                        onTap: () {
                          setState(() {
                            _showChecklistDetail = !_showChecklistDetail;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Kelengkapan Profil B2B',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: AppFontSize.subtitle,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      isComplete
                                          ? '4/4 Lengkap'
                                          : '$completedCount/4 Belum Lengkap',
                                      style: TextStyle(
                                        fontSize: AppFontSize.description,
                                        fontWeight: FontWeight.bold,
                                        color: isComplete
                                            ? AppColors.greenDark
                                            : AppColors.amberDark,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      _showChecklistDetail
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: progressValue,
                                minHeight: 5,
                                backgroundColor: AppColors.scaffoldBg,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isComplete
                                      ? AppColors.greenSuccess
                                      : AppColors.amberWarning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (_showChecklistDetail) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildStatusPill(
                              hasCompanyName
                                  ? 'Nama PT Terverifikasi'
                                  : 'Nama PT Belum Diisi',
                              verified: hasCompanyName,
                            ),
                            _buildStatusPill(
                              hasNpwp ? 'NPWP Tersimpan' : 'NPWP Belum Diisi',
                              verified: hasNpwp,
                            ),
                            _buildStatusPill(
                              hasPhone
                                  ? 'WhatsApp Aktif'
                                  : 'WhatsApp Belum Diisi',
                              verified: hasPhone,
                            ),
                            _buildStatusPill(
                              hasAddress
                                  ? 'Alamat Kantor Site'
                                  : 'Alamat Belum Diisi',
                              verified: hasAddress,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Menu pengaturan akun & perusahaan
                _buildSectionLabel('AKUN & PERUSAHAAN'),
                _buildMenuGroup([
                  _buildMenuItem(
                    icon: Icons.person_outline_rounded,
                    iconColor: AppColors.primaryBlue,
                    iconBg: AppColors.primaryBlueSoft,
                    title: 'Informasi Akun & PIC',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditPicScreen(),
                        ),
                      );
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.apartment_rounded,
                    iconColor: AppColors.primaryBlue,
                    iconBg: AppColors.primaryBlueSoft,
                    title: 'Profil Perusahaan & NPWP',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditCompanyScreen(),
                        ),
                      );
                    },
                  ),
                ]),

                const SizedBox(height: 18),

                // Menu keamanan & bantuan
                _buildSectionLabel('KEAMANAN & LAYANAN'),
                _buildMenuGroup([
                  _buildMenuItem(
                    icon: Icons.shield_outlined,
                    iconColor: AppColors.primaryBlue,
                    iconBg: AppColors.primaryBlueSoft,
                    title: 'Keamanan & Kata Sandi',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SecurityPasswordScreen(),
                        ),
                      );
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.headset_mic_outlined,
                    iconColor: AppColors.primaryBlue,
                    iconBg: AppColors.primaryBlueSoft,
                    title: 'Pusat Bantuan TERA',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HelpCenterScreen(),
                        ),
                      );
                    },
                  ),
                ]),

                const SizedBox(height: 20),

                // Tombol keluar akun (pure white + border tipis + shadow halus + icon/teks merah)
                Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextButton.icon(
                    onPressed: () => LogoutConfirmDialog.show(context),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.redDanger,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 19),
                    label: const Text(
                      'Keluar dari Portal Klien',
                      style: TextStyle(
                        fontSize: AppFontSize.subtitle,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 22),
                Center(
                  child: Text(
                    'TERA Client Portal • PT Utama Telekomindo v1.0',
                    style: TextStyle(
                      fontSize: AppFontSize.description,
                      color: AppColors.textMuted.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusPill(String label, {required bool verified}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            size: 13,
            color: verified ? AppColors.greenDark : const Color(0xFFD97706),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: verified ? AppColors.greenDark : const Color(0xFFD97706),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: AppFontSize.description,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildMenuGroup(List<Widget> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          return Column(
            children: [
              items[i],
              if (i < items.length - 1)
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Color(0xFFD4DCE8),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    String? badgeText,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: AppFontSize.subtitle,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.greenSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.greenDark,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: AppFontSize.description,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }
}
