# 🛍️ Jastip Admin — Android Application

Aplikasi Administrasi & Operasional Bisnis Jasa Titip (Jastip) berbasis Android yang dibangun secara nyata menggunakan **Flutter** dan **Supabase**. Dirancang untuk tim internal operasional jastip agar dapat mencatat pesanan live secara cepat, mengelola perjalanan belanja harian, menggabungkan pesanan pelanggan antar hari, melakukan verifikasi packing fisik, serta mengirim rincian tagihan otomatis melalui integrasi WhatsApp.

---

## 📱 Ringkasan Fitur Aplikasi

### 🌟 Modul A — Dashboard Trip & Daily Session
- **Ringkasan Operasional**: Menampilkan jumlah trip aktif, total pesanan belanja, serta pesanan yang belum dibeli vs sudah dibeli.
- **Manajemen Trip**: Membuat trip baru, mengedit tujuan/tanggal, mengubah status (`active`, `packing`, `completed`), dan beralih trip sesi aktif dengan satu ketukan.
- **Sesi Belanja Harian**: Pengelompokan aktivitas belanja per hari (contoh: *Hari 1 — 1 Nov*, *Hari 2 — 2 Nov*), filter status barang (*Pending*, *Bought*, *Out of Stock*, *Packed*), dan quick status updater.

### ⚡ Modul B — Quick Order Entry (Live Session Hero Feature)
- **Direktori Pelanggan**: Dapat dibuka dari Quick Order maupun sesi belanja harian untuk mencari, menambah, mengedit, dan menghapus data pelanggan.
- **Isi dari Kontak HP**: Pilih kontak dengan izin baca kontak untuk mengisi nama dan nomor telepon; alamat pengiriman dapat dilengkapi di form. Daftar kontak hanya dibaca untuk pemilihan dan tidak diimpor seluruhnya.
- **Autocomplete Pencarian Pelanggan**: Pencarian cepat berdasarkan Nama atau Nomor WhatsApp (minimal 2 karakter dengan sistem debounce) tanpa reload berulang.
- **Quick Add Customer**: Pendaftaran pelanggan baru langsung dari form pencarian jika data belum terdaftar.
- **Upload Screenshot Barang**: Kamera, galeri foto, kompresi otomatis, dan upload ke bucket Supabase Storage (`order-screenshots`).
- **OCR dan Terjemahan**: Hasil OCR tetap menampilkan teks asli; teks Jepang diterjemahkan otomatis ke Bahasa Indonesia menggunakan ML Kit on-device. Model bahasa diunduh saat pertama kali dipakai, tanpa API key; admin dapat menyalin teks atau memilih terjemahan secara manual untuk Nama Barang.
- **Kategori Otomatis MobileNetV3**: Setelah foto barang dipilih, model TFLite mengusulkan kategori secara on-device. Kategori dapat dikoreksi sebelum disimpan, dan prediksi beserta pilihan manual disimpan pada pesanan. Jalankan migrasi `20261216000001_add_category_to_orders.sql` di Supabase sebelum memakai versi aplikasi ini.
- **Form Input Fleksibel**:
  - Nama barang
  - Kategori barang (saran otomatis, dapat dikoreksi)
  - Harga modal (manual tanpa rumus kaku)
  - Jastip / service fee (manual)
  - Pilihan cepat Chip Risiko: `Normal`, `Fragile`, `High Risk`, `Hard to Find`
  - Catatan pembelian (ukuran, warna, lokasi toko)
- **Anti Double-Submit**: Proteksi tombol simpan terhadap multi-tap berulang dan reset form otomatis untuk entri live berkelanjutan.

### 📦 Modul C — Konsolidasi & Packing Fisik Pelanggan
- **Daftar Konsolidasi Pelanggan**: Menggabungkan seluruh barang yang dipesan pelanggan dari seluruh hari belanja dalam satu trip.
- **Checklist Fisik Packing**: Checkbox interaktif dengan update real-time langsung ke tabel database `order_packing` & `orders`.
- **Input Berat Akhir**: Pencatatan berat timbangan paket akhir dalam kilogram (mendukung desimal e.g. `2,5 kg`).
- **Kalkulasi Tagihan Transparan**:
  $$\text{Subtotal Harga Modal} = \sum(\text{base\_price})$$
  $$\text{Subtotal Service Fee} = \sum(\text{service\_fee})$$
  $$\text{TOTAL TAGIHAN} = \text{Subtotal Modal} + \text{Subtotal Jastip}$$
- **Integrasi Tagihan WhatsApp**:
  - Tombol *"Kirim Tagihan WhatsApp"*
  - Format nomor internasional otomatis (`08xxx` $\rightarrow$ `628xxx`)
  - Format pesan rincian tagihan rapi dan bilingual
  - Membuka aplikasi WhatsApp via Android Intent / universal link `wa.me` dengan pesan siap dikirim oleh admin.

---

## 🎨 Design System & UI/UX

- **Primary Color**: `#5636C9` (Deep Royal Purple)
- **Primary Dark**: `#39218E` (Midnight Violet)
- **Secondary**: `#EEEAFE` (Lavender Tint)
- **Background**: `#F8F8FC` (Off-white Canvas)
- **Surface**: `#FFFFFF` (Pure White Card)
- **Success**: `#20B879` (Emerald Mint)
- **Warning**: `#F4A340` (Amber Gold)
- **Danger**: `#E94B59` (Crimson Rose)
- **Typography**: Inter Font Family
- **Formatting**: Format Rupiah Indonesia (`Rp 1.500.000`) & Tanggal Indonesia (`d MMMM yyyy`).

---

## 🗄️ Database Architecture (PostgreSQL / Supabase)

Database dirancang dengan relasi foreign key berintegritas, cascade delete, auto-trigger `updated_at`, dan Row Level Security (RLS).

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    CUSTOMERS ||--o{ PACKING_DETAILS : has
    TRIPS ||--o{ ORDERS : contains
    TRIPS ||--o{ PACKING_DETAILS : tracks
    PACKING_DETAILS ||--o{ ORDER_PACKING : records
    ORDERS ||--o{ ORDER_PACKING : checked_in

    CUSTOMERS {
        uuid id PK
        text name
        text phone_number UK
        text address
        text shipping_preference
        timestamptz created_at
        timestamptz updated_at
    }

    TRIPS {
        uuid id PK
        text trip_name
        text destination
        date start_date
        date end_date
        text status
        timestamptz created_at
        timestamptz updated_at
    }

    ORDERS {
        uuid id PK
        uuid trip_id FK
        uuid customer_id FK
        text item_name
        text category
        text screenshot_url
        numeric base_price
        numeric service_fee
        text risk_level
        text notes
        date live_date
        text status
        timestamptz created_at
        timestamptz updated_at
    }

    PACKING_DETAILS {
        uuid id PK
        uuid trip_id FK
        uuid customer_id FK
        numeric final_weight
        text packing_status
        timestamptz packed_at
        timestamptz updated_at
    }

    ORDER_PACKING {
        uuid id PK
        uuid order_id FK
        uuid packing_detail_id FK
        boolean is_packed
        timestamptz packed_at
    }
```

### Eksekusi SQL Migration & Seed Data
1. Buka Supabase Dashboard $\rightarrow$ **SQL Editor**.
2. Jalankan isi file migration:
   [`supabase/migrations/20261109000001_initial_schema.sql`](file:///c:/Users/Fauzan%20Wildany/flutter/jastip%2001/supabase/migrations/20261109000001_initial_schema.sql)
3. Jalankan data awal (seed):
   [`supabase/seed.sql`](file:///c:/Users/Fauzan%20Wildany/flutter/jastip%2001/supabase/seed.sql)

---

## ⚙️ Konfigurasi Environment (`.env`)

Salin file `.env.example` ke `assets/.env`:

```env
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
SUPABASE_STORAGE_BUCKET=order-screenshots
```

> [!NOTE]
> Aplikasi memerlukan URL proyek dan anon/publishable key Supabase yang valid agar data tersimpan permanen. Tanpa konfigurasi yang valid, aplikasi berjalan dalam mode demo *in-memory*; data yang dibuat di mode ini akan hilang saat aplikasi ditutup. Jangan gunakan service role key di aplikasi.

File `assets/.env` sudah didaftarkan sebagai aset Flutter agar ikut terbundel ke APK. Pastikan file tersebut berisi kredensial proyek Supabase Anda sebelum build; jangan memakai nilai contoh di atas.

### Membuat akun admin
Seed SQL hanya membuat data operasional dan tidak membuat akun login. Sebelum masuk, buat akun admin di Supabase Dashboard pada **Authentication → Users → Add user**. Gunakan email dan kata sandi akun tersebut di aplikasi. Jika konfirmasi email diaktifkan, konfirmasikan emailnya sebelum mencoba login.

Pelanggan yang memiliki riwayat pesanan tidak dapat dihapus dari direktori agar data pesanan historis tetap aman.

---

## 🚀 Panduan Menjalankan & Build Aplikasi

### 1. Menginstal Dependencies
```bash
flutter pub get
```

### 2. Menjalankan Mode Debug / Development
```bash
flutter run
```

### 3. Menjalankan Pengujian (Testing)
```bash
# Menjalankan Unit Tests (Kalkulasi Tagihan, Format WhatsApp, Format Telepon & Rupiah)
flutter test test/unit/billing_calculation_test.dart

# Menjalankan Widget Tests (Login, Quick Order Entry, Packing Checklist)
flutter test test/widget/
```

### 4. Build APK Release Android
```bash
flutter build apk --release
```
File APK output berada di: `build/app/outputs/flutter-apk/app-release.apk`.
Setelah mengubah `assets/.env`, build ulang APK dan pasang APK yang baru agar konfigurasi terbaru ikut digunakan.

---

## 📁 Struktur Folder Proyek (Clean & Modular Architecture)

```
lib/
├── main.dart
├── core/
│   ├── config/          # Konfigurasi Supabase & Environment
│   ├── constants/       # AppColors, AppTypography, AppDimensions
│   ├── theme/           # AppTheme Material 3
│   ├── router/          # GoRouter konfigurasi & RouteNames
│   ├── utils/           # CurrencyFormatter, DateFormatter, PhoneFormatter, RiskLevelHelper
│   ├── services/        # SupabaseService, StorageService, WhatsAppService, LocalStorageService
│   └── errors/          # AppException, Failure
├── shared/
│   ├── models/          # CustomerModel, TripModel, OrderModel, PackingDetailModel, BillingSummaryModel
│   └── widgets/         # AppButton, AppTextField, AppSearchField, StatusBadge, RiskBadge, Dialogs
└── features/
    ├── auth/            # AuthRepository, AuthController, LoginScreen
    ├── dashboard/       # DashboardRepository, DashboardController, DashboardScreen, StatCards
    ├── trips/           # TripRepository, TripController, CreateTripDialog
    ├── customers/       # CustomerRepository, CustomerController, CustomerAutocompleteWidget, AddCustomerDialog
    ├── orders/          # OrderRepository, OrderController, QuickOrderScreen, DailyOrderListScreen, OrderCard
    └── packing/         # PackingRepository, PackingController, PackingCustomerListScreen, PackingChecklistScreen
```
