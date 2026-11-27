# AGENTS.md — Aturan Kerja Agen AI

Dokumen ini menjadi pedoman kerja wajib bagi agen AI dalam mengembangkan proyek **KosFinder**.

---

## 1. Konteks Proyek & Dokumen Acuan
- **Proyek:** KosFinder — aplikasi pencarian informasi kos dan pengelolaan ketersediaan kamar oleh pemilik kos.
- **Identitas Halaman About:** Pastikan halaman **About** menampilkan NIM dan Nama pengembang:
  `2415051073 - Derren Wardhana`
- **Dokumen Acuan Utama:**
  - `docs/PRD.md` — kebutuhan produk, scope v1, NFR, user stories, dan acceptance criteria.
  - `docs/ARCHITECTURE.md` — arsitektur sistem, struktur folder, alur data, dan desain modul.
  - `docs/TASKS.md` — daftar task terstruktur dan ID task untuk pengerjaan bertahap.

---

## 2. Cara Kerja
- **Satu task per permintaan:** Kerjakan hanya satu task pada setiap permintaan sesuai ID/ruang lingkupnya.
- **Batasi perubahan file:** Jangan mengubah, menghapus, atau memformat ulang file di luar lingkup task yang sedang dikerjakan.
- **Rencanakan dulu untuk perubahan besar:** Untuk perubahan yang menyentuh banyak file, arsitektur, atau alur inti, susun dan sampaikan rencana terlebih dahulu sebelum mengedit kode.
- **Pilih solusi paling sederhana:** Hindari *over-engineering* atau abstraksi berlebihan; utamakan implementasi yang ringkas, jelas, dan langsung memenuhi kebutuhan.
- **Persetujuan package:** Jangan menambah package atau dependency baru ke `pubspec.yaml` tanpa persetujuan pengguna terlebih dahulu.

---

## 3. Stack Teknologi
- **Framework:** Flutter
- **State Management:** Provider
- **Backend & Database:** Supabase (Auth, PostgreSQL, Row Level Security)

---

## 4. Keamanan
- **Tanpa kredensial di kode:** Tidak boleh ada API key, secret, token, atau password hardcoded di kode sumber maupun repository (gunakan `--dart-define` untuk konfigurasi runtime).
- **Larangan `service_role` key:** `service_role` key Supabase **tidak pernah** digunakan atau disertakan di aplikasi klien.
- **Otorisasi di database:** Seluruh hak akses (`INSERT`, `UPDATE`, `DELETE`, dan akses data privat) wajib ditegakkan melalui **Row Level Security (RLS)** di Supabase, bukan hanya mengandalkan validasi sisi klien.

---

## 5. Aturan Git
- **Satu task, satu commit:** Setiap task yang selesai dikerjakan dibuat dalam satu commit tersendiri (jangan melakukan commit otomatis tanpa diminta jika alur kerja tidak mengizinkannya, dan pastikan pemisahan per task terjaga).
- **Format pesan commit:** Pesan commit wajib mencantumkan **ID task** (contoh: `[T01] Inisialisasi proyek Flutter dan struktur folder`).

---

## 6. Definition of Done (DoD)
Sebuah task dinyatakan selesai apabila memenuhi seluruh kriteria berikut:
1. `flutter analyze` bersih (tidak ada error, warning, atau lint issue).
2. `flutter test` seluruhnya lulus.
3. Aplikasi berhasil dijalankan di target device sesuai tahapnya (**Chrome** selama pengembangan, **Android APK** pada **Tahap 7**).
4. Melaporkan secara eksplisit dan jujur bagian mana saja yang **belum diuji** atau tidak dapat diverifikasi pada lingkungan saat ini.
