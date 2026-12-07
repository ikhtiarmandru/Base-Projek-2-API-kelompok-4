# Aplikasi Flutter - Event & Cuaca (Kelompok 4)

Aplikasi Flutter untuk mengakses REST API Node.js pada folder induk. Fitur meliputi login JWT, daftar kegiatan, informasi lokasi/cuaca, tambah/ubah kegiatan, dan hapus kegiatan khusus admin.

## Penting: jalankan Flutter dari folder yang benar

Struktur proyek ini menempatkan aplikasi Flutter di dalam folder `flutter_app/`. Jangan menjalankan `flutter run` dari folder utama `projek_API_kel_4`, karena folder utama adalah proyek backend Node.js.

Buka terminal VS Code dan jalankan:

```powershell
cd D:\semester 3\MK API\projek_API_kel_4\flutter_app
flutter pub get
flutter create . --platforms=web,windows,android
flutter run -d chrome
```

Jika `flutter create` sudah pernah dijalankan dan folder `web/` sudah tersedia, langkah tersebut tidak perlu diulang. Untuk menjalankan di Windows Desktop diperlukan Visual Studio dengan workload Desktop development with C++; untuk Chrome tidak diperlukan Visual Studio.

## Menjalankan backend

Buka terminal VS Code kedua:

```powershell
cd D:\semester 3\MK API\projek_API_kel_4
npm install
node server.js
```

Server berjalan pada `http://localhost:3000`.

## Alamat server yang digunakan Flutter

Aplikasi memilih alamat default berdasarkan target:

| Target | Alamat |
|---|---|
| Chrome / Web | `http://localhost:3000` |
| Windows Desktop | `http://localhost:3000` |
| Android Emulator | `http://10.0.2.2:3000` |
| HP Android fisik | `http://IP-LAPTOP:3000` |

Untuk HP Android fisik, laptop dan HP harus berada pada jaringan Wi-Fi yang sama. Ubah alamat melalui **Pengaturan server** di halaman login. Pastikan firewall Windows mengizinkan koneksi ke port 3000.

Untuk Android, tambahkan izin internet pada `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Untuk koneksi HTTP lokal (bukan HTTPS), pada tag `<application>` tambahkan:

```xml
android:usesCleartextTraffic="true"
```

## Login demo

Akun demo yang didokumentasikan proyek:

- Username: `admin` — Password: `admin123`
- Username: `editor` — Password: `editor123`

## Catatan konfigurasi

- API key Flutter diambil dari daftar `data/api-keys.json` pada backend.
- Server memerlukan `TOKEN_SECRET` pada file `.env`. Buat `.env` lokal berdasarkan `.env.example`; jangan membagikan atau mengunggah `.env` ke GitHub.
- Jika login gagal, pastikan backend hidup, alamat server benar, dan API key cocok dengan konfigurasi server.
- API yang dipakai aplikasi adalah `/api/login` dan `/v2/events`.
