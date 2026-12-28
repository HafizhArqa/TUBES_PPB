# Panduan Push GitHub per Fitur — Kelompok 7 (`TUBES_PPB`)

## 0. Persiapan Awal (Sebelum Ekstrak ZIP)

```bash
git clone https://github.com/HafizhArqa/TUBES_PPB.git
cd TUBES_PPB
```

---

## 1. Steven (`steven`) — Modul 1: Auth, Onboarding, OTP & Widget Test

```bash
git fetch origin
git checkout steven
git pull origin main
```

*(Ekstrak / timpa file dari ZIP ke folder project, lalu jalankan perintah di bawah)*

```bash
git add tera_mobile/lib/features/auth/
git add tera_mobile/lib/core/state/auth_store.dart
git add tera_mobile/lib/core/state/toast_store.dart
git add tera_mobile/test/widget_test.dart
git commit -m "feat(auth): update modul 1 login navy, auth flow, toast & widget test"
git push -u origin steven
```

---

## 2. Marta (`marta`) — Modul 2: Beranda, Profil B2B, Layanan & Design System

```bash
git fetch origin
git checkout marta
git pull origin main
```

*(Ekstrak / timpa file dari ZIP ke folder project, lalu jalankan perintah di bawah)*

```bash
git add tera_mobile/lib/constants/app_colors.dart
git add tera_mobile/lib/models/app_state.dart
git add tera_mobile/lib/screens/home_screen.dart
git add tera_mobile/lib/screens/profile_screen.dart
git add tera_mobile/lib/screens/edit_pic_screen.dart
git add tera_mobile/lib/screens/edit_company_screen.dart
git add tera_mobile/lib/screens/security_password_screen.dart
git add tera_mobile/lib/screens/notification_screen.dart
git add tera_mobile/lib/screens/help_center_screen.dart
git add tera_mobile/lib/widgets/tera_brand_header.dart
git add tera_mobile/lib/widgets/app_dialogs.dart
git add tera_mobile/lib/widgets/flash_toast.dart
git commit -m "feat(home): update modul 2 beranda, profil b2b, layanan & design system"
git push -u origin marta
```

---

## 3. Hafizh (`hafizh`) — Modul 3: Katalog Unit, Keranjang B2B, Supabase & Docs

```bash
git fetch origin
git checkout hafizh
git pull origin main
```

*(Ekstrak / timpa file dari ZIP ke folder project, lalu jalankan perintah di bawah)*

```bash
git add tera_mobile/lib/screens/unit_catalog_screen.dart
git add tera_mobile/lib/screens/unit_detail_screen.dart
git add tera_mobile/lib/screens/cart_screen.dart
git add tera_mobile/lib/models/unit_model.dart
git add tera_mobile/lib/models/catalog_cart_state.dart
git add tera_mobile/lib/models/cart_models.dart
git add tera_mobile/lib/widgets/catalog_device_illustrations.dart
git add tera_mobile/lib/widgets/catalog_filter_sheet.dart
git add tera_mobile/lib/widgets/quick_add_unit_sheet.dart
git add tera_mobile/lib/widgets/submission_success_sheet.dart
git add tera_mobile/lib/core/config/supabase_config.dart
git add tera_mobile/lib/core/api/tera_repository.dart
git add tera_mobile/lib/core/api/supabase_tera_repository.dart
git add tera_mobile/lib/core/api/mock_tera_repository.dart
git add tera_mobile/lib/core/state/tera_sync_service.dart
git add tera_mobile/pubspec.yaml
git add tera_mobile/pubspec.lock
git add tera_mobile/linux/flutter/
git add tera_mobile/macos/Flutter/GeneratedPluginRegistrant.swift
git add tera_mobile/windows/flutter/
git add README.md
git add README_PUSH_GITHUB.md
git add tera_mobile/README.md
git add tera_mobile/STRUKTURISASI_PEMBAGIAN_TUGAS_CLIENT_TERA.md
git commit -m "feat(catalog): update modul 3 katalog, keranjang b2b, supabase & docs"
git push -u origin hafizh
```

---

## 4. Zakaria (`zakaria`) — Modul 4: Angsuran, Kontrak, SLA & App Shell

```bash
git fetch origin
git checkout zakaria
git pull origin main
```

*(Ekstrak / timpa file dari ZIP ke folder project, lalu jalankan perintah di bawah)*

```bash
git add tera_mobile/lib/features/billing_contracts_sla/
git add tera_mobile/lib/main.dart
git add tera_mobile/lib/core/router/app_router.dart
git add tera_mobile/lib/core/theme/tera_theme.dart
git add tera_mobile/lib/shared/
git commit -m "feat(billing): update modul 4 angsuran, kontrak, sla & curved navbar"
git push -u origin zakaria
```

---

## 5. Merge Semua Branch ke `main` (Koordinator)

```bash
git checkout main
git pull origin main
git merge origin/steven
git merge origin/marta
git merge origin/hafizh
git merge origin/zakaria
git push origin main
```
