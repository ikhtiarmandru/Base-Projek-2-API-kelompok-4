# Proyek Rekayasa API: Sistem Manajemen Event Outdoor & Analisis Cuaca (Open-Meteo & Nomonatim)
# Kelompok 4
# IKHTIAR M F5512520044
# I Nyoman Bagus Aryana F5512520047
# Putri Arti Dinanti F5512520048
# Nazwa Alifia Bustaman F5512520050
# Nofragitos Marciano Maugo F5512520064

Proyek ini dibangun untuk memenuhi evaluasi **Sub-CPMK 4 (Project-Based Learning)** pada mata kuliah **Rekayasa API**.

Aplikasi terdiri dari RESTful API Server murni tanpa framework (menggunakan *native core module* Node.js `http`) yang terintegrasi dengan **dua Public API (Open-Meteo & Nominatim)**, menyediakan **REST (/v1 deprecated, /v2)** serta **GraphQL**, penyimpanan persisten berbasis file JSON (`fs`), serta antarmuka **Client Console** terpisah yang berkomunikasi via protokol HTTP.

---

## 1. Arsitektur Alur Sistem

```text
[ Client Console (Node.js) ]
            |
            | (HTTP Request / Response)
            v
[ Server API Kelompok (http module) ]  <-- REST /v1, /v2  &  GraphQL /graphql
      |                 |                 |
      | (Simpan/Baca)   | (Cuaca)         | (Alamat dari koordinat)
      v                 v                 v
[ data/*.json ]   [ Open-Meteo ]    [ Nominatim / OSM ]
```

---

## 2. Struktur File Proyek

```text
projek_API_kel_4/
├── package.json               # Konfigurasi proyek (dependensi: graphql)
├── server.js                  # HTTP Server native: router /api/login, /v1, /v2, /graphql
├── client.js                  # Client console interaktif (login wajib, memakai API v2)
├── buat-user.js               # Membuat user admin/editor (password di-hash)
├── bedah-token.js             # Alat demo membedah/memalsukan token JWT
├── .env / .env.example        # TOKEN_SECRET untuk tanda tangan token (kelompok4)
├── openapi.yaml               # Dokumentasi API (OpenAPI 3.0): login, /v1 (deprecated), /v2, /graphql
├── postman/
│   └── API_Kel4.postman_collection.json   # 18 test case Postman (+test script)
├── graphql/schema.js          # Skema GraphQL (query, mutation, relasi)
├── services/
│   ├── authService.js         # API key, login, JWT, role, anti brute-force
│   ├── eventService.js        # Logika bisnis + validasi (dipakai REST & GraphQL)
│   ├── serializers.js         # Bentuk data v1 (lama) dan v2 (baru)
│   ├── weatherService.js      # Public API #1: Open-Meteo (cuaca + analisis keselamatan)
│   ├── geoService.js          # Public API #2: Nominatim (alamat dari koordinat)
│   ├── enrichService.js       # Memanggil kedua public API paralel, timeout & fallback
│   └── storageService.js      # Baca/tulis persisten file JSON (events & participants)
├── data/
│   ├── events.json            # Resource 1: events
│   ├── participants.json      # Resource 2: participants (relasi ke events via eventId)
│   ├── users.json             # Akun admin/editor (hash scrypt + salt)
│   └── api-keys.json          # Daftar API key aplikasi client
└── flutter_app/               # Aplikasi mobile Flutter (lihat flutter_app/README.md)
```

---

## 3. Cara Menjalankan Aplikasi

Pastikan Node.js (versi 18+) sudah terinstal.

### Langkah A: Instal dependensi & jalankan Server API
```bash
npm install          # sekali saja (memasang paket graphql)
node server.js       # atau: npm start
```
Server berjalan di `http://localhost:3000`.

> **Persiapan:** `.env` harus berisi `TOKEN_SECRET=kelompok4` (salin dari `.env.example`). Server menolak start tanpa secret. File `.env` tidak ikut repository.

### Akun Bawaan (untuk demo)
| Username | Password | Role | Hak akses |
|:--|:--|:--|:--|
| `admin` | `admin123` | admin | Lihat, tambah, ubah, **hapus** |
| `editor` | `editor123` | editor | Lihat, tambah, ubah (hapus → 403) |
| `asisten` | `asisten123` | editor | Sama seperti editor |

Tambah akun baru: `node buat-user.js <username> <password> <admin|editor>`. **Ganti password bawaan sebelum dipakai di luar praktikum.**

### Langkah B: Client Console (CLI)
Terminal kedua (server tetap aktif):
```bash
node client.js       # atau: npm run client
```
**Halaman login tampil lebih dulu**; menu baru muncul setelah login berhasil. Menu: 1 lihat, 2 cari, 3 tambah, 4 ubah, 5 hapus (admin), 6 kelola peserta, 7 logout, 8 keluar.

### Langkah C: Aplikasi Flutter
Lihat [`flutter_app/README.md`](./flutter_app/README.md).

### Variabel lingkungan opsional
| Variabel | Fungsi | Bawaan |
|:--|:--|:--|
| `PORT` | Port server | `3000` |
| `PUBLIC_API_TIMEOUT_MS` | Batas waktu tunggu tiap public API | `4000` |
| `OPEN_METEO_URL` / `NOMINATIM_URL` | Mengganti alamat public API (untuk pengujian/mock) | alamat resmi |

---

## 4. Dokumentasi Endpoint

Spesifikasi lengkap: [`openapi.yaml`](./openapi.yaml) (buka di [editor.swagger.io](https://editor.swagger.io)).

**Keamanan berlapis:**
1. **API key** – semua request (REST & GraphQL) wajib header `x-api-key` → `401` bila hilang/salah.
2. **Login & token** – `POST /api/login` → token JWT HS256 bertanda tangan (secret `TOKEN_SECRET`), berlaku 1 jam. Kirim sebagai `Authorization: Bearer <token>`.
3. **Role** – admin & editor boleh tambah/ubah; hanya admin boleh hapus → `401` (belum login/token tidak valid) atau `403` (role tidak berhak). Aturan sama untuk mutation GraphQL.
4. **Anti brute-force** – 3 kali gagal login → username diblokir 60 detik (`429`).
5. **Password** disimpan sebagai hash (scrypt + salt).

### Auth
| Method | Endpoint | Status | Deskripsi |
|:--|:--|:--:|:--|
| `POST` | `/api/login` | 200/400/401/429 | Login → token |

### REST v2 (aktif)
| Method | Endpoint | Akses | Status | Deskripsi |
|:--|:--|:--|:--:|:--|
| `GET` | `/v2/events` | API key | 200 | Semua event |
| `GET` | `/v2/events/{id}` | API key | 200/404 | Detail event + peserta |
| `POST` | `/v2/events` | admin, editor | 201/400/401/403 | Buat event (+ cuaca & alamat dari 2 public API) |
| `PUT` | `/v2/events/{id}` | admin, editor | 200/400/401/403/404 | Ubah event |
| `DELETE` | `/v2/events/{id}` | **admin** | 200/401/403/404 | Hapus event + pesertanya |
| `GET` | `/v2/events/{id}/participants` | API key | 200/404 | Peserta satu event |
| `GET` | `/v2/participants[?eventId=]` | API key | 200 | Semua peserta |
| `GET` | `/v2/participants/{id}` | API key | 200/404 | Detail peserta |
| `POST` | `/v2/participants` | admin, editor | 201/400/401/403/404/409 | Daftarkan peserta |
| `PUT` | `/v2/participants/{id}` | admin, editor | 200/400/401/403/404/409 | Ubah peserta |
| `DELETE` | `/v2/participants/{id}` | **admin** | 200/401/403/404 | Hapus peserta |

### REST v1 (DEPRECATED)
`GET/POST/PUT/DELETE /v1/events[?id=]` – bentuk data lama (Sub-CPMK 4). Setiap response memuat header `Deprecation: true`, `Sunset: Wed, 30 Jun 2027 23:59:59 GMT`, dan `Link: </v2/events>; rel="successor-version"`.

**Breaking change v1 → v2** pada bentuk data:

| v1 | v2 |
|:--|:--|
| `location` (teks) + `coordinates{latitude,longitude}` | `location{name, latitude, longitude, address{...}}` |
| `eventDate` | `date` |
| `weatherAnalysis{temperature, windSpeed, ...}` (bisa `null`) | `weather{available, temperatureC, windSpeedKmh, condition, safety{level,status,recommendation}}` |
| – | `participantCount`, `participants` (resource baru) |
| POST body datar `{name,location,latitude,longitude,date}` | `{name, date, location:{name,latitude,longitude}}` |
| `PUT/DELETE ?id=...` | `PUT/DELETE /v2/events/{id}` |

### GraphQL — `POST /graphql`
* **Query:** `events`, `event(id: ID!)`, `participants(eventId: ID)` — relasi `Event.participants` & `Participant.event`.
* **Mutation:** `createParticipant` & `updateParticipant` (admin/editor), `deleteParticipant` (admin).
* Validasi & aturan data **sama dengan REST** (memakai `services/eventService.js`). Kegagalan keamanan dikembalikan dengan HTTP `401`/`403`.

```graphql
query { event(id: "EVT-123") { name weather { temperatureC } location { address { city } } participants { name email } } }
mutation { createParticipant(eventId: "EVT-123", name: "Budi", email: "budi@mail.com") { id } }
```

---

## 5. Pemanfaatan Dua Public API

| Public API | Data | Muncul di response |
|:--|:--|:--|
| **Open-Meteo** (cuaca) | suhu, kecepatan angin, kode cuaca WMO | `weather` (v2) / `weatherAnalysis` (v1) + analisis keselamatan |
| **Nominatim / OpenStreetMap** (reverse geocoding) | alamat, kota, provinsi, negara dari koordinat | `location.address` (v2) |

Keduanya dipanggil **dari sisi server, paralel**, dengan timeout (bawaan 4 detik). **Server tidak ikut gagal** bila salah satu lambat/mati: event tetap tersimpan dengan status `201`, field terkait berisi `available: false` + `reason`, dan response memuat `warnings`.

**Logika analisis keselamatan (Open-Meteo):**
* **BAHAYA:** `weathercode >= 95` (badai petir) atau angin ≥ 35 km/h → disarankan menunda/memindahkan acara.
* **WASPADA - POTENSI HUJAN:** kode hujan/gerimis (51–82) atau angin ≥ 25 km/h.
* **WASPADA - SUHU EKSTREM:** suhu ≥ 35 °C.
* **AMAN:** selain itu.

---

## 6. Pengujian Postman

File: [`postman/API_Kel4.postman_collection.json`](./postman/API_Kel4.postman_collection.json) — **18 test case** dengan test script, **9 di antaranya negatif**. Token admin/editor serta `eventId`/`participantId` **tersimpan otomatis** dari test case login/buat data.

Cara pakai: jalankan server → Postman → *Import* file di atas → klik kanan koleksi → **Run collection** (urutan jangan diubah). Semua test lolos, dan dapat dijalankan berulang kali.

| No | Skenario | Hasil |
|:--:|:--|:--:|
| 01–02 | Login admin / editor (simpan token otomatis) | 200 |
| 03 | **[Negatif]** Login kredensial salah | 401 |
| 04 | **[Negatif]** Tanpa API key | 401 |
| 05 | v2: buat event (editor) — 2 public API | 201 |
| 06 | **[Negatif]** Buat event tanpa login | 401 |
| 07 | **[Negatif]** Validasi: `location` bukan objek | 400 |
| 08 | v2: detail event + peserta | 200 |
| 09 | v2: daftarkan peserta | 201 |
| 10 | **[Negatif]** Email peserta duplikat | 409 |
| 11 | GraphQL: query event + peserta (relasi) | 200 |
| 12 | **[Negatif]** GraphQL mutation tanpa login | 401 |
| 13 | **[Negatif]** GraphQL hapus peserta oleh editor | 403 |
| 14 | v1: bentuk data lama + header `Deprecation`/`Sunset` | 200 |
| 15 | **[Negatif]** Editor menghapus event | 403 |
| 16–17 | Admin hapus peserta & event | 200 |
| 18 | **[Negatif]** Event yang sudah dihapus | 404 |

Pemalsuan token: `node bedah-token.js <token> admin` lalu pakai token hasilnya → `401`.

---

## 7. Pembagian Tugas Kelompok (usulan)

| No | Bagian | Penjelasan saat demo |
|:--:|:--|:--|
| 1 | **Server & routing/versioning** (`server.js`, `serializers.js`) | Request lifecycle, status code, perbedaan v1/v2, header Sunset. |
| 2 | **Public API & ketahanan** (`weatherService.js`, `geoService.js`, `enrichService.js`) | Dua API, timeout, fallback. |
| 3 | **Data & logika bersama** (`storageService.js`, `eventService.js`) | Dua resource berelasi, validasi. |
| 4 | **GraphQL & keamanan** (`graphql/schema.js`, `authService.js`) | Query/mutation, relasi, 401/403. |
| 5 | **Client, Postman, dokumentasi** (`client.js`, `postman/`, `openapi.yaml`) | Test script, Collection Runner, Swagger Editor. |

---

## 8. Git & GitHub
Dikerjakan oleh kelompok: satu repository, satu branch per fitur lalu digabung ke `main`, setiap anggota commit atas nama sendiri, rilis akhir diberi tag (mis. `v2.0.0`). Rahasia disimpan di `.env` (sudah ada di `.gitignore`).

## 9. Aplikasi Flutter
Folder [`flutter_app/`](./flutter_app): login, daftar kegiatan + kartu cuaca & alamat, tambah/ubah, hapus khusus admin (memakai API v2). Cara menjalankan: [`flutter_app/README.md`](./flutter_app/README.md).

