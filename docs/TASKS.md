# Daftar Task Implementasi — KosFinder (v1)

Dokumen ini memecah pengembangan **KosFinder** menjadi task kecil (`T01`–`T14`) berdasarkan `docs/PRD.md`, `docs/ARCHITECTURE.md`, dan aturan di `AGENTS.md` dengan urutan *vertical slice*. Setiap slice menghasilkan aplikasi yang dapat dijalankan.

---

## Slice 1 — Daftar dan Detail Kos
*Hasil slice: Aplikasi Flutter berjalan di Chrome dengan 3 tab (`Jelajah`, `Kos Saya` placeholder, `About`), menampilkan daftar kos dari Supabase, detail kos lengkap, dan identitas pengembang.*

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T01 | Tambah package `provider` & `supabase_flutter` (setelah persetujuan pengguna), baca `--dart-define`, inisialisasi Supabase, buat `MainShell` (3 tab) dan `AboutScreen` (`2415051073 - Derren Wardhana`) | US01, NFR Privasi | `pubspec.yaml`, `lib/main.dart`, `lib/config/supabase_config.dart`, `lib/screens/main_shell.dart`, `lib/screens/about_screen.dart`, `test/widget_test.dart` | Jalankan `flutter analyze && flutter test`, lalu `flutter run -d chrome --dart-define=...` dan cek 3 tab serta teks `2415051073 - Derren Wardhana` di tab About | DONE |
| T02 | Buat model `Kos` (`fromJson`/`toJson`), helper format Rupiah & 6 fasilitas tetap, `KosRepository` (`fetchAllKos`, `fetchKosById`), dan `KosProvider` (state loading/empty/error/data) | US01-AC1, US01-AC2, US01-AC3, US04-AC1, US04-AC2 | `lib/models/kos.dart`, `lib/utils/formatters.dart`, `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `test/kos_model_test.dart`, `test/kos_provider_test.dart` | Jalankan `flutter analyze && flutter test` untuk memverifikasi parsing JSON `Kos`, format `Rp`, konstanta 6 fasilitas, dan transisi state `KosProvider` | DONE |
| T03 | Bangun `HomeScreen` dan `KosCard` (tanpa foto/alamat lengkap, urut terbaru, label `Penuh` jika kamar `0`, empty state, error state + tombol `Coba Lagi`) | US01-AC1, US01-AC2, US01-AC3 | `lib/screens/home_screen.dart`, `lib/widgets/kos_card.dart`, `lib/screens/main_shell.dart`, `lib/main.dart`, `test/home_screen_test.dart` | Jalankan `flutter analyze && flutter test`, lalu buka tab Jelajah di Chrome untuk cek daftar terbaru, badge `Penuh`, empty state, dan tombol `Coba Lagi` | DONE |
| T04 | Bangun `DetailKosScreen` (nama, area, alamat lengkap, harga IDR, kamar tersedia / `Penuh`, fasilitas, kontak WA/telepon teks biasa, error state + `Coba Lagi`) dan navigasi dari `KosCard` | US04-AC1, US04-AC2 | `lib/screens/detail_kos_screen.dart`, `lib/screens/home_screen.dart`, `test/detail_kos_screen_test.dart` | Jalankan `flutter analyze && flutter test`, lalu ketuk kartu kos di Chrome dan pastikan seluruh field detail, kontak teks biasa, dan tombol `Coba Lagi` bekerja | DONE |

---

## Slice 2 — Pencarian dan Filter
*Hasil slice: Aplikasi berjalan dengan fitur pencarian teks case-insensitive serta filter harga maksimal dan 6 fasilitas tetap menggunakan logika AND.*

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T05 | Implementasikan query/filter di `KosProvider` dan `KosRepository` untuk pencarian *case-insensitive* (nama, area, alamat), harga maksimal, dan 6 fasilitas tetap dengan logika `AND` + `resetFilter` | US02-AC1, US02-AC2, US03-AC1, US03-AC2 | `lib/providers/kos_provider.dart`, `lib/repositories/kos_repository.dart`, `test/kos_filter_test.dart` | Jalankan `flutter analyze && flutter test` untuk menguji pencarian huruf besar/kecil, kombinasi `AND` (teks + harga + fasilitas), hasil kosong, dan reset filter | DONE |
| T06 | Tambahkan kotak pencarian, panel/sheet filter harga maksimal & 6 chip fasilitas (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Kasur`, `Lemari`, `Parkir`), serta empty state hasil filter + tombol reset di `HomeScreen` | US02-AC1, US02-AC2, US03-AC1, US03-AC2 | `lib/screens/home_screen.dart`, `lib/widgets/filter_sheet.dart`, `test/home_filter_widget_test.dart` | Jalankan `flutter analyze && flutter test`, lalu uji di Chrome: ketik kata kunci, terapkan filter harga + fasilitas, cek pesan kosong, dan reset filter | DONE |

---

## Slice 3 — Login Pemilik
*Hasil slice: Aplikasi berjalan dengan registrasi/login/logout pemilik melalui Supabase Auth dan proteksi akses tab `Kos Saya`.*

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T07 | Buat `AuthRepository` (`signInWithPassword`, `signUp`, `signOut`, `currentUser`, `onAuthStateChange`) dan `AuthProvider` dengan penanganan error auth & koneksi | US05-AC1, US05-AC2 | `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `lib/main.dart`, `test/auth_provider_test.dart` | Jalankan `flutter analyze && flutter test` untuk memverifikasi state masuk, daftar tanpa konfirmasi email, keluar, dan pesan error saat gagal | DONE |
| T08 | Bangun `AuthScreen` (mode Masuk & Daftar dengan validasi email/password) dan hubungkan ke `MyKosScreen` (arahkan ke login saat belum masuk, tampilkan status akun & tombol Logout saat sudah masuk) | US05-AC1, US05-AC2 | `lib/screens/auth_screen.dart`, `lib/screens/my_kos_screen.dart`, `lib/screens/main_shell.dart`, `test/auth_screen_test.dart` | Jalankan `flutter analyze && flutter test`, lalu uji di Chrome: daftar akun baru, login gagal, login sukses masuk ke `Kos Saya`, refresh sesi, dan logout | DONE |

---

## Slice 4 — Tambah, Ubah, Hapus Kos Milik Sendiri
*Hasil slice: Aplikasi berjalan lengkap dengan manajemen kos milik pemilik (`Kos Saya`: lihat, tambah, ubah, hapus berkonfirmasi) yang ditegakkan oleh RLS Supabase.*

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T09 | Implementasikan pengambilan daftar `Kos Saya` berdasarkan `owner_id` di `KosRepository` & `KosProvider`, serta tampilkan daftar atau empty state + tombol tambah di `MyKosScreen` | US06-AC1 | `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `lib/screens/my_kos_screen.dart`, `test/my_kos_screen_test.dart` | Jalankan `flutter analyze && flutter test`, lalu login di Chrome dan cek `Kos Saya` menampilkan kos milik sendiri saja atau empty state jika belum punya kos | TODO |
| T10 | Buat validator input kos (`harga > 0`, `kamar >= 0`, kontak minimal 8 digit angka) dan `KosFormScreen` mode tambah beserta `insertKos` di `KosRepository` & `KosProvider` | US06-AC2, US06-AC3 | `lib/utils/validators.dart`, `lib/screens/kos_form_screen.dart`, `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `lib/screens/my_kos_screen.dart`, `test/kos_form_test.dart` | Jalankan `flutter analyze && flutter test`, lalu uji input tidak valid & simpan kos baru di Chrome hingga muncul di `Kos Saya` dan tab `Jelajah` | TODO |
| T11 | Tambahkan mode ubah pada `KosFormScreen` serta `updateKos` di `KosRepository` & `KosProvider` dengan penanganan error koneksi dan verifikasi kebijakan RLS `UPDATE` (`auth.uid() = owner_id`) | US07-AC1, US07-AC2, US07-AC3 | `lib/screens/kos_form_screen.dart`, `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `lib/screens/my_kos_screen.dart`, `test/kos_update_test.dart` | Jalankan `flutter analyze && flutter test`, ubah harga/fasilitas/kamar kos sendiri di Chrome, uji error koneksi, dan verifikasi RLS menolak `UPDATE` ke `owner_id` lain | TODO |
| T12 | Implementasikan `deleteKos` di `KosRepository` & `KosProvider` beserta dialog konfirmasi Hapus/Batal di `MyKosScreen` dan verifikasi kebijakan RLS `DELETE` (`auth.uid() = owner_id`) | US08-AC1, US08-AC2, US08-AC3 | `lib/screens/my_kos_screen.dart`, `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `test/kos_delete_test.dart` | Jalankan `flutter analyze && flutter test`, uji tombol Batal & konfirmasi Hapus di Chrome hingga hilang dari `Kos Saya` & `Jelajah`, serta verifikasi RLS menolak `DELETE` milik akun lain | TODO |

---

## Slice 5 (Bonus) — Ketersediaan Kamar
*Hasil slice: Aplikasi berjalan dengan pembaruan cepat ketersediaan kamar oleh pemilik (`<= 2 menit`) yang langsung tersinkron ke status `Penuh` di daftar publik dan siap rilis Android APK.*

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T13 | Tambahkan aksi cepat pembaruan jumlah kamar (`+`, `-`, dan tombol `Tandai Penuh`) langsung pada kartu kos di `MyKosScreen` + method `updateKamarTersedia` di `KosProvider` & `KosRepository` | US07-AC1, US07-AC3, US01-AC1 | `lib/repositories/kos_repository.dart`, `lib/providers/kos_provider.dart`, `lib/screens/my_kos_screen.dart`, `test/kamar_availability_test.dart` | Jalankan `flutter analyze && flutter test`, lalu di Chrome ubah jumlah kamar jadi `0` via aksi cepat dan verifikasi badge `Penuh` langsung tampil di `Jelajah` & `DetailKosScreen` | TODO |
| T14 | Sinkronkan ulang state daftar publik & `Kos Saya` setelah mutasi ketersediaan kamar, rapikan status kamar di UI publik, dan verifikasi build rilis Android APK dengan `--dart-define` | US01-AC1, US04-AC1, US07-AC1 | `lib/providers/kos_provider.dart`, `lib/widgets/kos_card.dart`, `lib/screens/detail_kos_screen.dart`, `test/widget_test.dart` | Jalankan `flutter analyze && flutter test`, uji di Chrome, lalu jalankan `flutter build apk --release --dart-define=...` dan uji APK di perangkat Android | TODO |
