/**
 * Memperkaya data event dengan DUA public API (Open-Meteo + Nominatim).
 * Dipanggil paralel dan TIDAK PERNAH melempar error: bila salah satu lambat / gagal,
 * server tetap berjalan dan event tetap tersimpan (field terkait bernilai null + alasan).
 */
const { fetchWeatherAnalysis } = require('./weatherService');
const { fetchLocationInfo } = require('./geoService');

const alasan = (r) => {
  const pesan = String((r.reason && r.reason.message) || r.reason);
  return (r.reason && r.reason.name === 'TimeoutError') || /timeout|aborted/i.test(pesan)
    ? 'Public API tidak merespons tepat waktu (timeout)'
    : pesan;
};

async function perkaya(latitude, longitude) {
  const [cuaca, lokasi] = await Promise.allSettled([
    fetchWeatherAnalysis(latitude, longitude),
    fetchLocationInfo(latitude, longitude)
  ]);
  return {
    weatherAnalysis: cuaca.status === 'fulfilled' ? cuaca.value : null,
    weatherError: cuaca.status === 'fulfilled' ? null : alasan(cuaca),
    locationInfo: lokasi.status === 'fulfilled' ? lokasi.value : null,
    locationError: lokasi.status === 'fulfilled' ? null : alasan(lokasi)
  };
}

module.exports = { perkaya };
