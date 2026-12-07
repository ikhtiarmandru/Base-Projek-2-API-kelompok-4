/**
 * Layanan Integrasi Public API #2: Nominatim (OpenStreetMap) - reverse geocoding.
 * Mengubah koordinat menjadi alamat nyata, sehingga lokasi kegiatan dapat diverifikasi.
 */
async function fetchLocationInfo(latitude, longitude) {
  const base = process.env.NOMINATIM_URL || 'https://nominatim.openstreetmap.org/reverse';
  const url = `${base}?format=jsonv2&lat=${latitude}&lon=${longitude}&zoom=14&accept-language=id`;
  const timeoutMs = Number(process.env.PUBLIC_API_TIMEOUT_MS) || 4000;

  const response = await fetch(url, {
    headers: {
      'Accept': 'application/json',
      // Kebijakan Nominatim: wajib User-Agent yang jelas
      'User-Agent': 'NodeJS-University-API-Project-Kel4/1.0'
    },
    signal: AbortSignal.timeout(timeoutMs)
  });
  if (!response.ok) throw new Error(`Nominatim merespon dengan status: ${response.status}`);

  const data = await response.json();
  if (!data || data.error || !data.display_name) {
    throw new Error(data && data.error ? String(data.error) : 'Alamat tidak ditemukan untuk koordinat ini');
  }
  const a = data.address || {};
  return {
    displayName: data.display_name,
    city: a.city || a.town || a.village || a.county || null,
    state: a.state || null,
    country: a.country || null,
    source: 'Nominatim / OpenStreetMap',
    fetchedAt: new Date().toISOString()
  };
}

module.exports = { fetchLocationInfo };
