/**
 * Lapisan logika bisnis + validasi yang DIPAKAI BERSAMA oleh REST (/v1, /v2) dan GraphQL,
 * sehingga aturan pemeriksaan data selalu sama di semua antarmuka.
 */
const storage = require('./storageService');
const { perkaya } = require('./enrichService');
const { buatError } = require('./authService');

// ---------- validasi ----------
function validasiTanggal(date) {
  if (typeof date !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(date) || isNaN(Date.parse(date))) {
    throw buatError(400, 'Tanggal harus berformat YYYY-MM-DD yang valid.');
  }
  return date;
}

function validasiKoordinat(latitude, longitude) {
  const lat = parseFloat(latitude);
  const lon = parseFloat(longitude);
  if (isNaN(lat) || isNaN(lon) || lat < -90 || lat > 90 || lon < -180 || lon > 180) {
    throw buatError(400, 'Nilai latitude (-90 s/d 90) dan longitude (-180 s/d 180) harus berupa angka valid.');
  }
  return { lat, lon };
}

function validasiTeks(nilai, namaField) {
  if (typeof nilai !== 'string' || !nilai.trim()) {
    throw buatError(400, `Field ${namaField} wajib diisi (teks tidak kosong).`);
  }
  return nilai.trim();
}

function validasiEmail(email) {
  const e = validasiTeks(email, 'email');
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(e)) throw buatError(400, 'Format email tidak valid.');
  return e.toLowerCase();
}

// ---------- events ----------
function daftarEvent() {
  return storage.getAllEvents();
}

function ambilEvent(id) {
  const event = storage.getEventById(id);
  if (!event) throw buatError(404, `Event dengan ID '${id}' tidak ditemukan.`);
  return event;
}

async function buatEvent({ name, location, latitude, longitude, date }) {
  if (!name || !location || latitude === undefined || longitude === undefined || !date) {
    throw buatError(400, 'Field name, location, latitude, longitude, dan date wajib diisi.');
  }
  const { lat, lon } = validasiKoordinat(latitude, longitude);
  const event = {
    id: `EVT-${Date.now()}`,
    name: validasiTeks(String(name), 'name'),
    location: validasiTeks(String(location), 'location'),
    coordinates: { latitude: lat, longitude: lon },
    eventDate: validasiTanggal(date),
    ...(await perkaya(lat, lon)), // dua public API, tidak pernah melempar error
    createdAt: new Date().toISOString()
  };
  return storage.createEvent(event);
}

async function ubahEvent(id, { name, location, date, latitude, longitude }) {
  const lama = ambilEvent(id);
  const perubahan = {};
  if (name !== undefined) perubahan.name = validasiTeks(String(name), 'name');
  if (location !== undefined) perubahan.location = validasiTeks(String(location), 'location');
  if (date !== undefined) perubahan.eventDate = validasiTanggal(date);

  if (latitude !== undefined || longitude !== undefined) {
    const { lat, lon } = validasiKoordinat(
      latitude !== undefined ? latitude : lama.coordinates.latitude,
      longitude !== undefined ? longitude : lama.coordinates.longitude
    );
    perubahan.coordinates = { latitude: lat, longitude: lon };
    Object.assign(perubahan, await perkaya(lat, lon));
  }
  if (Object.keys(perubahan).length === 0) {
    throw buatError(400, 'Tidak ada field yang diubah. Kirim minimal satu field.');
  }
  return storage.updateEvent(id, perubahan);
}

function hapusEvent(id) {
  ambilEvent(id);
  storage.deleteParticipantsByEvent(id); // peserta ikut terhapus (integritas relasi)
  storage.deleteEvent(id);
}

// ---------- participants ----------
function daftarPeserta(eventId) {
  if (eventId) {
    ambilEvent(eventId);
    return storage.getParticipantsByEvent(eventId);
  }
  return storage.getAllParticipants();
}

function ambilPeserta(id) {
  const p = storage.getParticipantById(id);
  if (!p) throw buatError(404, `Peserta dengan ID '${id}' tidak ditemukan.`);
  return p;
}

function emailSudahAda(eventId, email, kecualiId) {
  return storage.getParticipantsByEvent(eventId)
    .some((p) => p.email === email && String(p.id) !== String(kecualiId));
}

function buatPeserta({ eventId, name, email }) {
  if (!eventId) throw buatError(400, 'Field eventId, name, dan email wajib diisi.');
  ambilEvent(eventId); // 404 bila event tidak ada
  const nama = validasiTeks(name, 'name');
  const mail = validasiEmail(email);
  if (emailSudahAda(eventId, mail)) {
    throw buatError(409, `Email '${mail}' sudah terdaftar pada event ini.`);
  }
  return storage.createParticipant({
    id: `PRT-${Date.now()}-${Math.floor(Math.random() * 1000)}`,
    eventId: String(eventId),
    name: nama,
    email: mail,
    createdAt: new Date().toISOString()
  });
}

function ubahPeserta(id, { name, email }) {
  const lama = ambilPeserta(id);
  const perubahan = {};
  if (name !== undefined) perubahan.name = validasiTeks(name, 'name');
  if (email !== undefined) {
    perubahan.email = validasiEmail(email);
    if (emailSudahAda(lama.eventId, perubahan.email, id)) {
      throw buatError(409, `Email '${perubahan.email}' sudah terdaftar pada event ini.`);
    }
  }
  if (Object.keys(perubahan).length === 0) {
    throw buatError(400, 'Tidak ada field yang diubah. Kirim name dan/atau email.');
  }
  return storage.updateParticipant(id, perubahan);
}

function hapusPeserta(id) {
  ambilPeserta(id);
  storage.deleteParticipant(id);
}

module.exports = {
  daftarEvent, ambilEvent, buatEvent, ubahEvent, hapusEvent,
  daftarPeserta, ambilPeserta, buatPeserta, ubahPeserta, hapusPeserta
};
