/**
 * Layanan Integrasi Public API: Open-Meteo
 * Menghubungkan server langsung ke Open-Meteo Forecast API
 * Menganalisis kondisi cuaca dan menghasilkan rekomendasi keselamatan kegiatan luar ruangan.
 */

// Kamus interpretasi kode cuaca WMO (World Meteorological Organization)
function interpretWmoCode(code) {
  const table = {
    0: 'Cerah / Langit Bersih',
    1: 'Sebagian Besar Cerah',
    2: 'Cerah Berawan',
    3: 'Mendung Berawan Tebal',
    45: 'Berkabut',
    48: 'Kabut Tebal Mengembun',
    51: 'Gerimis Ringan',
    53: 'Gerimis Sedang',
    55: 'Gerimis Lebat',
    61: 'Hujan Ringan',
    63: 'Hujan Sedang',
    65: 'Hujan Lebat',
    71: 'Salju Ringan',
    73: 'Salju Sedang',
    75: 'Salju Lebat',
    80: 'Hujan Curah Ringan',
    81: 'Hujan Curah Sedang',
    82: 'Hujan Curah Sangat Lebat',
    95: 'Badai Petir',
    96: 'Badai Petir disertai Hujan Es Ringan',
    99: 'Badai Petir disertai Hujan Es Lebat'
  };

  return table[code] || `Kondisi Cuaca Kode ${code}`;
}

// Logika Analisis Keselamatan Kegiatan Outdoor (Logika Bisnis Proyek)
function evaluateSafety(weatherCode, temperature, windSpeed) {
  // Kondisi 1: Badai petir atau angin kencang ekstrem
  if (weatherCode >= 95 || windSpeed >= 35) {
    return {
      safetyStatus: 'BAHAYA - TIDAK DIREKOMENDASIKAN',
      safetyLevel: 'DANGER',
      recommendation: 'Peringatan badai/angin kencang! Sangat disarankan menunda atau memindahkan kegiatan ke dalam ruangan (indoor).'
    };
  }

  // Kondisi 2: Hujan lebat atau gerimis terus-menerus
  if ((weatherCode >= 51 && weatherCode <= 82) || windSpeed >= 25) {
    return {
      safetyStatus: 'WASPADA - POTENSI HUJAN',
      safetyLevel: 'WARNING',
      recommendation: 'Cuaca berpotensi basah. Wajib sediakan tenda beratap rapat, jas hujan cadangan, dan amankan jalur kelistrikan outdoor.'
    };
  }

  // Kondisi 3: Suhu sangat panas
  if (temperature >= 35) {
    return {
      safetyStatus: 'WASPADA - SUHU EKSTREM PANAS',
      safetyLevel: 'WARNING',
      recommendation: 'Suhu lingkungan sangat tinggi. Sediakan pasokan air mineral yang cukup dan tempat istirahat teduh untuk mencegah dehidrasi.'
    };
  }

  // Kondisi 4: Cuaca optimal / bersahabat
  return {
    safetyStatus: 'AMAN - KONDISI BAIK',
    safetyLevel: 'SAFE',
    recommendation: 'Cuaca kondusif dan bersahabat untuk kegiatan outdoor. Tetap bawa perlengkapan standar.'
  };
}

/**
 * Memanggil Public API Open-Meteo secara asinkron dari sisi server
 * @param {number} latitude
 * @param {number} longitude
 * @returns {Promise<Object>} Data cuaca terolah + status kelayakan
 */
async function fetchWeatherAnalysis(latitude, longitude) {
  const base = process.env.OPEN_METEO_URL || 'https://api.open-meteo.com/v1/forecast';
  const url = `${base}?latitude=${latitude}&longitude=${longitude}&current_weather=true`;
  const timeoutMs = Number(process.env.PUBLIC_API_TIMEOUT_MS) || 4000;

  try {
    const response = await fetch(url, {
      headers: {
        'Accept': 'application/json',
        'User-Agent': 'NodeJS-University-API-Project/1.0'
      },
      signal: AbortSignal.timeout(timeoutMs) // jangan menunggu selamanya bila API lambat
    });

    if (!response.ok) {
      throw new Error(`Open-Meteo API merespon dengan status: ${response.status}`);
    }

    const data = await response.json();
    const current = data.current_weather;

    if (!current) {
      throw new Error('Data cuaca saat ini tidak tersedia dari respon Open-Meteo');
    }

    const weatherDescription = interpretWmoCode(current.weathercode);
    const safety = evaluateSafety(current.weathercode, current.temperature, current.windspeed);

    // Kembalikan objek data yang telah diproses secara komprehensif
    return {
      fetchedAt: new Date().toISOString(),
      temperature: current.temperature,
      temperatureUnit: '°C',
      windSpeed: current.windspeed,
      windSpeedUnit: 'km/h',
      weatherCode: current.weathercode,
      weatherDescription,
      safetyStatus: safety.safetyStatus,
      safetyLevel: safety.safetyLevel,
      recommendation: safety.recommendation
    };
  } catch (err) {
    console.error('[Open-Meteo Service Error]:', err.message);
    throw new Error(`Gagal mengambil data dari Open-Meteo API: ${err.message}`);
  }
}

module.exports = {
  fetchWeatherAnalysis,
  interpretWmoCode,
  evaluateSafety
};
