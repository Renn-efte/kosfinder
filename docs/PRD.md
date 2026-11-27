# Product Requirements Document (PRD) — KosFinder (v1)

## 1. Masalah & Tujuan Terukur
- **Masalah:** Informasi kos tersebar di media sosial, grup WhatsApp, dan dari mulut ke mulut sehingga pencari sulit membandingkan harga dan fasilitas, sementara pemilik kos kesulitan memperbarui ketersediaan kamar secara akurat.
- **Tujuan Terukur (v1):**
  1. Pencari dapat melihat daftar kos, memfilter harga maksimal dan fasilitas, serta melihat detail dan kontak pemilik dalam **≤ 3 langkah** tanpa login.
  2. Pemilik dapat mendaftar/masuk lalu menambah atau memperbarui ketersediaan kamar kosnya dalam **≤ 2 menit**.
  3. **100%** operasi tambah, ubah, dan hapus data kos hanya dapat dilakukan oleh pemilik sah (`owner_id`) melalui aturan otorisasi database.

## 2. Pengguna
- **Pencari Kos (Mahasiswa / Masyarakat):** Mengakses daftar, pencarian, filter, dan detail kos secara publik tanpa login.
- **Pemilik Kos:** Mendaftar dan masuk (email + password) untuk melihat, menambah, mengubah, dan menghapus kos miliknya sendiri di halaman/tab **Kos Saya**.

## 3. Scope Versi 1
**Masuk dalam v1:**
- **Publik (Pencari):** Daftar kos tanpa foto diurutkan dari terbaru; kartu daftar hanya menampilkan nama kos, area, harga/bulan, status kamar (label **"Penuh"** jika `0`), dan fasilitas ringkas; pencarian teks *case-insensitive* pada nama kos, area (teks bebas), dan alamat; filter harga maksimal (`integer`) dan 6 fasilitas tetap (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Kasur`, `Lemari`, `Parkir`); pencarian dan filter digabung dengan logika **AND**; halaman detail menampilkan semua field inti termasuk alamat lengkap, jumlah kamar tersedia (atau **"Penuh"**), dan nomor WhatsApp/telepon pemilik sebagai teks biasa.
- **Pemilik:** Registrasi & login email + password langsung aktif (tanpa konfirmasi email) serta logout; halaman/tab **Kos Saya** untuk melihat daftar kos miliknya, menambah kos baru (hanya field inti: nama, area, alamat, harga/bulan `integer > 0`, jumlah kamar `integer >= 0`, fasilitas, nomor WA/telepon minimal 8 digit angka — tanpa deskripsi tambahan), mengubah data & ketersediaan kamar, serta menghapus kos permanen setelah dialog konfirmasi.
- **Teknis:** Aplikasi Flutter (target akhir Android, uji pengembangan di Chrome) dengan backend Supabase (Auth, PostgreSQL, Row Level Security).

**TIDAK masuk dalam v1:**
- Pembayaran online, chat dalam aplikasi, ulasan & rating, rekomendasi AI, verifikasi identitas pemilik, upload foto maupun URL gambar, peta/GPS, deskripsi/catatan tambahan kos.
- Jenis kos (Putra/Putri/Campur), harga mingguan/tahunan, fitur urutkan (*sort*), favorit lokal, Lupa Password, halaman profil pemilik, konfirmasi email saat daftar, tombol buka WhatsApp/telepon langsung, dan soft delete/arsip.

## 4. Non-Functional Requirements (NFR)
- **Keamanan:** Kebijakan RLS Supabase menolak setiap `INSERT`, `UPDATE`, dan `DELETE` kos oleh pengguna anonim maupun pengguna dengan `auth.uid() != owner_id` (0 baris terpengaruh / error otorisasi).
- **Keandalan:** Kegagalan atau *timeout* koneksi Supabase ditangani tanpa *crash* dengan menampilkan pesan error jelas dan aksi **Coba Lagi**; kondisi data kosong menampilkan *empty state*.
- **Kemudahan Pakai:** Pencari langsung melihat daftar kos saat membuka aplikasi; form autentikasi dan kos memvalidasi input wajib (harga `> 0`, kamar `>= 0`, nomor WA/telepon minimal 8 digit) dengan pesan error spesifik per field.
- **Performa:** Pemuatan daftar dan hasil filter merespons dalam **≤ 2 detik** pada koneksi normal untuk skala ratusan data tanpa membekukan UI.
- **Privasi:** Kunci Supabase dibaca melalui `--dart-define` saat *run*/*build* (bukan dari file `.env`) dan tidak pernah ditulis di kode sumber atau repository; password tidak disimpan *plaintext* di klien/log; nomor kontak kos hanya tampil sebagai teks di halaman detail.

## 5. User Stories
- **US01:** Sebagai Pencari Kos, saya ingin melihat daftar kos terbaru tanpa login, agar saya dapat langsung memantau pilihan kos beserta ketersediaan kamarnya.
- **US02:** Sebagai Pencari Kos, saya ingin mencari kos berdasarkan nama kos, area, atau alamat secara *case-insensitive*, agar saya cepat menemukan kos di lokasi yang saya tuju.
- **US03:** Sebagai Pencari Kos, saya ingin menyaring daftar kos berdasarkan harga maksimal per bulan dan fasilitas pilihan, agar hasil sesuai anggaran dan kebutuhan saya.
- **US04:** Sebagai Pencari Kos, saya ingin melihat detail lengkap kos termasuk alamat dan nomor WhatsApp/telepon pemilik sebagai teks, agar saya bisa menilai kos dan menghubungi pemilik secara mandiri.
- **US05:** Sebagai Pemilik Kos, saya ingin mendaftar, masuk, dan keluar memakai email dan password, agar saya dapat mengelola listing kos milik saya.
- **US06:** Sebagai Pemilik Kos, saya ingin melihat daftar kos milik saya di "Kos Saya" dan menambah kos baru, agar kos saya tampil bagi para pencari.
- **US07:** Sebagai Pemilik Kos, saya ingin mengubah data dan jumlah kamar tersedia kos milik saya, agar informasi harga, fasilitas, dan ketersediaan selalu akurat.
- **US08:** Sebagai Pemilik Kos, saya ingin menghapus kos milik saya dengan konfirmasi, agar kos yang sudah tidak disewakan hilang dari daftar secara aman.

## 6. Acceptance Criteria
- **US01-AC1:** *Given* terdapat kos di database, *When* pencari membuka aplikasi tanpa login, *Then* daftar kos tampil terurut dari yang terbaru dengan kartu teks/ikon (tanpa foto dan tanpa alamat lengkap) yang memuat nama kos, area, harga/bulan, status kamar/label **"Penuh"** jika `0`, dan fasilitas ringkas.
- **US01-AC2:** *Given* belum ada data kos di database, *When* pencari membuka daftar kos, *Then* aplikasi menampilkan pesan *empty state*.
- **US01-AC3:** *Given* koneksi internet/Supabase gagal, *When* pencari memuat daftar kos, *Then* aplikasi tidak *crash*, menampilkan pesan gagal memuat data, dan menyediakan tombol **Coba Lagi**.
- **US02-AC1:** *Given* pencari berada di daftar kos, *When* pencari mengetik kata kunci (huruf besar/kecil bebas), *Then* daftar menampilkan kos yang nama, area, atau alamatnya cocok secara *case-insensitive*.
- **US02-AC2:** *Given* kata kunci tidak cocok dengan kos mana pun, *When* pencarian dijalankan, *Then* aplikasi menampilkan *empty state* hasil pencarian kosong.
- **US03-AC1:** *Given* pencari mengisi pencarian teks dan/atau membuka filter harga maksimal serta fasilitas, *When* filter diterapkan, *Then* hanya kos yang memenuhi semua kriteria secara **AND** (cocok teks pencarian jika diisi, `harga <= harga maksimal`, dan memiliki seluruh fasilitas terpilih) yang ditampilkan.
- **US03-AC2:** *Given* kombinasi pencarian/filter tidak menghasilkan data, *When* diterapkan, *Then* tampil pesan tidak ada kos yang sesuai beserta opsi reset filter.
- **US04-AC1:** *Given* pencari mengetuk salah satu kartu kos, *When* halaman detail terbuka, *Then* tampil nama, area, alamat lengkap, harga/bulan (IDR), jumlah kamar tersedia (atau **"Penuh"** jika `0`), daftar fasilitas, dan nomor WhatsApp/telepon sebagai teks biasa (tanpa tombol panggil/WhatsApp).
- **US04-AC2:** *Given* koneksi gagal saat membuka detail kos, *When* permintaan data gagal, *Then* tampil pesan error koneksi dan tombol **Coba Lagi**.
- **US05-AC1:** *Given* pemilik mengisi email valid dan password pada form daftar/masuk, *When* dikirim dengan koneksi aktif, *Then* akun langsung aktif tanpa konfirmasi email, sesi login tersimpan, dan akses **Kos Saya** terbuka.
- **US05-AC2:** *Given* email/password salah atau koneksi ke Supabase gagal, *When* pemilik menekan masuk/daftar, *Then* proses ditolak dan pesan error yang sesuai ditampilkan tanpa masuk ke **Kos Saya**.
- **US06-AC1:** *Given* pemilik sudah login dan belum memiliki kos, *When* membuka **Kos Saya**, *Then* tampil *empty state* bahwa belum ada kos milik sendiri beserta aksi tambah kos.
- **US06-AC2:** *Given* pemilik mengisi seluruh field wajib dengan valid (nama, area, alamat, harga `integer > 0`, jumlah kamar `integer >= 0`, fasilitas, nomor WA/telepon minimal 8 digit angka), *When* menyimpan kos baru, *Then* data tersimpan dengan `owner_id` miliknya dan muncul di **Kos Saya** serta daftar publik.
- **US06-AC3:** *Given* ada field wajib kosong, harga `<= 0`, kamar `< 0`, atau nomor kontak `< 8` digit / bukan angka, *When* pemilik menekan simpan, *Then* penyimpanan dibatalkan dan pesan validasi tampil pada field terkait.
- **US07-AC1:** *Given* pemilik membuka form ubah pada kos miliknya sendiri, *When* mengubah harga, fasilitas, atau jumlah kamar tersedia menjadi `0` dan menyimpan, *Then* perubahan tersimpan dan kos tampil berlabel **"Penuh"** di daftar publik.
- **US07-AC2:** *Given* pemilik mencoba mengirim permintaan ubah (`UPDATE`) ke record kos milik pemilik lain (`owner_id` berbeda) secara langsung ke API/Supabase, *When* permintaan diproses, *Then* database/RLS menolak perubahan sehingga data kos milik orang lain tetap tidak berubah.
- **US07-AC3:** *Given* koneksi terputus saat menyimpan perubahan, *When* pemilik menekan simpan, *Then* perubahan gagal disimpan, data lama aman, dan pesan error koneksi ditampilkan.
- **US08-AC1:** *Given* pemilik menekan tombol hapus pada kos miliknya sendiri, *When* dialog konfirmasi muncul dan pemilik menekan konfirmasi hapus, *Then* kos dihapus permanen dari database dan hilang dari **Kos Saya** serta daftar publik.
- **US08-AC2:** *Given* dialog konfirmasi hapus tampil, *When* pemilik memilih batal, *Then* penghapusan dibatalkan dan data kos tetap ada.
- **US08-AC3:** *Given* pemilik mencoba mengirim permintaan hapus (`DELETE`) atas kos milik pemilik lain, *When* permintaan diproses Supabase, *Then* RLS menolak aksi tersebut dan kos milik orang lain tetap utuh.
