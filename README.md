# Nemu · Android 1.5.2+8

Nemu menyimpan perjalanan dan benda kecil di HP pemain. Aplikasi memakai bahasa Indonesia. Palet dasar memakai grafit, titanium, perak dan putih es. Cahaya di observatorium, kompas dan jalur Atlas mengikuti waktu lokal. Aksennya mint saat pagi, sian saat siang, koral saat senja dan lilac saat malam. Tidak perlu akun atau kunci API.

## Mencoba

APK release ditujukan untuk Android ARM64. Pasang sebagai pembaruan jika ID paket dan sertifikat sama. Sertifikat produksi berbeda dari debug dan profil 1.5.0. Jangan copot aplikasi lama karena Android akan menghapus data privatnya. SQLite v2 mempertahankan data v1 serta PNG yang sudah tersimpan. Ilustrasi lama tampil sebagai simbol atau siluet vektor tanpa menulis ulang data pemain.

1. Selesaikan atau lewati panduan. Di **Jelajah**, pilih wilayah yang terbuka. **Jelajah dari rumah** tetap tersedia. **Jalan bersama → Langkah saja** memakai sensor tanpa lokasi.
2. Untuk memakai peta, pilih **Jalan bersama → Rekam rute GPS → Mulai rekam** saat berada di luar ruangan. Aktifkan GPS dan izinkan lokasi presisi selama aplikasi digunakan. Izin aktivitas fisik menambahkan hitungan langkah bila ada sensor. Izin notifikasi menampilkan Jeda dan Selesai saat aplikasi di saku. Jika ditolak, kendalikan sesi dari Jelajah.
3. Tunggu titik awal. Geser atau cubit peta, lalu gunakan tombol bidik untuk mengikuti posisi kembali. Jeda menghentikan sensor dan waktu aktif. Lanjutkan dari aplikasi. **Selesai** membuka ringkasan. Simpan ke Jurnal atau buang rekaman. Aktivitas tanpa hadiah tidak menaikkan kedekatan.
4. Berhenti di tempat aman. Ketuk **Scan Benda** di Jelajah atau dalam sesi. Izinkan kamera, ambil foto, geser dan ubah ukuran bingkai. Sisakan sedikit latar di sekeliling benda. Pilih **Kenali benda**, perbaiki potongan dengan kuas, pilih tebakan atau ketik koreksi. Konfirmasi, beri nama dan catatan, pilih slot, lalu **Bawa pulang**. Foto yang diambil tanpa sesi aktif atau tanpa posisi valid tidak memiliki penanda.
5. Di **Tas → Hasil scan**, pilih benda untuk membandingkan tampilan dan memasangnya. Ketuk benda di Rumah untuk membuka cerita. **Jurnal → perjalanan → Hapus rute** menghapus jalur dan penanda, mempertahankan statistik, kenangan dan dekorasi. Membatalkan sesi tetap mempertahankan scan yang sudah dibawa pulang.

## Perekaman dan privasi

- `WalkService.kt` menggunakan satu [foreground service Android](https://developer.android.com/develop/background-work/services/fgs/service-types) untuk lokasi dan sensor langkah. Target API 36, minimum 24. Layanan dimulai dari layar yang terlihat. Tidak ada izin lokasi sepanjang waktu. Sensor tidak dimulai hanya dengan membuka atlas. Geolocator dipertimbangkan, tetapi akses langsung ke LocationManager memanfaatkan siklus hidup layanan yang sudah ada tanpa menjalankan layanan Flutter kedua.
- GPS_PROVIDER meminta pembaruan sekitar 1,5 detik. Waktu aktif memakai jam monotonik. Saat aplikasi ditutup paksa, buka kembali untuk memulihkan sesi dalam keadaan dijeda. Titik ditulis bertahap ke `noBackupFilesDir/current.track`, durasi dicatat sekitar setiap lima detik. Proses yang mati mendadak bisa kehilangan beberapa detik terakhir. Tidak ada rekonstruksi jalur dari langkah.
- `track.dart` menyaring akurasi di atas 20 m, kecepatan tidak wajar, loncatan dan pergeseran kecil. Jeda, GPS dimatikan dan celah sinyal lebih dari 12 detik membuat segmen baru. Pace muncul mulai 50 m. Titik foto memerlukan posisi valid maksimal tujuh detik dari waktu rana dan dipilih di segmen yang sama. Penanda baru muncul saat temuan disimpan.
- `database.dart` mempertahankan tabel profile, trips dan finds lama. Tabel routes menyimpan titik privat terpisah dari cerita. Tabel scans menyimpan PNG, metadata, slot eksplisit dan tautan opsional ke indeks titik. Cadangan Android dan transfer perangkat dinonaktifkan. Penghapusan jalur juga membersihkan cache peta. Tidak ada unggahan otomatis riwayat, koordinat atau foto ke layanan AI.

## Peta jalan

`lib/features/exploration/route_map.dart` memakai flutter_map dan ubin raster standar [OpenStreetMap](https://www.openstreetmap.org/copyright) untuk uji coba. MapLibre cocok untuk gaya vektor kustom, tetapi memerlukan sumber data dan konfigurasi gaya tersendiri. flutter_map memudahkan penempatan ilustrasi Flutter dan garis yang tetap terlihat saat ubin gagal dimuat.

Alamat ubin ada di `TileLayer.urlTemplate`. Identitas aplikasi `com.dimsseung.nemu` dikirim lewat User-Agent. Permintaan HTTPS untuk tampilan peta mengungkap IP, tingkat zoom dan area ubin kepada penyedia. Atribusi © OpenStreetMap contributors tetap terlihat. Cache bawaan flutter_map mengikuti header HTTP. Tidak ada unduhan massal atau paket offline. Peta menggunakan data seluler bila tersedia.

Server publik tidak memerlukan kunci atau biaya langganan untuk uji wajar. Kapasitas terbatas dan layanan dapat dibatasi. Patuhi [kebijakan ubin OSM](https://operations.osmfoundation.org/policies/tiles/) dan [privasi OSMF](https://osmfoundation.org/wiki/Privacy_Policy). Sebelum distribusi luas, periksa cakupan jalan setempat di Indonesia, volume dan syarat lisensi. Untuk pindah penyedia, ubah templat URL, atribusi, aturan cache serta keterangan privasi di Jelajah dan Pengaturan. Hosting sendiri atau penyedia komersial dapat menimbulkan biaya. Tidak ada layanan berbayar yang diaktifkan.

## Kamera dan AI lokal

- `capture.dart` memakai CameraX tanpa mikrofon. Foto sementara dihapus segera setelah dibaca. Saat aplikasi dimulai kembali, sisa file kamera yang terputus ikut dibersihkan.
- `Vision.kt` memakai TensorFlow Lite dan [EfficientNet Lite0 FP32](https://ai.google.dev/edge/mediapipe/solutions/vision/image_classifier), [model Google versi 1](https://storage.googleapis.com/mediapipe-models/image_classifier/efficientnet_lite0/float32/1/efficientnet_lite0.tflite) di `android/app/src/main/assets/efficientnet_lite0.tflite`. SHA-256 `6C7AB0A6E5DCBF38A8C33B960996A55A3B4300B36A018C4545801DE3A3C8BDE0`. Input hanya RGB 224 × 224. `recognition.dart` menerjemahkan sebagian kelas ImageNet, menyediakan kandidat dan mencocokkan aturan penempatan. Kelas yang belum didukung atau kegagalan inferensi membuka penamaan manual.
- `sprite.dart` menaksir palet, proporsi, kelengkungan dan kepadatan dari area yang dipilih. Latar ramai atau warna serupa bisa membutuhkan kuas atau foto ulang.
- Setelah nama dikonfirmasi, `scan_art.dart` menyimpan siluet transparan 224 × 224 dengan maksimal dua warna rata dan pilihan tampilan. Aplikasi menelusuri tepi siluet dan menggambarnya dengan kurva. Foto asli tidak disimpan. Pilih **Ikuti siluet** untuk melihat bentuk sendiri. Pilih **Gaya Nemu** untuk menggunakan simbol vektor jika tersedia. Tetikus dan kacamata memiliki pilihan tambahan untuk kabel, lensa dan bingkai.
- Kamar, kartu temuan, Tas, Jurnal dan penanda rute memakai komponen yang sama. Untuk data lama, warna dan detail kecil dapat berbeda karena gambar sumber beresolusi rendah.
- [Prompt desain dan referensi](docs/prompt-nemu-futuristik.txt) mencatat arah visual antarmuka. Jalankan `flutter test --no-pub test/preview.dart` untuk memeriksa hasil di `build/`. Lihat `home.png`, `noon.png`, `sunset.png`, `night.png` dan `atlas.png`.

### Arsip eksperimen gambar versi sebelumnya

Model gambar dan skrip di bawah dipertahankan untuk tes serta perbandingan historis. Aplikasi tidak memuat bobot model gambar ini.

- `dart tool/train_sprites.dart` melatih kedua model gambar dalam `assets/models/nemu-sprites.bin` dari ilustrasi sintetis lokal. Model per jenis memakai 4.212 contoh. Jaringan siluet memakai 143.087 potongan latih dari ilustrasi dan 640 gabungan bentuk acak serta 4.152 potongan validasi dari empat jenis terpisah. Nilai validasi mengukur kecocokan bahan piksel pada ilustrasi sintetis dengan bayangan lembut. Pengenalan foto tetap menggunakan bobot EfficientNet Lite0 bawaan. Foto pemain tidak dipakai untuk melatih model.
- `dart tool/preview_unseen.dart` menguji [enam benda tanpa ilustrasi khusus](docs/images/1.5.2/unseen.png) melalui segmentasi, ekstraksi ciri dan model siluet. Setiap pasangan memperlihatkan input sintetis di kiri dan hasil dari model di kanan. Uji ini melewati pengenalan nama.
- `dart tool/preview_mouse.dart` membuat [contoh tetikus](docs/images/1.5.2/tetikus.png) dari empat kombinasi ciri uji. `dart tool/preview_sprites.dart` membuat [contoh benda lain](docs/images/1.5.1/illustrations.png).

## Verifikasi

```powershell
flutter pub get
dart format lib test integration_test tool
flutter analyze --no-pub --fatal-infos --fatal-warnings
flutter test --no-pub --reporter expanded
flutter build apk --release --target-platform android-arm64
```

APK ada di `build/app/outputs/flutter-apk/app-release.apk`. Gunakan konfigurasi produksi lokal `android/key.properties` untuk menandatangani APK. Periksa sertifikat dengan `apksigner verify --print-certs` sebelum mendistribusikan.

Tes perangkat hanya pada emulator atau HP uji tanpa data pemain. Flutter dapat memasang ulang aplikasi ketika menjalankan tes integrasi.

```powershell
flutter test --no-pub -d emulator-5582 --dart-define=NEMU_QA=true integration_test/vision_test.dart
```

Gunakan emulator Android dengan kamera belakang virtual, GPS aktif, dan izin lokasi presisi, aktivitas, kamera serta notifikasi. Selama tes kedua, kirim serangkaian posisi fiktif melalui kontrol lokasi emulator setiap dua detik dengan kecepatan jalan. Matikan layar beberapa detik setelah kamera terbuka, lalu bangunkan sebelum tes selesai. Tanpa NEMU_QA hanya tes inferensi model yang berjalan.

**Batas verifikasi** · Tes Android 36 x86_64 menggunakan GPS simulasi dan kamera virtual. Uji lapangan masih diperlukan untuk daya tahan baterai, tombol notifikasi di berbagai merek, layar terkunci lama, kualitas GPS di gedung padat, jalan lokal pada peta dan akurasi pengenalan serta segmentasi benda asli.
