 # Strukturisasi Pembagian Tugas & Peta Relasi Fitur — Mobile Client Portal TERA (13 Halaman)

> **Catatan Penting:** Dokumen ini menjadi **panduan konteks bersama (Single Source of Truth)** bagi seluruh anggota tim yang mengerjakan **13 halaman Mobile Client Portal TERA — PT Utama Telekomindo** dari hasil desain Google Stitch. Seluruh pembagian modul, nama rute, shared state, kontrak data, dan relasi antar-fitur diselaraskan langsung dengan 4 klaster warna desain Stitch dan backend Laravel `TERA-research`.

---

## 1. Peta Besar 13 Halaman Stitch ke 4 Modul Tim

Hasil 13 halaman Stitch dibagi menjadi **4 Modul Fitur (4 Anggota / Squad)** sesuai 4 klaster warna pada kanvas Stitch:

| Modul & Warna Klaster | Penanggung Jawab (Role) | Jumlah Layar | Cakupan Halaman Stitch | Peran Strategis dalam Sistem |
| :--- | :--- | :---: | :--- | :--- |
| **Modul 1 — Biru** | **Dev 1: Auth & Onboarding** | **5 Layar** | 1. Splash Screen<br>2. Daftar Akun Klien Baru<br>3. Lupa Kata Sandi<br>4. Verifikasi Kode OTP (6-Digit)<br>5. Masuk ke Portal Klien *(+ Form Reset Password)* | Gerbang masuk, validasi akun & OTP, penyedia sesi login (`AuthSession`). |
| **Modul 2 — Merah** | **Dev 2: Core Shell, Beranda, Profil & Overlays** *(Lead UI)* | **3 Layar** *(+ App Shell)* | 6. Home / Dashboard Pelanggan<br>7. Profil Akun & NPWP<br>8. Komponen Overlay & Sheet Global (5 Komponen) | **Pemilik fondasi bersama** (Theme, Top App Bar, 5-Tab Bottom Nav, Toast, Notifikasi, Switcher PT, & Validasi Kelengkapan Profil B2B). |
| **Modul 3 — Hijau** | **Dev 3: Katalog Unit & Pengajuan Sewa** | **2 Layar** *(+ Sheet Detail)* | 9. Daftar Unit / Katalog Perangkat<br>10. Keranjang Sewa & Formulir Pengajuan | Corong pemesanan (Order Funnel): pencarian perangkat, keranjang, kalkulasi estimasi sewa/beli lepas, & submit pengajuan kontrak. |
| **Modul 4 — Kuning** | **Dev 4: Angsuran, Riwayat, Kontrak & SLA** | **3 Layar** *(+ 2 Sheet Utama)* | 11. Tracking Angsuran + Sheet Konfirmasi Bayar<br>12. Riwayat & SLA + Sheet Klaim Garansi SLA<br>13. Detail Tracking Kontrak (5-Step) | Siklus pasca-pengajuan (*Post-Order Lifecycle*): tracking kontrak, dokumen penawaran, addendum, pembayaran angsuran, & penalti/klaim SLA. |

### Referensi Visual 4 Klaster Stitch

#### Klaster 1 (Biru) — Modul Auth & Onboarding (5 Halaman)
![Klaster Biru — Modul 1: Auth & Onboarding](./assets/stitch/klaster-1-biru-auth.jpg)

#### Klaster 2 (Merah) — Modul Core Shell, Beranda, Profil & Global Overlays (3 Halaman)
![Klaster Merah — Modul 2: Home, Profil NPWP & Global Overlays](./assets/stitch/klaster-2-merah-home-profil.jpg)

#### Klaster 3 (Hijau) — Modul Daftar Unit & Keranjang Sewa (2 Halaman)
![Klaster Hijau — Modul 3: Daftar Unit & Keranjang Sewa](./assets/stitch/klaster-3-hijau-katalog-keranjang.jpg)

#### Klaster 4 (Kuning) — Modul Angsuran, Riwayat & SLA, Detail Kontrak (3 Halaman)
![Klaster Kuning — Modul 4: Angsuran, Riwayat & SLA, Detail Kontrak](./assets/stitch/klaster-4-kuning-angsuran-riwayat-sla.jpg)

---

## 2. Diagram Alur & Relasi Antar-Modul (Konteks End-to-End)

Agar setiap anggota memahami dari mana user datang dan ke mana user dilempar setelah melakukan aksi, berikut peta relasi navigasi seluruh 13 halaman:

```mermaid
flowchart TD
    subgraph M1["MODUL 1 — BIRU (Auth & Onboarding)"]
        S1["1. Splash Screen"]
        S5["5. Masuk ke Portal Klien"]
        S2["2. Daftar Akun Baru"]
        S3["3. Lupa Kata Sandi"]
        S4["4. Verifikasi OTP 6-Digit"]
        S4B["4b. Atur Kata Sandi Baru"]
        S1 -->|"Belum Login"| S5
        S5 -->|"Daftar Akun"| S2
        S2 -->|"Kirim OTP Register"| S4
        S5 -->|"Lupa Sandi"| S3
        S3 -->|"Kirim OTP Reset"| S4
        S4 -->|"Mode Reset Sandi"| S4B --> S5
    end

    subgraph M2["MODUL 2 — MERAH (Core Shell, Beranda, Profil & Overlays)"]
        S6["6. Beranda / Dashboard"]
        S7["7. Profil Akun & NPWP"]
        S8["8. Global Overlays (Bell, Account, WA, Logout, Toast)"]
        S6 <-->|"Tap Avatar / Bell"| S8
        S8 -->|"Profil Akun & NPWP"| S7
    end

    subgraph M3["MODUL 3 — HIJAU (Katalog & Keranjang)"]
        S9["9. Daftar Unit / Katalog"]
        S10["10. Keranjang & Form Pengajuan"]
        S9 -->|"Tambah / Sewa"| S10
    end

    subgraph M4["MODUL 4 — KUNING (Angsuran, Riwayat, Kontrak & SLA)"]
        S11["11. Angsuran + Sheet Bayar"]
        S12["12. Riwayat & SLA + Sheet Klaim SLA"]
        S13["13. Detail Tracking Kontrak (5-Step)"]
        S12 -->|"Tap Kartu Kontrak"| S13
        S13 -->|"Bayar Tagihan Proyek"| S11
        S13 -->|"Lapor Gangguan Kontrak"| S12
    end

    S1 -->|"Sesi Valid"| S6
    S5 -->|"Login Sukses"| S6
    S4 -->|"OTP Register Valid"| S6
    S8 -->|"Konfirmasi Logout"| S5

    S6 -->|"Jelajahi Katalog / Kartu Unit"| S9
    S6 -->|"Tombol Keranjang"| S10
    S6 -->|"Tap Kontrak Terkini / Perpanjang"| S13

    S10 -->|"Profil/NPWP Belum Lengkap"| S7
    S10 -->|"Submit Pengajuan Sukses"| S13

    S8 -->|"Notif Penawaran Baru"| S13
    S8 -->|"Notif Tagihan H-3 / Bayar"| S11
    S8 -->|"Notif Progres Tiket SLA"| S12
```

### Aturan Emas Relasi Bisnis (Wajib Diketahui Semua Anggota)

1. **Isolasi Multi-PT (`activePelanggan`)**: Satu akun user bisa memiliki lebih dari satu entitas perusahaan (`pelanggan`). Saat user mengganti perusahaan aktif di **Account Sheet (Modul 2)**, seluruh data KPI di **Beranda (Modul 2)**, default PT di **Keranjang (Modul 3)**, serta daftar faktur/kontrak/SLA di **Modul 4** **otomatis terfilter** mengikuti `activePelanggan.id_pelanggan`.
2. **Gerbang Kelengkapan Profil B2B (4 Field Wajib)**: `nama_perusahaan`, `npwp`, `telepon`, dan `alamat` di **Modul 2 (Profil)** adalah syarat wajib untuk:
   - Mengirim pengajuan sewa di **Modul 3 (Keranjang)** — jika belum lengkap, tampilkan peringatan dan arahkan ke `/profile?from=cart`.
   - Menampilkan **Rekening Resmi Mandiri/BCA** di **Modul 4 (Angsuran)** & **Pusat Bantuan (Modul 2)** — hanya tampil jika profil lengkap dan ada tagihan aktif.
3. **Dampak SLA ke Harga Kontrak & Tagihan**: Tiket klaim SLA yang melanggar target di **Modul 4 (Riwayat/SLA)** secara otomatis menghasilkan persentase **Potongan Penalti SLA (`-1%`, `-2%`, `-5%`, `-10%`)** yang memotong `Sewa Efektif/Bulan` di **Detail Kontrak (Screen 13)** dan nominal tagihan di **Angsuran (Screen 11)**.
4. **Klaim SLA Terkunci pada Kontrak Aktif**: Tombol `"Laporkan Gangguan / Klaim SLA"` hanya aktif untuk kontrak dengan status `Aktif` (tidak muncul untuk pengajuan yang masih menunggu persetujuan Admin).

---

## 3. Kontrak Shared State Global & Data Model (Wajib Sama di Semua Modul)

Sebelum mulai coding masing-masing fitur, keempat anggota **WAJIB menyepakati 4 Global Store / State dan skema field** berikut agar tidak ada perbedaan nama variabel:

### A. 4 Global State Bersama (Dikelola di `core/state/`)

| Nama Store / State | Pemilik Inisialisasi | Field Utama | Modul yang Membaca | Modul yang Mengubah |
| :--- | :--- | :--- | :--- | :--- |
| **`authStore`** | Modul 1 (Biru) | `isAuthenticated`, `token`, `user: { id_user, nama, username, email, role }` | Semua Modul (1–4) | Modul 1 (Login/Register), Modul 2 (Update PIC / Logout) |
| **`companyStore`** | Modul 2 (Merah) | `activePelanggan: { id_pelanggan, nama_perusahaan, npwp, pic_nama, telepon, alamat }`, `companies[]`, `missingProfileFields[]`, `isProfileComplete` | Modul 2, 3, 4 | Modul 2 (Edit Profil, Switch Perusahaan), Modul 3 (Daftar PT Baru saat checkout) |
| **`badgeStore`** | Modul 2 (Merah) | `cartCount`, `unpaidInvoiceCount`, `unreadNotifCount` | Modul 2 (App Bar & Bottom Nav) | Modul 3 (`cartCount`), Modul 4 (`unpaidInvoiceCount`, `unreadNotifCount`) |
| **`toastStore`** | Modul 2 (Merah) | `showSuccess(msg)`, `showError(msg)`, `showInfo(msg)` | Semua Modul (1–4) | Semua Modul (1–4) |

### B. Peta Relasi Entitas Database TERA (`TERA-research`)

Seluruh nama kolom/properti DTO harus mengacu pada skema database TERA yang sudah dinormalisasi:

```mermaid
erDiagram
    USERS ||--o{ PELANGGAN : "memiliki (id_user)"
    PELANGGAN ||--o{ RENTAL_REQUEST : "mengajukan (id_pelanggan)"
    RENTAL_REQUEST ||--|{ RENTAL_REQUEST_ITEMS : "berisi"
    UNIT ||--o{ RENTAL_REQUEST_ITEMS : "dipilih"
    RENTAL_REQUEST ||--o| PROYEK_PENAWARAN : "memiliki penawaran"
    RENTAL_REQUEST ||--o| KONTRAK_SEWA : "menjadi kontrak"
    KONTRAK_SEWA ||--o{ KONTRAK_ADDENDUM : "memiliki addendum"
    KONTRAK_SEWA ||--o{ PEMBAYARAN_INVOICE : "menghasilkan tagihan"
    PEMBAYARAN_INVOICE ||--o{ PEMBAYARAN_DETAIL : "bukti transfer (TRF)"
    KONTRAK_SEWA ||--o{ SLA_TICKETS : "klaim gangguan / SLA"
    SLA_POLICIES ||--o{ SLA_TICKETS : "aturan respon & penalti"
```

---

## 4. Kontrak Routing & Deep-Link Antar-Modul

Semua modul wajib menggunakan nama route/path dan query parameter yang seragam berikut:

| Route Path | Nama Route | Pemilik | Parameter / Query yang Didukung | Dipanggil Oleh |
| :--- | :--- | :--- | :--- | :--- |
| `/splash` | `splash` | Modul 1 | — | Entry point aplikasi |
| `/login` | `login` | Modul 1 | `?expired=true` | Splash, Logout Dialog (M2), Reset Password |
| `/register` | `register` | Modul 1 | — | Login |
| `/forgot-password` | `forgotPassword` | Modul 1 | — | Login |
| `/verify-otp` | `verifyOtp` | Modul 1 | `?mode=register\|reset&email=...` | Register, Forgot Password |
| `/reset-password` | `resetPassword` | Modul 1 | `?token=...&email=...` | Verify OTP (mode reset) |
| `/home` | `home` | Modul 2 | — | Login, Bottom Nav Tab 1 |
| `/profile` | `profile` | Modul 2 | `?from=cart\|dashboard` | Account Sheet (M2), Banner Profil Belum Lengkap (M2/M3) |
| `/units` | `units` | Modul 3 | `?category=...&search=...&unitId=...` | Bottom Nav Tab 2, Hero & Kartu Unit di Beranda (M2) |
| `/cart` | `cart` | Modul 3 | — | Bottom Nav Tab 3, Banner Keranjang di Beranda/Katalog |
| `/installments` | `installments` | Modul 4 | `?status=unpaid\|verify\|paid&payInvoiceId=...` | Bottom Nav Tab 4, Notif Tagihan (M2), Detail Kontrak (M4) |
| `/history` | `history` | Modul 4 | `?status=aktif\|pengajuan\|selesai&section=sla&openSlaModal=true` | Bottom Nav Tab 5, Notif SLA (M2), KPI Beranda (M2) |
| `/contracts/:id` | `contractDetail` | Modul 4 | `:id` (`id_request`), `?action=extend\|addendum\|sla` | Kontrak Terkini di Beranda (M2), Submit Keranjang (M3), Riwayat (M4), Notif Penawaran (M2) |

---

## 5. Rincian Tugas Mendalam Per Modul (4 Anggota)

### Modul 1 — Klaster BIRU: Autentikasi & Onboarding (5 Layar)

- **Layar Stitch yang Dikerjakan**:
  1. `Splash Screen` (Animasi inisialisasi koneksi & pengecekan sesi token).
  2. `Daftar Akun Klien Baru` (Form PIC, PT/CV, Email, WA, Password, Konfirmasi, S&K).
  3. `Lupa Kata Sandi` (`Forgot Credentials` — input email/username).
  4. `Verifikasi Kode OTP` (6 kotak digit auto-focus/paste, countdown `10:00`, kirim ulang OTP, ubah email).
  5. `Masuk ke Portal Klien` (Login email/username, password dengan 1 tombol mata, ingat saya).
  6. **Tambahan Kecil Wajib**: Layar/Form `Atur Kata Sandi Baru` (lanjutan dari Verify OTP saat alur Lupa Kata Sandi berhasil).
- **Endpoint Backend TERA (`routes/auth.php`)**:
  - `POST /login` (rate limit 10/menit)
  - `POST /register`, `POST /register/verify-otp`, `POST /register/resend-otp`
  - `POST /forgot-password`, `POST /verify-otp`, `POST /verify-otp/resend`, `POST /reset-password`
- **Relasi ke Modul Lain**:
  - **Keluar -> Modul 2**: Setelah login / OTP register sukses, wajib mengisi `authStore` & memicu fetch awal `companyStore` + `badgeStore`, lalu replace route ke `/home`.
  - **Masuk <- Modul 2**: Menerima redirect dari `LogoutConfirmationDialog` (Modul 2) ke `/login` setelah sesi dibersihkan.
- **Catatan Sinkronisasi Penting dari Screenshot Stitch**:
  - Di desain Stitch Screen 2 (`Daftar Akun Klien Baru`), ada input **Nama Perusahaan (PT/CV)** dan **Nomor WhatsApp PIC**. Pastikan koordinasi dengan Backend agar saat `POST /register`, kedua field ini otomatis membuat baris awal pada tabel `pelanggan` (status NPWP/alamat masih kosong) sehingga halaman Profil di Modul 2 otomatis sudah terisi nama PT & nomor WA-nya.

---

### Modul 2 — Klaster MERAH: Core App Shell, Beranda, Profil & Global Overlays (3 Layar + Fondasi)

> **Catatan Lead UI:** Anggota 2 bertindak sebagai *Foundation Owner*. Di hari pertama (Phase 0), Anggota 2 merilis `Design Tokens`, `TopAppBar`, `BottomNavBar`, dan `FloatingToast` lebih dulu ke branch `develop` agar Anggota 1, 3, dan 4 langsung memakai komponen yang 100% identik.

- **Fondasi Bersama (Shared Components) yang Dibuat**:
  - `TeraTheme`: warna solid tanpa gradien (`#00174B`, `#2563eb`, `#1d4ed8`, `#f8fafc`, `#ffffff`, `#e2e8f0`), radius seragam `14px` (kartu) / `20px` (bottom sheet) / `10px` (input), font `Inter` + tabular angka Rupiah.
  - `RootTopAppBar` (`#00174B`, Logo TERA putih + subtitle `Portal Klien / PT Utama Telekomindo`, tombol Lonceng + badge `unreadNotifCount`, Avatar inisial `JK`).
  - `DetailTopAppBar` (`#00174B`, tombol Back, judul/subjudul dinamis, tombol aksi kanan).
  - `ClientBottomNavBar` (5 tab tetap: `Beranda`, `Unit`, `Keranjang` + badge `cartCount`, `Angsuran` + badge `unpaidInvoiceCount`, `Riwayat`).
  - Komponen reusable dasar: `KpiCard`, `StatusPill`, `UnitStudioCard` (anti-crop `object-fit: contain` latar putih), `BottomSheetContainer` (dengan drag handle).
- **Layar Stitch yang Dikerjakan**:
  1. `Home / Dashboard Pelanggan`: Welcome Hero biru solid + tombol `Jelajahi Katalog` & `Keranjang`, 2×2 KPI Grid, Highlight Banner Carousel 4 slide, Horizontal Carousel `Perangkat Siap Sewa`, Stacked Cards `Kontrak & Pengajuan Terkini`, Corporate Footer Strip (`Bekasi`, `Peta Kantor`, `WhatsApp CS`).
  2. `Profil Akun & NPWP`: Card ringkasan avatar + progress kelengkapan B2B 4/4 (`Nama PT`, `NPWP`, `WhatsApp`, `Alamat Kantor`), Form `Informasi Akun & PIC`, Form `Profil Perusahaan & NPWP`, Form `Keamanan & Kata Sandi` (1 tombol mata per input), dan `Hapus Akun Permanen`.
  3. `Komponen Overlay & Sheet Global` (5 komponen):
     - `NotificationBellBottomSheet` (Penawaran Diperbarui, Tagihan Terdekat H-3, Progres SLA)
     - `AccountQuickMenuBottomSheet` (Profil, Switcher PT, Bantuan WA, Keluar)
     - `PusatBantuanBottomSheet` (WA `0813-8154-1032`, Email `teraapp6@gmail.com`, Rekening Mandiri & BCA copyable)
     - `LogoutConfirmationDialog`
     - `FloatingFlashToast` (sukses/error, flat putih tanpa badge dobel)
- **Endpoint Backend TERA (`routes/web.php`)**:
  - `GET /pelanggan/dashboard`, `POST /pelanggan/switch-perusahaan`
  - `GET /profile`, `PATCH /profile`, `PUT /password`, `DELETE /profile`, `POST /logout`
- **Relasi ke Modul Lain**:
  - **Keluar -> Modul 3**: Klik `Jelajahi Katalog` / `Lihat Semua` / `Keranjang` / kartu `Perangkat Siap Sewa` melempar navigasi ke `/units` atau `/cart`.
  - **Keluar -> Modul 4**: Klik kartu `Kontrak Terkini`, tombol `Perpanjang`, atau item di `NotificationBellBottomSheet` langsung deep-link ke `/contracts/:id`, `/installments`, atau `/history?section=sla`.
  - **Keluar -> Modul 1**: Konfirmasi logout di `LogoutConfirmationDialog` membersihkan sesi dan navigasi ke `/login`.

---

### Modul 3 — Klaster HIJAU: Katalog Unit, Keranjang & Pengajuan Sewa (2 Layar + Sheet Detail)

- **Layar Stitch yang Dikerjakan**:
  1. `Daftar Unit / Katalog Perangkat`: Search bar, tombol Filter/Sort Sheet, horizontal Category Pills (`Semua`, `Handy Talky`, `Radio Rig`, `Repeater`, `Antena`), Active Cart Info Strip, 2-column Anti-Crop Unit Cards (foto studio putih penuh tanpa terpotong, pill stok, tombol icon `Keranjang` & tombol `Sewa`), ditambah `UnitDetailBottomSheet` saat kartu produk ditekan (juga dipakai dari Beranda).
  2. `Keranjang Sewa & Formulir Pengajuan`: Header + tombol `+ Tambah Unit` (Quick-Add Sheet), daftar kartu perangkat terpilih dengan qty stepper & tombol hapus, Toggle `Kontrak Sewa` vs `Beli Lepas`, dropdown `Durasi Sewa` (6–60 bln) & `Skema Bayar`, Read-Only Info Card `Biaya Pemasangan Awal (OTC) • Ditentukan Admin`, dropdown `Perusahaan Mitra`, input `Lokasi Site Pemasangan`, `Catatan Teknis`, Accordion `Preview Pesan WhatsApp Admin`, dan `Sticky Bottom Checkout Bar`.
- **Endpoint Backend TERA (`routes/web.php`)**:
  - `GET /pelanggan/unit` (filter `search`, `kategori`, `stok`, `sort`)
  - `GET /pelanggan/keranjang`, `POST /pelanggan/keranjang/tambah/{id}`, `POST /pelanggan/keranjang/update/{id}`, `DELETE /pelanggan/keranjang/hapus/{id}`, `DELETE /pelanggan/keranjang/kosongkan`
  - `POST /pelanggan/permintaan` (submit pengajuan sewa / beli lepas)
- **Relasi ke Modul Lain**:
  - **Masuk <- Modul 2**: Membaca `companyStore.isProfileComplete` sebelum mengizinkan submit pengajuan (jika belum lengkap, munculkan banner/dialog arahkan ke `/profile?from=cart`). Memakai `RootTopAppBar`, `ClientBottomNavBar`, `UnitStudioCard`, dan `toastStore` milik Modul 2.
  - **Keluar -> Modul 2**: Setiap kali tambah/ubah/hapus isi keranjang, **wajib update `badgeStore.cartCount`** agar angka badge merah di Bottom Nav langsung sinkron.
  - **Keluar -> Modul 4**: Setelah `POST /pelanggan/permintaan` sukses, kosongkan keranjang (`cartCount = 0`), tampilkan toast sukses, dan arahkan user langsung ke **`/contracts/:id_request` (Detail Kontrak — Modul 4)** (atau tawarkan tombol buka WhatsApp konfirmasi).
- **Perbaikan UI Penting dari Screenshot Stitch (Klaster Hijau)**:
  - Pada screenshot Stitch Screen 10 (`Keranjang Sewa`), kotak `Estimasi Total Rp 71.400.000 | Kirim Pengajuan` terlihat melayang di tengah-tengah form (menutupi kartu info OTC). Saat implementasi kode, pastikan komponen tersebut **di-pin (`position: fixed / sticky`) persis di bagian bawah layar tepat di atas Bottom Navigation Bar**, dengan padding bawah form yang cukup agar seluruh field tetap bisa di-scroll rapi.

---

### Modul 4 — Klaster KUNING: Angsuran, Riwayat, Detail Kontrak & Layanan SLA (3 Layar + 2 Sheet Utama)

- **Layar Stitch yang Dikerjakan**:
  1. `Angsuran & Tagihan` + `Bottom Sheet Konfirmasi Pembayaran`: 2×2 KPI tagihan, Strip Rekening Resmi Mandiri & BCA (copy-to-clipboard + toast), Search & 4 Filter Pills (`Semua`, `Belum Lunas`, `Verifikasi`, `Lunas`), Stacked Invoice Cards (menampilkan potongan SLA bila ada), dan Bottom Sheet Konfirmasi Pembayaran (`Tanggal Transfer`, `Nominal`, `Nama Pengirim`, `Bank Pengirim`, auto-kode `TRF-YYYYMMDD-XXXX` + tombol refresh kode, upload file JPG/PNG/PDF maks 5MB).
  2. `Riwayat & Layanan SLA` + `Bottom Sheet Laporkan Gangguan / Klaim SLA`: 2×2 KPI riwayat, Filter Pills (`Semua`, `Aktif`, `Pengajuan`, `Selesai`, `Dibatalkan`), Stacked Contract Cards (dengan pill `SLA 95.0%`, harga coret, dan pill `Potongan SLA -5%`), Seksi `Standar Jaminan & Performa SLA` (4 kartu aturan prioritas `Kritis/Tinggi/Normal/Rendah` + daftar tiket SLA + modal/sheet Konfirmasi & Rating 1–5 bintang), serta Bottom Sheet scrollable `Laporkan Gangguan / Klaim SLA` (termasuk toggle `Ajukan Klaim Garansi Tukar Unit 1×24 Jam`).
  3. `Detail Tracking Kontrak / Proyek`: `DetailTopAppBar` + tombol WA, 5-Step Progress Stepper (`Masuk -> Tawar -> Kontrak -> Instalasi -> Aktif`), Card `Daftar Perangkat & Rincian Biaya` (Tarif Dasar, Potongan SLA, Sewa Efektif, OTC, Total Kontrak), Card `Penawaran & Dokumen Kontrak` (download PDF privat + tombol Setujui Penawaran bila tahap penawaran), Card `Performa & Jaminan SLA Kontrak`, Card `Tagihan Angsuran Proyek` (shortcut bayar), Card `Riwayat Addendum`, Card `Log Aktivitas Proyek`, serta Sticky Bottom Bar `Perpanjang Sewa` & `Ajukan Addendum` (beserta bottom sheet form keduanya).
- **Endpoint Backend TERA (`routes/web.php`)**:
  - Angsuran: `GET /pelanggan/angsuran`, `POST /pelanggan/angsuran/{id}/bayar`
  - Riwayat & Kontrak: `GET /pelanggan/riwayat`, `GET /pelanggan/permintaan/{id}`, `POST /pelanggan/permintaan/{id}/setujui-penawaran`, `POST /pelanggan/permintaan/{id}/perpanjang`, `POST /pelanggan/permintaan/{id}/ajukan-addendum`
  - SLA: `GET /pelanggan/sla`, `POST /pelanggan/sla`, `POST /pelanggan/sla/{id}/konfirmasi`
  - Dokumen Privat: `GET /files/{type}/{id}/{field?}` (untuk unduh PDF penawaran, addendum, bukti pembayaran, dokumen kontrak secara aman)
- **Relasi ke Modul Lain**:
  - **Masuk <- Modul 2**: Membaca `companyStore.activePelanggan` & `isProfileComplete` (untuk mengatur tampil/tidaknya strip Rekening Resmi). Memakai `RootTopAppBar`, `DetailTopAppBar`, `ClientBottomNavBar`, `KpiCard`, dan `toastStore`. Menerima deep-link dari Notifikasi Lonceng & Kartu Kontrak Terkini di Beranda.
  - **Masuk <- Modul 3**: Menerima user yang baru saja selesai mengajukan kontrak dari Keranjang langsung ke `/contracts/:id`.
  - **Keluar -> Modul 2**: Setelah mengirim bukti transfer atau menyelesaikan rating SLA, **wajib memperbarui `badgeStore.unpaidInvoiceCount` & `unreadNotifCount`** agar badge di Top App Bar & Bottom Nav selalu akurat.

---

## 6. Struktur Folder Proyek & Aturan Git (Anti-Konflik)

Gunakan arsitektur **Feature-First** (berlaku sama baik untuk Flutter, React Native, maupun Mobile Web/Vue/React) agar 4 anggota tidak pernah mengedit file yang sama:

```text
src/
├── core/                         # [SHARED - Dikunci bersama di Phase 0]
│   ├── theme/                    # Color palette flat (#00174B, #2563eb, 14px radius), typography
│   ├── api/                      # HTTP client, auth interceptor, base URL
│   ├── router/                   # Definisi seluruh route path (bagian 4)
│   ├── state/                    # authStore, companyStore, badgeStore, toastStore
│   └── utils/                    # Format Rupiah, format tanggal ID, generator kode TRF-...
│
├── shared/                       # [PEMILIK: Dev 2 - Merah]
│   ├── widgets/                  # RootTopAppBar, DetailTopAppBar, ClientBottomNavBar
│   ├── components/               # KpiCard, StatusPill, UnitStudioCard, BottomSheetFrame
│   └── overlays/                 # NotificationSheet, AccountSheet, HelpSheet, LogoutDialog, FlashToast
│
└── features/
    ├── auth/                     # [PEMILIK: Dev 1 - Biru]  -> Screen 1, 2, 3, 4, 4b, 5
    ├── home_profile/             # [PEMILIK: Dev 2 - Merah] -> Screen 6, 7
    ├── catalog_cart/             # [PEMILIK: Dev 3 - Hijau] -> Screen 9, 10 (+ UnitDetailSheet)
    └── billing_contracts_sla/    # [PEMILIK: Dev 4 - Kuning]-> Screen 11, 12, 13 (+ Bayar/SLA/Addendum Sheets)
```

### Aturan Branching Git

- `main`: Branch produksi/demo siap presentasi.
- `develop`: Branch integrasi utama.
- Branch per fitur:
  - `feat/core-foundation` *(Dev 2 — wajib di-merge ke `develop` pertama kali)*
  - `feat/auth-onboarding` *(Dev 1 — Biru)*
  - `feat/home-profile-overlays` *(Dev 2 — Merah)*
  - `feat/catalog-cart` *(Dev 3 — Hijau)*
  - `feat/billing-contracts-sla` *(Dev 4 — Kuning)*
- **Larangan Anti-Konflik**: Dev 1, 3, dan 4 **tidak boleh memodifikasi** folder `shared/` tanpa Pull Request / koordinasi dengan Dev 2. Jika butuh variasi komponen (misal varian baru `StatusPill`), ajukan di grup tim lalu tambahkan di `shared/`.

---

## 7. Urutan Pengerjaan (Sprint Timeline) & Integrasi

Agar tidak saling menunggu terlalu lama, jalankan dalam **4 Fase Singkat**:

1. **Fase 0 — Fondasi Bersama (Hari 1–2, dipimpin Dev 2)**:
   - Setup project, `core/theme`, `core/router` (dengan halaman placeholder kosong untuk semua 13 rute), `core/state` (mock data awal tersedia agar semua modul bisa jalan paralel), `RootTopAppBar`, `DetailTopAppBar`, `ClientBottomNavBar`, dan `FloatingFlashToast`.
   - Merge `feat/core-foundation` ke `develop` -> Semua anggota `git pull origin develop`.
2. **Fase 1 — Pembangunan UI + Mock Data Paralel (Hari 3–6, Semua 4 Dev Jalan Bersamaan)**:
   - Dev 1 kerjakan 5 layar Auth (+ Reset Password) dengan validasi form lokal.
   - Dev 2 kerjakan Beranda, Profil & NPWP, serta 5 Global Overlays.
   - Dev 3 kerjakan Katalog Anti-Crop, Unit Detail Sheet, dan Keranjang + Sticky Checkout Bar.
   - Dev 4 kerjakan Angsuran + Sheet Bayar, Riwayat + SLA + Sheet Klaim SLA, dan Detail Kontrak 5-Step.
3. **Fase 2 — Integrasi API / Backend Laravel TERA & Sinkronisasi Global State (Hari 7–9)**:
   - Ganti mock data dengan endpoint backend `TERA-research` asli.
   - Sambungkan pembaruan badge real-time (`cartCount`, `unpaidInvoiceCount`, `unreadNotifCount`) & switcher perusahaan (`activePelanggan`).
4. **Fase 3 — Pengujian Alur End-to-End Gabungan (Hari 10)**:
   - Uji 1 siklus penuh dari awal hingga akhir (lihat checklist di bawah).

### Checklist Pengujian Integrasi (Definition of Done Gabungan)

- [ ] **Alur 1 (M1 -> M2)**: Register akun baru -> verifikasi 6 digit OTP -> otomatis masuk Beranda dengan data kosong yang bersih (tidak bocor data PT lain).
- [ ] **Alur 2 (M2 <-> M3)**: Tambah unit dari Katalog -> badge merah `Keranjang` di Bottom Nav langsung bertambah -> coba Checkout saat NPWP kosong -> diarahkan ke Profil (M2) -> lengkapi 4 field B2B -> kembali ke Keranjang -> submit pengajuan sukses.
- [ ] **Alur 3 (M3 -> M4)**: Submit pengajuan di Keranjang -> otomatis diarahkan ke Detail Kontrak (M4) pada Step 1 (`Masuk`), keranjang kembali kosong (`0`).
- [ ] **Alur 4 (M4 -> M2)**: Kontrak aktif -> ajukan Klaim SLA di Riwayat/Detail Kontrak -> potongan penalti SLA muncul di Detail Kontrak & Angsuran -> unggah bukti transfer dengan kode `TRF-...` -> badge `Angsuran` & `Notifikasi Lonceng` ter-update otomatis.
- [ ] **Alur 5 (M2 -> M1)**: Tap avatar `JK` -> `Keluar Sistem` -> konfirmasi dialog -> token/session bersih -> kembali ke halaman `Masuk ke Portal Klien`.
