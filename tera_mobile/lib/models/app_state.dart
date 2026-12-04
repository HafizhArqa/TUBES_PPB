import 'package:flutter/material.dart';

enum NotificationType { offer, invoice, sla }

class NotificationItem {
  final String id;
  final NotificationType type;
  final String badgeTitle;
  final String title;
  final String summary;
  final String timeAgo;
  final String docCode;
  final String actionLabel;
  bool isRead;

  // Detail fields for NotificationDetailScreen
  final Map<String, String> details;
  final String note;

  NotificationItem({
    required this.id,
    required this.type,
    required this.badgeTitle,
    required this.title,
    required this.summary,
    required this.timeAgo,
    required this.docCode,
    required this.actionLabel,
    required this.details,
    required this.note,
    this.isRead = false,
  });

  // Computed getter agar aman saat Hot Reload (tidak pernah null)
  String get dateGroup {
    final t = timeAgo.toLowerCase();
    if (t.contains('m lalu') ||
        t.contains('j lalu') ||
        t.contains('hari ini') ||
        t.contains('baru saja')) {
      return 'HARI INI';
    }
    if (t.contains('kemarin')) {
      return 'KEMARIN';
    }
    return 'MINGGU INI';
  }
}

class AppState extends ChangeNotifier {
  // Singleton instance agar state sinkron antara Beranda, Notifikasi, dan Profil
  static final AppState instance = AppState._internal();
  AppState._internal();

  // --- Data PIC ---
  String picName = 'Jack Karabiner';
  String username = 'jack.karabiner';
  String picEmail = 'jack.karabiner@karyanusantara.co.id';
  String picWhatsapp = '+62 812-9876-5432';

  // --- Data Perusahaan ---
  String companyName = 'PT Karya Nusantara Mandiri';
  String companyNpwp = '01.234.567.8-901.000';
  String companyAddress =
      'Gedung Cyber 2 Tower Lt. 14, Jl. H.R. Rasuna Said Blok X-5 Kav. 13, Jakarta Selatan 12950';
  String companyPhone = '(021) 5299-4400';

  // --- Badge & Keranjang ---
  int cartCount = 2;

  // --- Data Notifikasi ---
  final List<NotificationItem> notifications = [
    NotificationItem(
      id: 'notif-1',
      type: NotificationType.offer,
      badgeTitle: 'Penawaran Diperbarui',
      title: 'Penawaran Sewa TERA/KONT/202611/0002',
      summary:
          'Admin memperbarui penawaran TERA/KONT/202611/0002 dengan diskon sewa volume 10%.',
      timeAgo: '10m lalu',
      docCode: 'TERA/KONT/202611/0002',
      actionLabel: 'Lihat Detail',
      isRead: false,
      details: {
        'No. Penawaran': 'TERA/KONT/202611/0002',
        'Perangkat': '5x Radio HT Motorola CP1660 (UHF)',
        'Lokasi Site': 'Site Jakarta Selatan',
        'Durasi Sewa': '12 Bulan',
        'Diskon Volume': '10% (Korporasi)',
        'Total Penawaran': 'Rp 27.000.000',
      },
      note:
          'Harga sudah termasuk layanan perawatan berkala dan garansi unit pengganti 1x24 jam (SLA 99.6%).',
    ),
    NotificationItem(
      id: 'notif-2',
      type: NotificationType.invoice,
      badgeTitle: 'Tagihan Terdekat • H-3',
      title: 'Jatuh Tempo Invoice INV/202611/0014',
      summary: 'INV/202611/0014 jatuh tempo 30 Nov • Rp 2.137.500.',
      timeAgo: '2j lalu',
      docCode: 'INV/202611/0014',
      actionLabel: 'Bayar Sekarang',
      isRead: false,
      details: {
        'No. Invoice': 'INV/202611/0014',
        'Kontrak Terkait': 'TERA/KONT/202611/0002',
        'Periode Tagihan': 'November 2026 (Angsuran ke-4)',
        'Jatuh Tempo': '30 November 2026 (H-3)',
        'Subtotal + PPN 11%': 'Rp 2.137.500',
        'Status': 'Menunggu Pembayaran',
      },
      note:
          'Silakan lakukan konfirmasi pembayaran sebelum tanggal jatuh tempo agar layanan perangkat tetap aktif tanpa kendala.',
    ),
    NotificationItem(
      id: 'notif-3',
      type: NotificationType.sla,
      badgeTitle: 'Progres SLA-202611-004',
      title: 'Pengiriman Unit Pengganti ke Site Jakarta',
      summary:
          'Unit pengganti dikirim ke Site Jakarta via kurir instan untuk tiket SLA-202611-004.',
      timeAgo: 'Kemarin',
      docCode: 'SLA-202611-004',
      actionLabel: 'Pantau SLA',
      isRead: false,
      details: {
        'No. Tiket SLA': 'SLA-202611-004',
        'Unit Pengganti': '1x Radio HT Motorola CP1660 (Cadangan)',
        'Tujuan': 'Site Jakarta • Gedung Cyber 2 Lt. 14',
        'Metode Kirim': 'Kurir Instan TERA Express',
        'PIC Penerima': 'Jack Karabiner',
        'Estimasi Tiba': 'Hari ini, 14.30 WIB',
      },
      note:
          'Teknisi kami telah melakukan kalibrasi frekuensi UHF sesuai channel eksisting perusahaan Anda sebelum pengiriman.',
    ),
    NotificationItem(
      id: 'notif-4',
      type: NotificationType.offer,
      badgeTitle: 'Pengajuan RFQ Diterima',
      title: 'Pengajuan Repeater TERA/RFQ/202611/0004',
      summary:
          'Pengajuan sewa 2x Repeater Hytera RD988S UHF untuk Site Bekasi sedang menunggu review Anda.',
      timeAgo: '3 hari lalu',
      docCode: 'TERA/RFQ/202611/0004',
      actionLabel: 'Lihat Detail',
      isRead: true,
      details: {
        'No. Pengajuan': 'TERA/RFQ/202611/0004',
        'Perangkat': '2x Repeater Hytera RD988S 50W Tier II',
        'Lokasi Site': 'Site Bekasi',
        'Durasi Sewa': '24 Bulan',
        'Total Penawaran': 'Rp 44.400.000',
      },
      note:
          'Silakan tinjau rincian penawaran repeater dan konfirmasi agar jadwal instalasi teknisi dapat segera diatur.',
    ),
    NotificationItem(
      id: 'notif-5',
      type: NotificationType.invoice,
      badgeTitle: 'Pembayaran Terverifikasi',
      title: 'Pelunasan Invoice INV/202610/0009',
      summary:
          'Pembayaran tagihan periode Oktober 2026 sebesar Rp 2.137.500 telah diverifikasi oleh tim finance.',
      timeAgo: '5 hari lalu',
      docCode: 'INV/202610/0009',
      actionLabel: 'Lihat Detail',
      isRead: true,
      details: {
        'No. Invoice': 'INV/202610/0009',
        'Kontrak Terkait': 'TERA/KONT/202611/0002',
        'Periode Tagihan': 'Oktober 2026 (Angsuran ke-3)',
        'Subtotal + PPN 11%': 'Rp 2.137.500',
        'Status': 'Lunas & Terverifikasi',
      },
      note:
          'Terima kasih atas pembayaran tepat waktu. Faktur pajak elektronik dapat diminta melalui Pusat Bantuan.',
    ),
  ];

  int get unreadNotificationCount =>
      notifications.where((n) => !n.isRead).length;

  String get initials {
    final parts = picName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'JK';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  void updatePicInfo({
    required String name,
    required String newUsername,
    required String email,
    required String whatsapp,
  }) {
    picName = name;
    username = newUsername;
    picEmail = email;
    picWhatsapp = whatsapp;
    notifyListeners();
  }

  void updateCompanyInfo({
    required String name,
    required String npwp,
    required String address,
    required String phone,
  }) {
    companyName = name;
    companyNpwp = npwp;
    companyAddress = address;
    companyPhone = phone;
    notifyListeners();
  }

  void markNotificationAsRead(String id) {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index != -1 && !notifications[index].isRead) {
      notifications[index].isRead = true;
      notifyListeners();
    }
  }

  void markAllNotificationsAsRead() {
    for (final item in notifications) {
      item.isRead = true;
    }
    notifyListeners();
  }

  void addToCart() {
    cartCount++;
    notifyListeners();
  }
}
