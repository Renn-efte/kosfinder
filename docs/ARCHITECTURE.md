# Arsitektur Sistem — KosFinder (v1)

Dokumen ini merancang arsitektur paling sederhana yang memenuhi `docs/PRD.md` dan aturan di `AGENTS.md`.

---

## 1. Pola Komponen & Tugas (`Screen → Provider → Repository → Supabase`)

Aplikasi dibagi menjadi 4 lapisan utama dengan model data `Kos`:

| Lapisan / Komponen | Tugas Utama | Story Terkait |
|---|---|---|
| **Model (`Kos`)** | Representasi data kos (`id`, `ownerId`, `nama`, `area`, `alamat`, `harga`, `kamarTersedia`, `fasilitas`, `kontak`, `createdAt`) serta konversi JSON (`fromJson`/`toJson`). | US01–US08 |
| **Screen (UI)** | Menampilkan daftar, pencarian/filter, detail kos, login/daftar, **Kos Saya**, form tambah/ubah, dan **About**; meneruskan aksi pengguna ke Provider serta merender state *loading*, *empty*, *error* (**Coba Lagi**), dan *data*. | US01–US08 |
| **AuthProvider** | Mengelola sesi login/daftar/logout pemilik (`currentUser`, status autentikasi, loading, error) dan memberi tahu UI saat sesi berubah. | US05, US06–US08 |
| **KosProvider** | Mengelola daftar kos publik, kata kunci pencarian teks, filter harga maksimal & 6 fasilitas tetap (logika **AND**), daftar **Kos Saya**, serta aksi tambah/ubah/hapus dengan state *loading/error/empty*. | US01–US04, US06–US08 |
| **AuthRepository** | Abstraksi operasi Supabase Auth (`signInWithPassword`, `signUp`, `signOut`, `currentUser`, `onAuthStateChange`). | US05 |
| **KosRepository** | Abstraksi query & mutasi tabel `kos` di Supabase (ambil semua urut terbaru, ambil berdasarkan `owner_id`, ambil detail by `id`, `insert`, `update`, `delete`). | US01–US04, US06–US08 |
| **Supabase** | Backend Auth (email + password tanpa konfirmasi email) dan PostgreSQL + Row Level Security (RLS) sebagai penegak otorisasi data. | US01–US08 |

---

## 2. Daftar Layar & Alur Navigasi

1. **MainShell (Bottom Navigation — 3 Tab):**
   - **Tab Jelajah (`HomeScreen`):** Halaman awal langsung tanpa login (US01). Memuat daftar kos terbaru, kotak pencarian teks *case-insensitive* (US02), panel filter harga maksimal & 6 fasilitas tetap `WiFi`, `AC`, `Kamar Mandi Dalam`, `Kasur`, `Lemari`, `Parkir` (US03). Mengetuk kartu membuka `DetailKosScreen`.
   - **Tab Kos Saya (`MyKosScreen`):** Jika belum login mengarahkan/menampilkan tombol ke `AuthScreen` (US05). Jika sudah login menampilkan daftar kos milik sendiri, tombol tambah (`+`), tombol ubah, hapus dengan dialog konfirmasi, dan logout (US05–US08).
   - **Tab About (`AboutScreen`):** Menampilkan informasi aplikasi dan identitas pengembang wajib: `2415051073 - Derren Wardhana`.
2. **`DetailKosScreen`:** Diakses dari kartu di `HomeScreen` (US04). Menampilkan nama, area, alamat lengkap, harga/bulan (IDR), kamar tersedia (atau **"Penuh"** jika `0`), daftar fasilitas, dan nomor WA/telepon sebagai teks biasa.
3. **`AuthScreen`:** Diakses dari tab **Kos Saya** saat belum login (US05). Form email + password dengan mode Masuk & Daftar. Berhasil login kembali ke **Kos Saya**.
4. **`KosFormScreen`:** Diakses dari **Kos Saya** untuk tambah kos baru (US06) atau ubah kos milik sendiri (US07), lengkap dengan validasi field wajib (`harga > 0`, `kamar >= 0`, `kontak` minimal 8 digit angka).

---

## 3. Rencana Database (PostgreSQL + RLS)

Cukup menggunakan **1 tabel** `public.kos` karena data akun pemilik sudah dikelola oleh tabel bawaan `auth.users` (tanpa tabel profil tambahan sesuai scope v1).

### Tabel `public.kos`
| Kolom | Tipe | Aturan / Keterangan |
|---|---|---|
| `id` | `uuid` | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| `owner_id` | `uuid` | `NOT NULL DEFAULT auth.uid()`, relasi `REFERENCES auth.users(id) ON DELETE CASCADE` |
| `nama` | `text` | `NOT NULL`, tidak boleh kosong |
| `area` | `text` | `NOT NULL`, teks bebas area/lokasi |
| `alamat` | `text` | `NOT NULL`, alamat lengkap |
| `harga` | `integer` | `NOT NULL CHECK (harga > 0)`, harga per bulan (IDR) |
| `kamar_tersedia` | `integer` | `NOT NULL CHECK (kamar_tersedia >= 0)`, `0` berarti **Penuh** |
| `fasilitas` | `text[]` | `NOT NULL DEFAULT '{}'`, himpunan dari 6 fasilitas tetap |
| `kontak` | `text` | `NOT NULL CHECK (kontak ~ '^[0-9]{8,}$')`, nomor WA/telepon minimal 8 digit |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` |
| `updated_at` | `timestamptz` | `NOT NULL DEFAULT now()` |

### Aturan Akses (Row Level Security)
- **Melihat (`SELECT`):** Diizinkan untuk semua pengguna (`anon` dan `authenticated`) agar pencari kos dapat menjelajah tanpa login (US01–US04).
- **Menambah (`INSERT`):** Hanya `authenticated` dengan syarat `auth.uid() = owner_id` (US06).
- **Mengubah (`UPDATE`):** Hanya `authenticated` pemilik sah (`auth.uid() = owner_id`) pada baris yang lama maupun baru (US07).
- **Menghapus (`DELETE`):** Hanya `authenticated` pemilik sah (`auth.uid() = owner_id`) (US08).

---

## 4. Konfigurasi Runtime (`--dart-define`)

URL proyek dan `anon` key Supabase **tidak pernah** ditulis di kode sumber, aset, maupun file `.env` di repository. Keduanya dibaca melalui `String.fromEnvironment`:

```dart
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
```

Contoh menjalankan saat pengembangan (Chrome):
```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon-key>
```
`service_role` key **dilarang keras** digunakan di aplikasi Flutter.

---

## 5. Cara Rilis (Build APK & GitHub Release)

1. Pastikan `flutter analyze` bersih dan `flutter test` seluruhnya lulus.
2. Build APK rilis dengan menyuntikkan `--dart-define`:
   ```bash
   flutter build apk --release \
     --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<anon-key>
   ```
3. Hasil `build/app/outputs/flutter-apk/app-release.apk` diuji di perangkat Android, lalu dibuat tag versi (mis. `v1.0.0`) dan diunggah sebagai aset pada **GitHub Release**.

---

## 6. Package Tambahan yang Dibutuhkan

Hanya 2 package baru yang ditambahkan ke `pubspec.yaml` (dengan persetujuan pengguna):

| Package | Alasan Pemilihan | Story Terkait |
|---|---|---|
| `provider` | State management resmi sesuai `AGENTS.md` untuk memisahkan state UI (`AuthProvider`, `KosProvider`) dari layer UI dan Repository secara ringkas. | US01–US08 |
| `supabase_flutter` | SDK resmi Supabase untuk autentikasi email + password, query/filter PostgreSQL, dan penegakan sesi JWT untuk kebijakan RLS. | US01–US08 |

*Catatan: Format rupiah (`Rp ...`) dan validasi form dibuat dengan helper Dart murni tanpa package tambahan agar dependency tetap minimal.*
