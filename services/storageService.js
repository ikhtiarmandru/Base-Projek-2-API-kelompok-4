const fs = require('fs');
const path = require('path');

const DATA_DIR = path.join(__dirname, '..', 'data');
const DATA_FILE = path.join(DATA_DIR, 'events.json');

// Pastikan direktori dan file data tersedia saat server inisialisasi
function initStorage() {
  if (!fs.existsSync(DATA_DIR)) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
  }
  if (!fs.existsSync(DATA_FILE)) {
    fs.writeFileSync(DATA_FILE, JSON.stringify([], null, 2), 'utf-8');
  }
}

// Membaca seluruh data event dari file JSON
function getAllEvents() {
  initStorage();
  try {
    const rawData = fs.readFileSync(DATA_FILE, 'utf-8');
    return JSON.parse(rawData || '[]');
  } catch (err) {
    console.error('[Storage Error] Gagal membaca file JSON:', err.message);
    return [];
  }
}

// Menyimpan data array event ke file JSON
function saveAllEvents(events) {
  initStorage();
  try {
    fs.writeFileSync(DATA_FILE, JSON.stringify(events, null, 2), 'utf-8');
    return true;
  } catch (err) {
    console.error('[Storage Error] Gagal menyimpan ke file JSON:', err.message);
    return false;
  }
}

// Mengambil satu event berdasarkan ID
function getEventById(id) {
  const events = getAllEvents();
  return events.find(e => String(e.id) === String(id)) || null;
}

// Menambahkan event baru
function createEvent(eventData) {
  const events = getAllEvents();
  events.push(eventData);
  saveAllEvents(events);
  return eventData;
}

// Memperbarui event berdasarkan ID
function updateEvent(id, updateData) {
  const events = getAllEvents();
  const index = events.findIndex(e => String(e.id) === String(id));
  if (index === -1) return null;

  // Gabungkan data lama dengan perubahan baru, pertahankan id dan createdAt
  const updatedEvent = {
    ...events[index],
    ...updateData,
    id: events[index].id,
    createdAt: events[index].createdAt,
    updatedAt: new Date().toISOString()
  };

  events[index] = updatedEvent;
  saveAllEvents(events);
  return updatedEvent;
}

// Menghapus event berdasarkan ID
function deleteEvent(id) {
  const events = getAllEvents();
  const index = events.findIndex(e => String(e.id) === String(id));
  if (index === -1) return false;

  events.splice(index, 1);
  saveAllEvents(events);
  return true;
}

// ---------- Resource kedua: participants (relasi ke events via eventId) ----------
const PARTICIPANT_FILE = path.join(DATA_DIR, 'participants.json');

function getAllParticipants() {
  initStorage();
  if (!fs.existsSync(PARTICIPANT_FILE)) return [];
  try {
    return JSON.parse(fs.readFileSync(PARTICIPANT_FILE, 'utf-8') || '[]');
  } catch (err) {
    console.error('[Storage Error] Gagal membaca participants.json:', err.message);
    return [];
  }
}

function saveAllParticipants(list) {
  initStorage();
  fs.writeFileSync(PARTICIPANT_FILE, JSON.stringify(list, null, 2), 'utf-8');
}

function getParticipantById(id) {
  return getAllParticipants().find(p => String(p.id) === String(id)) || null;
}

function getParticipantsByEvent(eventId) {
  return getAllParticipants().filter(p => String(p.eventId) === String(eventId));
}

function createParticipant(data) {
  const list = getAllParticipants();
  list.push(data);
  saveAllParticipants(list);
  return data;
}

function updateParticipant(id, changes) {
  const list = getAllParticipants();
  const i = list.findIndex(p => String(p.id) === String(id));
  if (i === -1) return null;
  list[i] = { ...list[i], ...changes, id: list[i].id, eventId: list[i].eventId, updatedAt: new Date().toISOString() };
  saveAllParticipants(list);
  return list[i];
}

function deleteParticipant(id) {
  const list = getAllParticipants();
  const i = list.findIndex(p => String(p.id) === String(id));
  if (i === -1) return false;
  list.splice(i, 1);
  saveAllParticipants(list);
  return true;
}

// Menghapus seluruh peserta milik sebuah event (dipakai saat event dihapus)
function deleteParticipantsByEvent(eventId) {
  const list = getAllParticipants();
  const sisa = list.filter(p => String(p.eventId) !== String(eventId));
  saveAllParticipants(sisa);
  return list.length - sisa.length;
}

module.exports = {
  getAllParticipants,
  getParticipantById,
  getParticipantsByEvent,
  createParticipant,
  updateParticipant,
  deleteParticipant,
  deleteParticipantsByEvent,
  initStorage,
  getAllEvents,
  getEventById,
  createEvent,
  updateEvent,
  deleteEvent
};
