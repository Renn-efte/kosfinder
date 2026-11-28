# KosFinder (v0.1.0)

Aplikasi mobile/web berbasis **Flutter**, **Provider**, dan **Supabase** untuk membantu pencari kos menemukan pilihan kos beserta ketersediaan kamarnya secara publik, sekaligus memudahkan pemilik kos mengelola data kos dan jumlah kamar tersedia secara aman menggunakan Row Level Security (RLS).

Pengembang: `2415051073 - Derren Wardhana`

---

## Daftar Fitur

### Pencari Kos (Publik, Tanpa Login — Tab *Jelajah*)
- **Daftar Kos Terbaru:** Menampilkan daftar kos terurut dari terbaru dengan kartu ringkas (tanpa foto dan tanpa alamat lengkap) berisi nama kos, area, harga per bulan (IDR), status kamar (label **Penuh** jika `0`), dan ringkasan fasilitas.
- **Pencarian Teks:** Pencarian *case-insensitive* pada nama kos, area, dan alamat.
- **Filter Kombinasi (AND):** Filter berdasarkan harga maksimal (`integer`) dan 6 fasilitas tetap (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Kasur`, `Lemari`, `Parkir`) yang digabungkan bersama pencarian teks dengan logika **AND**, lengkap dengan tombol **Reset Filter**.
- **Detail Kos:** Menampilkan nama, area, alamat lengkap, harga/bulan (IDR), jumlah kamar tersedia (atau **Penuh**), seluruh fasilitas, serta nomor WhatsApp/telepon pemilik sebagai teks biasa.
- **Penanganan State:** Mendukung *loading*, *empty state*, dan penanganan error koneksi dengan tombol **Coba Lagi**.

### Pemilik Kos (Tab *Kos Saya*)
- **Autentikasi Pemilik:** Daftar akun baru dan masuk dengan email + password (langsung aktif tanpa konfirmasi email) serta logout via Supabase Auth.
- **Daftar Kos Saya:** Menampilkan daftar kos milik pemilik yang sedang masuk saja, atau *empty state* beserta tombol tambah kos jika belum memiliki listing.
- **Tambah & Ubah Kos:** Formulir field inti (nama, area, alamat lengkap, harga/bulan `> 0`, jumlah kamar tersedia `>= 0`, pilihan 6 fasilitas tetap, dan nomor WA/telepon minimal 8 digit angka) dengan validasi spesifik per field.
- **Hapus Kos:** Penghapusan permanen data kos milik sendiri setelah dialog konfirmasi (**Hapus** / **Batal**).
- **Keamanan & Otorisasi Database:** Seluruh hak akses `INSERT`, `UPDATE`, dan `DELETE` ditegakkan melalui kebijakan Row Level Security (RLS) Supabase (`auth.uid() = owner_id`).

### Tab *About*
- Menampilkan informasi singkat aplikasi dan identitas pengembang (`2415051073 - Derren Wardhana`).

---

## Cara Menjalankan

### 1. Prasyarat
- Flutter SDK terpasang (`flutter --version`).
- Proyek Supabase aktif dengan skema dan kebijakan RLS dari [`supabase/migrations/001_init.sql`](supabase/migrations/001_init.sql).
- Pengaturan **Confirm email** pada Supabase Auth dinonaktifkan agar akun pemilik langsung aktif saat pendaftaran.

### 2. Instalasi Dependensi
```bash
flutter pub get
```

### 3. Menjalankan Aplikasi (Chrome)
Konfigurasi Supabase **wajib** disuntikkan melalui `--dart-define` (tidak menggunakan file `.env` dan tidak disimpan di kode sumber). Ganti nilai contoh palsu berikut dengan konfigurasi proyek Supabase Anda saat menjalankan:

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://contoh-proyek-palsu.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=contoh-anon-key-palsu-123456
```

### 4. Build APK Rilis (Android)
```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://contoh-proyek-palsu.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=contoh-anon-key-palsu-123456
```

### 5. Analisis & Pengujian
```bash
flutter analyze
flutter test
```

---

## Batasan Versi 1
Fitur dan cakupan berikut **belum termasuk** dalam versi 1:
- Upload foto maupun URL gambar kos.
- Peta interaktif / GPS serta deskripsi atau catatan tambahan di luar field inti.
- Kategori jenis kos (Putra/Putri/Campur), tarif mingguan/tahunan, pengurutan (*sort*), dan favorit lokal.
- Tombol panggil/buka WhatsApp langsung (nomor kontak hanya ditampilkan sebagai teks biasa).
- Pembayaran online, chat dalam aplikasi, ulasan & rating, rekomendasi AI, serta verifikasi identitas pemilik.
- Halaman profil pemilik, fitur Lupa Password, konfirmasi email saat registrasi, serta *soft delete* / arsip (penghapusan bersifat permanen).
