# TERA Mobile — Client Portal PT Utama Telekomindo

Aplikasi mobile **Portal Klien B2B TERA** berbasis **Flutter** untuk layanan penyewaan dan pengadaan perangkat komunikasi radio & jaringan enterprise (*Handy Talky, Radio Base/Rig, Repeater, Microwave Link, Radio HF SSB, & Power System*) milik **PT Utama Telekomindo**.

Aplikasi ini dirancang **eksklusif untuk Pelanggan (Klien B2B)** dan terhubung langsung ke backend **Supabase (`FlutterTest101`)** yang sama dengan portal web admin **TUBES_PPWEB (React)** sehingga seluruh katalog unit, pengajuan sewa/beli lepas, kontrak, tagihan angsuran, bukti transfer, dan tiket SLA tersinkronisasi secara *real-time*.

---

## Identitas Kelompok 7

| No | Nama Anggota | NIM | Branch Git | Peran & Fokus Modul | Bobot |
| :---: | :--- | :---: | :---: | :--- | :---: |
| **1** | **Steven Taufik Fajar** | `103122400068` | `steven` | **Modul 1 — Autentikasi, Onboarding & Keamanan Sesi** | 25% |
| **2** | **Marta Safitri** | `103122400047` | `marta` | **Modul 2 — Beranda, Profil B2B, Notifikasi & Pusat Bantuan** | 25% |
| **3** | **Hafizh Arqamilandri Wakhyudi** | `103122400044` | `hafizh` | **Modul 3 — Katalog Unit, Keranjang B2B & Integrasi Backend Supabase** | 25% |
| **4** | **Zakaria** | `103122400042` | `zakaria` | **Modul 4 — Angsuran, Riwayat Kontrak, Detail 5-Step & Layanan SLA** | 25% |

---

## Arsitektur Sistem (Single Source of Truth)

```text
Web Admin & Portal Web (TUBES_PPWEB — React) ──┐
                                               ├──► Supabase (FlutterTest101)
Mobile Client Portal (tera_mobile — Flutter) ──┘    • Auth (JWT, OTP, Reset Password)
                                                    • PostgreSQL + RLS + Trigger Bisnis
                                                    • RPC (verify_mobile_client_access,
                                                           check_b2b_duplicates,
                                                           check_transfer_ref_exists)
                                                    • Storage (tera-files, tera-unit-images)
                                                    • Edge Function (tera-account-admin)
```

---

## Pembagian Tugas Terbaru & Merata (Per Anggota)

### 1. Steven Taufik Fajar (`103122400068`) — Modul 1: Autentikasi, Onboarding & Keamanan Sesi
- **Cakupan Halaman (6 Layar + 7 Widget Auth):**
  - `SplashScreen` (animasi brand & pemulihan sesi otomatis)
  - `LoginScreen` (login email & sandi, toggle visibilitas sandi, *Ingat Saya*)
  - `RegisterScreen` (pendaftaran akun PIC + PT/CV + nomor WhatsApp + persetujuan S&K)
  - `ForgotPasswordScreen` (permintaan reset kata sandi via email)
  - `VerifyOtpScreen` (input OTP 6 digit + timer hitung mundur 10 menit + kirim ulang OTP)
  - `ResetPasswordScreen` (form kata sandi baru + indikator kekuatan sandi)
- **Komponen & State:** `lib/features/auth/widgets/*`, `lib/features/auth/models/auth_models.dart`, `lib/core/state/auth_store.dart`.
- **Integrasi Backend & Pengujian:**
  - Integrasi **Supabase Auth** (`signInWithPassword`, `signUp`, `verifyOTP`, `resend`, `resetPasswordForEmail`, `updateUser`, `signOut`).
  - Penegakan akses khusus klien mobile melalui RPC `verify_mobile_client_access()` (akun Admin otomatis diblokir di mobile).
  - Pengujian widget test alur Splash, Login, Register → OTP, dan Forgot → Reset Password.

### 2. Marta Safitri (`103122400047`) — Modul 2: Beranda, Profil B2B, Notifikasi & Pusat Bantuan
- **Cakupan Halaman (7 Layar + Design System Mobile Clean Look):**
  - `HomeScreen` (header profil & lonceng, pencarian & filter perangkat, kartu KPI 4 tab *swipeable*, banner promo carousel, daftar perangkat siap sewa, kartu kontrak & pengajuan terkini, *pull-to-refresh*)
  - `ProfileScreen` (ringkasan identitas PIC & indikator progress kelengkapan profil B2B 4/4)
  - `EditPicScreen` (pembaruan nama PIC, username, email, dan nomor WhatsApp)
  - `EditCompanyScreen` (tampilan & edit nama PT/CV, NPWP, alamat kantor/site, telepon kantor)
  - `SecurityPasswordScreen` (ubah kata sandi akun secara aman)
  - `NotificationScreen` & `NotificationDetailScreen` (filter Semua/Belum Dibaca, pengelompokan waktu, rincian notifikasi & tandai sudah dibaca)
  - `HelpCenterScreen` (kontak WhatsApp CS, Email resmi, dan informasi bantuan operasional)
- **Komponen & State:** `lib/constants/app_colors.dart`, `lib/models/app_state.dart`, `lib/widgets/app_dialogs.dart`, `lib/widgets/device_illustrations.dart`.
- **Integrasi Backend:**
  - Sinkronisasi tabel `public.profiles`, `public.pelanggan` (termasuk cek duplikat NPWP/perusahaan via RPC `check_b2b_duplicates`), status baca notifikasi `proyek_penawaran`, pembaruan password, serta logout sesi.

### 3. Hafizh Arqamilandri Wakhyudi (`103122400044`) — Modul 3: Katalog Unit, Keranjang B2B & Integrasi Backend Supabase
- **Cakupan Halaman (3 Layar + 4 Sheet/Widget Katalog & Checkout):**
  - `UnitCatalogScreen` (pencarian real-time, chip kategori, filter & pengurutan multi-kriteria, banner keranjang aktif, grid 2 kolom kartu pure putih dengan foto studio anti-crop, *pull-to-refresh*)
  - `UnitDetailScreen` (galeri foto studio asli, stok & SLA badge, qty stepper, simulasi estimasi sewa 6–36 bulan, copy kode SKU)
  - `CartScreen` (daftar perangkat dengan kontrol `- qty +` & hapus sejajar horizontal, toggle **Kontrak Sewa vs Beli Lepas**, durasi 6–60 bulan & skema bayar, kartu read-only Perusahaan Mitra otomatis dari akun, validasi kelengkapan profil B2B 4/4, preview pesan WhatsApp Admin, *pinned bottom checkout dock*)
  - `QuickAddUnitBottomSheet`, `CatalogFilterBottomSheet`, `SubmissionSuccessBottomSheet`, `TeraBrandHeader`, `UnitStudioArtwork`
- **Integrasi Backend & Infrastruktur:**
  - Konfigurasi klien Supabase (`lib/core/config/supabase_config.dart`), implementasi `SupabaseTeraRepository` (`lib/core/api/supabase_tera_repository.dart`), dan sinkronisasi lintas modul `TeraSyncService` (`lib/core/state/tera_sync_service.dart`).
  - Sinkronisasi katalog live dari `public.units` (+ dukungan URL bucket `tera-unit-images`) serta submit pengajuan B2B langsung ke `rental_requests`, `rental_request_items`, `proyek_penawaran`, `proyek_instalasi`, dan `activity_logs`.
  - Pengelolaan `CatalogCartState`, integrasi merge branch utama, dan widget test alur Katalog & Keranjang.

### 4. Zakaria (`103122400042`) — Modul 4: Angsuran, Riwayat Kontrak, Detail 5-Step & Layanan SLA
- **Cakupan Halaman (3 Layar Utama + 2 Sheet Transaksi + Shared App Shell):**
  - `InstallmentsScreen` + `PaymentConfirmSheet` (KPI tagihan *swipeable*, strip Rekening Resmi Mandiri & BCA copyable saat profil B2B lengkap, filter status invoice, generator kode `TRF-YYYYMMDD-XXXX` + cek duplikat RPC `check_transfer_ref_exists`, upload bukti bayar JPG/PNG/PDF maks. 5 MB)
  - `HistorySlaScreen` + `SlaClaimSheet` (KPI riwayat, filter status kontrak, kartu performa & potongan penalti SLA, standar 4 level prioritas `sla_policies`, laporan gangguan & klaim garansi tukar unit 1×24 jam khusus kontrak Aktif, konfirmasi selesai & rating 1–5 bintang)
  - `ContractDetailScreen` (5-step lifecycle stepper `Masuk → Tawar → Kontrak → Instalasi → Aktif`, rincian biaya & penalti SLA, persetujuan penawaran, upload dokumen proyek, riwayat addendum, perpanjangan kontrak, dan log aktivitas)
- **Fondasi Navigasi, State & Shared Overlays:**
  - `MainNavigationShell` (5 tab Bottom Navigation + live badge), `AppRouter`, `TeraTheme`, `TeraRepository`, `api_models.dart`, `CompanyStore` (isolasi & switcher Multi-PT), `BadgeStore`, dan komponen `lib/shared/*` (`RootTopAppBar`, `DetailTopAppBar`, `AccountSheet`, `NotificationSheet`, `HelpSheet`, `LogoutDialog`, `StatusPill`, `SwipeSummaryCard`).
- **Integrasi Backend & Pengujian:**
  - Sinkronisasi `kontrak_sewa`, `kontrak_addendum`, `proyek_dokumen`, `pembayaran_invoice`, `pembayaran_detail`, `sla_policies`, `sla_tickets`, `sla_logs`, serta upload berkas ke private Storage bucket **`tera-files`**.
  - Widget test integrasi 5-tab shell, Angsuran, Riwayat & SLA, Detail Kontrak, dan Upload Dokumen.

---

## Struktur Direktori Utama (`lib/`)

```text
lib/
├── main.dart                         # Inisialisasi Supabase, MultiProvider & 5-Tab MainNavigationShell
├── constants/                        # Token warna Mobile Clean Look (app_colors.dart)
├── core/
│   ├── api/                          # TeraRepository, SupabaseTeraRepository, MockTeraRepository, DTO
│   ├── config/                       # Konfigurasi proyek Supabase (supabase_config.dart)
│   ├── router/                       # Routing & deep-link terpusat (app_router.dart)
│   ├── state/                        # AuthStore, CompanyStore, BadgeStore, ToastStore, TeraSyncService
│   ├── theme/                        # TeraTheme, TeraColors, TeraRadius, TeraTextStyles
│   └── utils/                        # Formatter Rupiah, tanggal ID, generator kode TRF
├── features/
│   ├── auth/                         # Modul 1 (Steven): Splash, Login, Register, Forgot, OTP, Reset
│   └── billing_contracts_sla/        # Modul 4 (Zakaria): Angsuran, Riwayat & SLA, Detail Kontrak
├── models/                           # AppState (Modul 2), CatalogCartState & UnitModel (Modul 3)
├── screens/                          # Modul 2 (Marta) & Modul 3 (Hafizh)
├── shared/                           # Komponen & overlay bersama (TopAppBar, Sheets, StatusPill)
└── widgets/                          # Widget UI modular (Header, Filter, Quick Add, Artwork, Toast)
```

---

## Panduan Menjalankan & Pengujian

### 1. Instalasi Dependensi
```powershell
cd tera_mobile
flutter pub get
```

### 2. Menjalankan Aplikasi
```powershell
# Menjalankan di Google Chrome (Web)
flutter run -d chrome

# Atau di Emulator / Perangkat Android
flutter run
```

*(Opsional)* Override kredensial Supabase lewat `--dart-define`:
```powershell
flutter run -d chrome --dart-define=SUPABASE_URL=https://ooijlsvbjttpudvmlult.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>
```

### 3. Analisis Statis & Pengujian Otomatis
```powershell
dart analyze
flutter test
```
Seluruh pengujian (`test/widget_test.dart`) berjalan menggunakan `MockTeraRepository` secara offline sehingga cepat dan deterministik, sementara aplikasi utama (`main.dart`) langsung terhubung ke backend live **Supabase `FlutterTest101`**.
