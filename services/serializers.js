/**
 * Bentuk data (representasi) per versi API.
 *  - v1 : bentuk LAMA (Sub-CPMK 4) -> coordinates{}, eventDate, weatherAnalysis{}
 *  - v2 : BREAKING CHANGE -> location{} berisi koordinat+alamat, date, weather{} terstruktur,
 *         participantCount. Field v1 (coordinates, eventDate, weatherAnalysis) TIDAK ADA lagi.
 */
const storage = require('./storageService');

function keV1(e) {
  return {
    id: e.id,
    name: e.name,
    location: e.location,
    coordinates: e.coordinates,
    eventDate: e.eventDate,
    weatherAnalysis: e.weatherAnalysis || null,
    createdAt: e.createdAt,
    ...(e.updatedAt ? { updatedAt: e.updatedAt } : {})
  };
}

function cuacaV2(e) {
  const w = e.weatherAnalysis;
  if (!w) {
    return { available: false, reason: e.weatherError || 'Data cuaca belum tersedia' };
  }
  return {
    available: true,
    temperatureC: w.temperature,
    windSpeedKmh: w.windSpeed,
    weatherCode: w.weatherCode,
    condition: w.weatherDescription,
    safety: { level: w.safetyLevel, status: w.safetyStatus, recommendation: w.recommendation },
    fetchedAt: w.fetchedAt
  };
}

function alamatV2(e) {
  const l = e.locationInfo;
  if (!l) return { available: false, reason: e.locationError || 'Alamat belum tersedia' };
  return { available: true, displayName: l.displayName, city: l.city, state: l.state, country: l.country, source: l.source };
}

function keV2(e, { denganPeserta = false } = {}) {
  const peserta = storage.getParticipantsByEvent(e.id);
  return {
    id: e.id,
    name: e.name,
    date: e.eventDate,
    location: {
      name: e.location,
      latitude: e.coordinates.latitude,
      longitude: e.coordinates.longitude,
      address: alamatV2(e)
    },
    weather: cuacaV2(e),
    participantCount: peserta.length,
    ...(denganPeserta ? { participants: peserta.map(pesertaV2) } : {}),
    createdAt: e.createdAt,
    ...(e.updatedAt ? { updatedAt: e.updatedAt } : {})
  };
}

function pesertaV2(p) {
  return {
    id: p.id,
    eventId: p.eventId,
    name: p.name,
    email: p.email,
    createdAt: p.createdAt,
    ...(p.updatedAt ? { updatedAt: p.updatedAt } : {})
  };
}

module.exports = { keV1, keV2, pesertaV2 };
