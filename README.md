# TERA Mobile — Sistem Informasi Penyewaan Perangkat Telekomunikasi

**PT Utama Telekomindo — Mobile Client Portal (Khusus Pelanggan B2B)**  
**Mata Kuliah:** Pemrograman Perangkat Bergerak (PPB) — **Kelompok 7**

Aplikasi mobile **Flutter** (`tera_mobile/`) yang dirancang khusus bagi Pelanggan B2B PT Utama Telekomindo untuk menelusuri katalog perangkat radio & jaringan enterprise, menyusun keranjang pengajuan sewa/beli lepas, memantau progres kontrak 5 tahap, mengonfirmasi pembayaran angsuran, serta mengajukan dan memantau tiket layanan SLA langsung dari smartphone.

Aplikasi ini berbagi **1 backend terpusat (Single Source of Truth)** menggunakan **NestJS REST API + Prisma ORM + Neon PostgreSQL + Gmail SMTP OTP 6-Digit** bersama portal web admin **TUBES_PPWEB (React)** (dengan dukungan mode fallback Supabase) sehingga seluruh transaksi mobile dan web selalu sinkron secara *real-time*.

---

## Anggota Kelompok 7 & Pembagian Tugas Merata

| No | Nama Anggota | NIM | Branch | Modul & Tanggung Jawab Utama | Bobot |
| :---: | :--- | :---: | :---: | :--- | :---: |
| **1** | **Steven Taufik Fajar** | `103122400068` | `steven` | **Modul 1 — Autentikasi & Onboarding:** Splash, Login, Register PIC/PT, Lupa Sandi, Verifikasi OTP 6-Digit Gmail, Reset Password, desain full-bleed Navy TERA, `AuthStore`, `ToastStore`, serta unit/widget test Auth. | 25% |
| **2** | **Marta Safitri** | `103122400047` | `marta` | **Modul 2 — Beranda, Profil B2B & Layanan:** Beranda/Dashboard (KPI 4 tab, promo, katalog ringkas, kontrak terkini), Profil & progress kelengkapan B2B 4/4, Edit PIC, Edit Perusahaan & NPWP, Keamanan Kata Sandi, Notifikasi + Detail, Pusat Bantuan, & standarisasi Tipografi 3-Tier. | 25% |
| **3** | **Hafizh Arqamilandri Wakhyudi** | `103122400044` | `hafizh` | **Modul 3 — Katalog Unit, Keranjang B2B & Integrasi Backend:** Daftar Unit (pencarian, kategori, filter/sort, kartu pure putih + foto studio), Detail Perangkat + simulasi sewa, Keranjang Sewa & Beli Lepas (read-only PT dari profil, guard B2B, preview WA), `ApiConfig`, `NestJsTeraRepository`, `SupabaseTeraRepository`, `TeraSyncService`, & integrasi merge. | 25% |
| **4** | **Zakaria** | `103122400042` | `zakaria` | **Modul 4 — Angsuran, Kontrak, SLA & App Shell:** Tracking Angsuran + Sheet Konfirmasi Bayar (`TRF-...`, upload multipart bukti bayar), Riwayat & Klaim Garansi SLA 1×24 jam + rating, Detail Tracking Kontrak 5-Step (setujui penawaran, upload dokumen, addendum, perpanjangan), `TeraCurvedBottomNavBar`, `MainNavigationShell` 5-tab, `AppRouter`, `CompanyStore` (Multi-PT), & shared overlays. | 25% |

---

## Fitur Utama (Versi Terbaru)

- **Autentikasi & Keamanan Sesi (Supabase Auth):** Login, registrasi akun mitra B2B, verifikasi OTP 6 digit, reset kata sandi, dan pembatasan akses khusus pelanggan via RPC `verify_mobile_client_access()`.
- **Beranda & Profil B2B Terverifikasi:** Ringkasan KPI layanan, kelengkapan 4 field wajib B2B (*Nama Perusahaan, NPWP, Telepon/WhatsApp, Alamat*), switcher Multi-PT, notifikasi real-time, dan pusat bantuan.
- **Katalog Perangkat & Pengajuan Mandiri:** Eksplorasi perangkat live dari tabel `units` dengan foto studio anti-crop, filter multi-kriteria, simulasi sewa, serta keranjang pengajuan **Kontrak Sewa** (6–60 bulan) maupun **Beli Lepas** dengan preview pesan WhatsApp Admin.
- **Tracking Kontrak 5-Step & Upload Dokumen:** Pemantauan status `Masuk → Tawar → Kontrak → Instalasi → Aktif`, persetujuan penawaran, pengajuan perpanjangan/addendum, dan unggah dokumen (PDF/JPG/PNG maks. 5 MB) ke private bucket `tera-files`.
- **Angsuran & Layanan Garansi SLA:** Daftar tagihan dengan potongan penalti SLA otomatis, konfirmasi transfer dengan kode `TRF-...` unik, pelaporan gangguan & klaim tukar unit 1×24 jam khusus kontrak Aktif, serta evaluasi rating 1–5 bintang.

---

## Cara Menjalankan Proyek

```powershell
cd tera_mobile
flutter pub get
flutter run -d chrome
```

Untuk dokumentasi teknis lengkap, lihat [tera_mobile/README.md](./tera_mobile/README.md) dan [tera_mobile/STRUKTURISASI_PEMBAGIAN_TUGAS_CLIENT_TERA.md](./tera_mobile/STRUKTURISASI_PEMBAGIAN_TUGAS_CLIENT_TERA.md).
