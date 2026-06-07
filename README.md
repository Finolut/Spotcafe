# ☕ SpotCafe — Cafe Map Directory Surabaya

Aplikasi Flutter untuk menemukan cafe di Surabaya dengan peta realtime, GPS, dan navigasi langsung.

**Stack:** Flutter · Supabase · OpenStreetMap (flutter_map) · Geolocator

---

## Struktur File

```
spotcafe/
├── pubspec.yaml                  ← package dependencies
├── .env.example                  ← template konfigurasi Supabase
├── supabase/
│   └── migration.sql             ← SQL: buat tabel + seed 25 cafe
└── lib/
    ├── main.dart                 ← entry point app + init Supabase
    ├── models/
    │   ├── cafe.dart             ← model data cafe
    │   └── category.dart        ← model kategori
    ├── services/
    │   └── cafe_service.dart    ← komunikasi Supabase, GPS, routing
    ├── screens/
    │   ├── home_screen.dart     ← list cafe + search + filter
    │   ├── map_screen.dart      ← peta OSM + marker cafe
    │   └── detail_screen.dart  ← detail + tombol rute
    └── widgets/
        └── cafe_card.dart       ← card item di list
```

---

## Langkah Setup (urut dari atas ke bawah)

### Langkah 1 — Buat Project Supabase

1. Buka https://supabase.com → **New Project**
2. Nama project: `spotcafe`, pilih region terdekat (Singapore)
3. Tunggu project selesai dibuat (~2 menit)

### Langkah 2 — Jalankan SQL Migration

1. Di Supabase Dashboard → **SQL Editor**
2. Buka file `supabase/migration.sql`
3. Copy semua isinya → paste di SQL Editor → klik **Run**
4. Cek di **Table Editor** — tabel `cafes` dan `categories` sudah ada dengan 25 data cafe

### Langkah 3 — Ambil Supabase Credentials

1. Supabase Dashboard → **Settings** → **API**
2. Copy **Project URL** → paste ke `main.dart` di `supabaseUrl`
3. Copy **anon public** key → paste ke `main.dart` di `supabaseAnonKey`

```dart
// lib/main.dart — ganti dua nilai ini
const supabaseUrl     = 'https://XXXXXXXXXXXXXXXXXXXX.supabase.co';
const supabaseAnonKey = 'eyJ...';
```

### Langkah 4 — Setup Flutter Project

```bash
# Di terminal VS Code (folder spotcafe)
flutter create . --project-name spotcafe
flutter pub get
```

### Langkah 5 — Tambah Permission Android

Buka `android/app/src/main/AndroidManifest.xml`, tambahkan sebelum `<application>`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
```

### Langkah 6 — Copy File ke Project Flutter

Copy semua file dari folder `lib/` ke folder `lib/` project Flutter yang baru dibuat.

### Langkah 7 — Jalankan

```bash
flutter run
```

---

## Test Checklist (sesuai requirement PDF)

- [ ] `GET /cafes` — buka Supabase Table Editor, data 25 cafe ada
- [ ] Aplikasi bisa load list cafe dari Supabase
- [ ] Marker semua cafe muncul di peta OSM
- [ ] GPS minta izin saat pertama buka
- [ ] Jarak user ke cafe muncul di card
- [ ] Tombol "Buka Rute" membuka Google Maps
- [ ] Search nama cafe berfungsi
- [ ] Filter kategori berfungsi
- [ ] Pesan error muncul saat internet mati

---

## API Endpoints Supabase (otomatis tersedia)

| Method | URL | Fungsi |
|--------|-----|--------|
| GET | `/rest/v1/cafes` | Semua cafe |
| GET | `/rest/v1/cafes?category_id=eq.4` | Filter kategori |
| GET | `/rest/v1/cafes?id=eq.1` | Detail satu cafe |
| GET | `/rest/v1/categories` | Semua kategori |
| GET | `/rest/v1/cafes?name=ilike.*kopi*` | Search nama |

Header wajib di setiap request:
```
apikey: [SUPABASE_ANON_KEY]
Authorization: Bearer [SUPABASE_ANON_KEY]
```

Semua endpoint sudah bisa ditest di browser / Postman setelah step 3.
