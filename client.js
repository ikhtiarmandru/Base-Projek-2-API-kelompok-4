console.log("Kelompok 4 \nNama : \n1. Ikhtiar M (F55125220044)\n2. Putri arti dinanti (F5512520048)\n3. I nyoman Bagus Aryana (F5512520047)\n4. Nazwa alirfiah bustaman (F5512520050)\n5. Nofragithos marciano maugo (F5512520064)\n");
const readline = require('readline');

const BASE_URL = 'http://localhost:3000';
// API key aplikasi client (harus terdaftar di data/api-keys.json pada server)
const API_KEY = process.env.CLIENT_API_KEY || 'kel4-console-3c9a71d2';

// Sesi login saat ini (diisi setelah login berhasil)
let sesi = null; // { token, user: { id, username, role } }

// Preset koordinat beberapa kota besar di Indonesia untuk kemudahan input pengguna
const CITY_PRESETS = [
  { name: 'Makassar', lat: -5.1477, lon: 119.4327 },
  { name: 'Jakarta', lat: -6.2088, lon: 106.8456 },
  { name: 'Surabaya', lat: -7.2575, lon: 112.7521 },
  { name: 'Bandung', lat: -6.9175, lon: 107.6191 },
  { name: 'Yogyakarta', lat: -7.7956, lon: 110.3695 },
  { name: 'Denpasar (Bali)', lat: -8.6705, lon: 115.2126 },
  { name: 'Medan', lat: 3.5952, lon: 98.6722 }
];

const rl = readline.createInterface({
  input: process.stdin,
  output: process.stdout
});

function ask(questionText) {
  return new Promise(resolve => rl.question(questionText, answer => resolve(answer.trim())));
}

// Helper untuk request HTTP dengan penanganan error ramah pengguna (tanpa stack trace)
async function makeRequest(endpoint, options = {}) {
  try {
    const res = await fetch(`${BASE_URL}${endpoint}`, {
      ...options,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'x-api-key': API_KEY,
        ...(sesi ? { 'Authorization': `Bearer ${sesi.token}` } : {}),
        ...(options.headers || {})
      }
    });

    const body = await res.json().catch(() => null);
    // Token kedaluwarsa / tidak valid -> hapus sesi agar pengguna login ulang
    if (res.status === 401 && sesi && /token/i.test(body?.message || '')) {
      sesi = null;
      console.log('\n[SESI BERAKHIR] Token tidak valid/kedaluwarsa. Anda akan diminta login kembali.');
    }
    return {
      ok: res.ok,
      statusCode: res.status,
      data: body
    };
  } catch (err) {
    if (err.cause && (err.cause.code === 'ECONNREFUSED' || err.message.includes('fetch failed'))) {
      return {
        ok: false,
        statusCode: 0,
        errorMessage: `Gagal terhubung ke server di ${BASE_URL}. Pastikan server telah dijalankan (node server.js).`
      };
    }
    return {
      ok: false,
      statusCode: 0,
      errorMessage: `Terjadi kendala jaringan: ${err.message}`
    };
  }
}

// Tampilan kartu event rapi di terminal (bentuk data API v2)
function printEventCard(evt) {
  console.log(` ID Event     : ${evt.id}`);
  console.log(` Nama Acara   : ${evt.name}`);
  console.log(` Lokasi       : ${evt.location.name} (${evt.location.latitude}, ${evt.location.longitude})`);
  const addr = evt.location.address;
  console.log(` Alamat       : ${addr && addr.available ? addr.displayName : `(tidak tersedia - ${addr ? addr.reason : '-'})`}`);
  console.log(` Tanggal      : ${evt.date}`);
  const w = evt.weather;
  if (w && w.available) {
    console.log(` Kondisi Cuaca: ${w.condition} | Suhu: ${w.temperatureC}°C | Angin: ${w.windSpeedKmh} km/h`);
    console.log(` Status       : [${w.safety.status}]`);
    console.log(` Rekomendasi  : ${w.safety.recommendation}`);
  } else {
    console.log(` Cuaca        : (tidak tersedia - ${w ? w.reason : '-'})`);
  }
  console.log(` Peserta      : ${evt.participantCount}`);
  console.log(` Dibuat Pada  : ${evt.createdAt}`);
  console.log('');
}

// 1. Tampilkan Semua Event (GET /v2/events)
async function handleListEvents() {
  console.log('\n[Memuat data event dari server HTTP...]');
  const result = await makeRequest('/v2/events', { method: 'GET' });

  if (!result.ok) {
    console.log(`\n[ERROR ${result.statusCode}]: ${result.errorMessage || result.data?.message || 'Gagal mengambil data.'}`);
    return;
  }

  const events = result.data.data;
  console.log(`\n=== DAFTAR JADWAL KEGIATAN OUTDOOR (Total: ${events.length}) ===`);
  if (!events || events.length === 0) {
    console.log('Belum ada jadwal kegiatan yang tersimpan. Silakan tambah kegiatan baru.');
    return;
  }

  events.forEach(printEventCard);
}

// 2. Cari Event Berdasarkan ID (GET /v2/events/{id})
async function handleGetEventById() {
  const id = await ask('\nMasukkan ID Event yang ingin dicari (misal EVT-123456): ');
  if (!id) {
    console.log('ID tidak boleh kosong.');
    return;
  }

  const result = await makeRequest(`/v2/events/${encodeURIComponent(id)}`, { method: 'GET' });

  if (!result.ok) {
    console.log(`\n[ERROR ${result.statusCode}]: ${result.errorMessage || result.data?.message || 'Data tidak ditemukan.'}`);
    return;
  }

  console.log('\n=== DETAIL KEGIATAN DITEMUKAN ===');
  printEventCard(result.data.data);
}

// 3. Tambah Event Baru (POST /v2/events)
async function handleCreateEvent() {
  console.log('\n=== FORMULIR PENAMBAHAN EVENT OUTDOOR BARU ===');
  const name = await ask('1. Nama Kegiatan/Acara       : ');
  const location = await ask('2. Nama Lokasi/Tempat         : ');
  const date = await ask('3. Tanggal (YYYY-MM-DD)       : ');

  if (!name || !location || !date) {
    console.log('Semua input wajib diisi.');
    return;
  }

  console.log('\nPilih metode penentuan koordinat:');
  console.log(' [1] Gunakan Preset Kota');
  console.log(' [2] Masukkan Koordinat Manual (Latitude & Longitude)');
  const coordChoice = await ask('Pilihan Anda (1/2): ');

  let lat, lon;
  if (coordChoice === '1') {
    console.log('\nDaftar Preset Kota:');
    CITY_PRESETS.forEach((c, idx) => console.log(` [${idx + 1}] ${c.name} (Lat: ${c.lat}, Lon: ${c.lon})`));
    const cityIdx = await ask(`Pilih nomor kota (1-${CITY_PRESETS.length}): `);
    const chosen = CITY_PRESETS[parseInt(cityIdx, 10) - 1];
    if (!chosen) {
      console.log('Pilihan kota tidak valid.');
      return;
    }
    lat = chosen.lat;
    lon = chosen.lon;
  } else {
    lat = parseFloat(await ask('Masukkan Latitude (-90 s/d 90) : '));
    lon = parseFloat(await ask('Masukkan Longitude (-180 s/d 180): '));
    if (isNaN(lat) || isNaN(lon)) {
      console.log('Koordinat harus berupa angka.');
      return;
    }
  }

  console.log('\n[Mengirim request ke Server & menganalisis Open-Meteo API...]');
  const payload = {
    name,
    date,
    location: { name: location, latitude: lat, longitude: lon }
  };

  const result = await makeRequest('/v2/events', {
    method: 'POST',
    body: JSON.stringify(payload)
  });

  if (!result.ok) {
    console.log(`\n[ERROR ${result.statusCode}]: ${result.errorMessage || result.data?.message || 'Gagal membuat event.'}`);
    return;
  }

  console.log(`\nSUKSES [Status 201 Created]: ${result.data.message}`);
  (result.data.warnings || []).forEach(w => console.log(` [PERINGATAN] ${w}`));
  printEventCard(result.data.data);
}

// 4. Perbarui Data Event (PUT /v2/events/{id})
async function handleUpdateEvent() {
  const id = await ask('\nMasukkan ID Event yang ingin diperbarui: ');
  if (!id) {
    console.log('ID tidak boleh kosong.');
    return;
  }

  // Cek apakah data ada terlebih dahulu
  const check = await makeRequest(`/v2/events/${encodeURIComponent(id)}`, { method: 'GET' });
  if (!check.ok) {
    console.log(`\n[ERROR ${check.statusCode}]: ${check.errorMessage || check.data?.message || 'Data tidak ditemukan.'}`);
    return;
  }

  console.log(`\nData saat ini untuk ID: ${id}`);
  console.log(`Nama: ${check.data.data.name} | Lokasi: ${check.data.data.location.name} | Tanggal: ${check.data.data.date}`);
  console.log('(Kosongkan input jika tidak ingin mengubah field tertentu)\n');

  const newName = await ask('Nama baru: ');
  const newLocation = await ask('Lokasi baru: ');
  const newDate = await ask('Tanggal baru (YYYY-MM-DD): ');

  const updatePayload = {};
  if (newName) updatePayload.name = newName;
  if (newLocation) updatePayload.location = { name: newLocation };
  if (newDate) updatePayload.date = newDate;

  if (Object.keys(updatePayload).length === 0) {
    console.log('Tidak ada perubahan yang dikirimkan.');
    return;
  }

  console.log('\n[Mengirim pembaharuan ke server...]');
  const result = await makeRequest(`/v2/events/${encodeURIComponent(id)}`, {
    method: 'PUT',
    body: JSON.stringify(updatePayload)
  });

  if (!result.ok) {
    console.log(`\n[ERROR ${result.statusCode}]: ${result.errorMessage || result.data?.message || 'Gagal memperbarui.'}`);
    return;
  }

  console.log(`\nSUKSES [Status 200 OK]: ${result.data.message}`);
  printEventCard(result.data.data);
}

// 5. Hapus Event (DELETE /v2/events/{id})
async function handleDeleteEvent() {
  const id = await ask('\nMasukkan ID Event yang akan dihapus: ');
  if (!id) {
    console.log('ID tidak boleh kosong.');
    return;
  }

  const confirm = await ask(`Apakah Anda yakin ingin menghapus '${id}'? (y/n): `);
  if (confirm.toLowerCase() !== 'y') {
    console.log('Operasi penghapusan dibatalkan.');
    return;
  }

  console.log('\n[Mengirim request hapus ke server...]');
  const result = await makeRequest(`/v2/events/${encodeURIComponent(id)}`, {
    method: 'DELETE'
  });

  if (!result.ok) {
    console.log(`\n[ERROR ${result.statusCode}]: ${result.errorMessage || result.data?.message || 'Gagal menghapus event.'}`);
    return;
  }

  console.log(`\nSUKSES [Status 200 OK]: ${result.data.message}`);
}

// 6. Kelola Peserta (resource kedua: /v2/participants)
async function handlePeserta() {
  const eventId = await ask('\nMasukkan ID Event untuk mengelola pesertanya: ');
  if (!eventId) {
    console.log('ID tidak boleh kosong.');
    return;
  }
  const cek = await makeRequest(`/v2/events/${encodeURIComponent(eventId)}/participants`, { method: 'GET' });
  if (!cek.ok) {
    console.log(`\n[ERROR ${cek.statusCode}]: ${cek.errorMessage || cek.data?.message || 'Gagal memuat peserta.'}`);
    return;
  }
  const daftar = cek.data.data;
  console.log(`\n=== PESERTA EVENT ${eventId} (Total: ${daftar.length}) ===`);
  daftar.forEach((p, i) => console.log(` ${i + 1}. ${p.name} <${p.email}>  [${p.id}]`));

  console.log('\n [1] Tambah peserta   [2] Hapus peserta (admin)   [3] Kembali');
  const pilih = await ask('Pilihan: ');
  if (pilih === '1') {
    const name = await ask('Nama peserta : ');
    const email = await ask('Email        : ');
    const r = await makeRequest('/v2/participants', {
      method: 'POST',
      body: JSON.stringify({ eventId, name, email })
    });
    console.log(r.ok
      ? `\nSUKSES [Status 201 Created]: ${r.data.message}`
      : `\n[ERROR ${r.statusCode}]: ${r.errorMessage || r.data?.message || 'Gagal menambah peserta.'}`);
  } else if (pilih === '2') {
    const id = await ask('ID peserta yang dihapus (PRT-...): ');
    if (!id) return;
    const r = await makeRequest(`/v2/participants/${encodeURIComponent(id)}`, { method: 'DELETE' });
    console.log(r.ok
      ? `\nSUKSES [Status 200 OK]: ${r.data.message}`
      : `\n[ERROR ${r.statusCode}]: ${r.errorMessage || r.data?.message || 'Gagal menghapus peserta.'}`);
  }
}

// Halaman login: wajib berhasil sebelum menu tampil. Kosongkan username untuk keluar.
async function halamanLogin() {
  while (!sesi) {
    console.log('\n==============================');
    console.log('   LOGIN - SISTEM EVENT & CUACA');
    console.log('==============================');
    console.log('(Kosongkan username lalu Enter untuk keluar)');
    const username = await ask('Username : ');
    if (!username) {
      console.log('\nTerima kasih. Program client dihentikan.\n');
      rl.close();
      process.exit(0);
    }
    const password = await ask('Password : ');
    if (!password) {
      console.log('\nPassword wajib diisi.');
      continue;
    }

    const result = await makeRequest('/api/login', {
      method: 'POST',
      body: JSON.stringify({ username, password })
    });

    if (!result.ok) {
      console.log(`\n[LOGIN GAGAL ${result.statusCode}]: ${result.errorMessage || result.data?.message || 'Login gagal.'}`);
      continue;
    }

    sesi = { token: result.data.token, user: result.data.user };
    console.log(`\nSUKSES: ${result.data.message}`);
    console.log(` Token berlaku ${result.data.expiresIn / 60} menit`);
    console.log(sesi.user.role === 'editor'
      ? ' Hak akses: lihat, tambah, ubah (hapus hanya untuk admin)'
      : ' Hak akses: lihat, tambah, ubah, hapus');
  }
}

function handleLogout() {
  console.log(`\nUser '${sesi.user.username}' telah logout.`);
  sesi = null;
}

// Menu Navigasi Utama Terminal (hanya tampil setelah login)
async function mainMenu() {
  while (true) {
    if (!sesi) await halamanLogin();

    console.log('\n  SISTEM EVENT & CUACA  ');
    console.log(` Login sebagai: ${sesi.user.username} (${sesi.user.role})`);
    console.log(' [1] Lihat Seluruh Jadwal Kegiatan ');
    console.log(' [2] Cari Kegiatan Berdasarkan ID ');
    console.log(' [3] Tambah Jadwal Kegiatan Baru ');
    console.log(' [4] Perbarui Data Kegiatan ');
    console.log(' [5] Hapus Jadwal Kegiatan');
    console.log(' [6] Kelola Peserta Kegiatan');
    console.log(' [7] Logout');
    console.log(' [8] Keluar');

    const choice = await ask('Pilih menu (1-8): ');

    switch (choice) {
      case '1':
        await handleListEvents();
        break;
      case '2':
        await handleGetEventById();
        break;
      case '3':
        await handleCreateEvent();
        break;
      case '4':
        await handleUpdateEvent();
        break;
      case '5':
        await handleDeleteEvent();
        break;
      case '6':
        await handlePeserta();
        break;
      case '7':
        handleLogout();
        break;
      case '8':
        console.log('\nTerima kasih. Program client dihentikan.\n');
        rl.close();
        process.exit(0);
      default:
        console.log('Pilihan tidak valid. Silakan pilih angka 1 sampai 8.');
    }
  }
}

// Menjalankan client console
mainMenu();
