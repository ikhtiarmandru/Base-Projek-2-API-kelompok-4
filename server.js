console.log("Kelompok 4 \nNama : \n1. Ikhtiar M (F55125220044)\n2. Putri arti dinanti (F5512520048)\n3. I nyoman Bagus Aryana (F5512520047)\n4. Nazwa alirfiah bustaman (F5512520050)\n5. Nofragithos marciano maugo (F5512520064)\n");

const http = require('http');
const { URL } = require('url');
const { graphql } = require('graphql');
const storage = require('./services/storageService');
const auth = require('./services/authService');
const svc = require('./services/eventService');
const { keV1, keV2, pesertaV2 } = require('./services/serializers');
const schema = require('./graphql/schema');

const PORT = Number(process.env.PORT) || 3000;
// Tanggal penghentian (Sunset) API v1 - dikirim lewat header HTTP "Sunset"
const SUNSET_V1 = 'Wed, 30 Jun 2027 23:59:59 GMT';

// Muat .env lalu pastikan TOKEN_SECRET tersedia sebelum server berjalan
auth.muatEnv();
try {
  auth.ambilSecret();
} catch (err) {
  console.error(`[FATAL] ${err.message}`);
  process.exit(1);
}

// Inisialisasi file penyimpanan JSON
storage.initStorage();

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization, x-api-key',
  'Access-Control-Expose-Headers': 'Deprecation, Sunset, Link'
};

// Helper untuk mengirimkan respon JSON dengan HTTP Status Code yang tepat
function sendResponse(res, statusCode, data, headerTambahan = {}) {
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    ...CORS,
    ...headerTambahan
  });
  res.end(JSON.stringify(data, null, 2));
}

// Helper untuk membaca request body (Stream JSON)
function parseRequestBody(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    req.on('data', chunk => { body += chunk.toString(); });
    req.on('end', () => {
      if (!body.trim()) return resolve({});
      try {
        const parsed = JSON.parse(body);
        if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
          return reject(auth.buatError(400, 'Request Body harus berupa objek JSON.'));
        }
        resolve(parsed);
      } catch (err) {
        reject(auth.buatError(400, 'Format Request Body harus berupa JSON yang valid'));
      }
    });
    req.on('error', err => reject(err));
  });
}

const sukses = (res, kode, isi, header) =>
  sendResponse(res, kode, { status: 'success', statusCode: kode, ...isi }, header);

function metodeTidakDiizinkan(res, diizinkan, header) {
  return sendResponse(res, 405, {
    status: 'fail',
    statusCode: 405,
    message: `Method tidak diizinkan. Gunakan: ${diizinkan.join(', ')}.`
  }, { Allow: diizinkan.join(', '), ...header });
}

// Peringatan bila salah satu public API gagal/lambat (server tetap jalan)
function peringatan(e) {
  const p = [];
  if (e.weatherError) p.push(`Open-Meteo: ${e.weatherError}`);
  if (e.locationError) p.push(`Nominatim: ${e.locationError}`);
  return p.length ? { warnings: p } : {};
}

// ===================== API v1 (DEPRECATED - bentuk data lama) =====================
async function tanganiV1(req, res, pathname, query) {
  const header = {
    Deprecation: 'true',
    Sunset: SUNSET_V1,
    Link: '</v2/events>; rel="successor-version"',
    Warning: '299 - "API v1 deprecated, gunakan /v2. Sunset: 30 Jun 2027"'
  };
  if (pathname !== '/v1/events') return null;
  const method = req.method;
  const id = query.get('id');

  if (method === 'GET') {
    if (id) return sukses(res, 200, { data: keV1(svc.ambilEvent(id)) }, header);
    const semua = svc.daftarEvent();
    return sukses(res, 200, { total: semua.length, data: semua.map(keV1) }, header);
  }
  if (method === 'POST') {
    auth.wajibRole(auth.bacaPengguna(req), ['admin', 'editor']);
    const b = await parseRequestBody(req);
    const e = await svc.buatEvent(b);
    return sukses(res, 201, {
      message: 'Jadwal kegiatan berhasil dibuat.',
      data: keV1(e), ...peringatan(e)
    }, header);
  }
  if (method === 'PUT') {
    auth.wajibRole(auth.bacaPengguna(req), ['admin', 'editor']);
    if (!id) throw auth.buatError(400, 'Parameter query ?id=... wajib disertakan untuk memperbarui data event.');
    svc.ambilEvent(id);
    const b = await parseRequestBody(req);
    const e = await svc.ubahEvent(id, b);
    return sukses(res, 200, { message: `Event dengan ID '${id}' berhasil diperbarui.`, data: keV1(e), ...peringatan(e) }, header);
  }
  if (method === 'DELETE') {
    auth.wajibRole(auth.bacaPengguna(req), ['admin']);
    if (!id) throw auth.buatError(400, 'Parameter query ?id=... wajib disertakan untuk menghapus event.');
    svc.hapusEvent(id);
    return sukses(res, 200, { message: `Event dengan ID '${id}' berhasil dihapus dari penyimpanan.` }, header);
  }
  return metodeTidakDiizinkan(res, ['GET', 'POST', 'PUT', 'DELETE'], header);
}

// ===================== API v2 (bentuk data baru) =====================
async function tanganiV2(req, res, pathname, query) {
  const bagian = pathname.split('/').filter(Boolean); // ['v2', 'events', ':id', 'participants']
  if (bagian[0] !== 'v2') return null;
  const method = req.method;
  const [, sumber, id, anak] = bagian;

  // ----- /v2/events -----
  if (sumber === 'events' && !id) {
    if (method === 'GET') {
      const semua = svc.daftarEvent();
      return sukses(res, 200, { total: semua.length, data: semua.map((e) => keV2(e)) });
    }
    if (method === 'POST') {
      auth.wajibRole(auth.bacaPengguna(req), ['admin', 'editor']);
      const b = await parseRequestBody(req);
      // v2: lokasi berupa objek { name, latitude, longitude }
      if (b.location === null || typeof b.location !== 'object' || Array.isArray(b.location)) {
        throw auth.buatError(400, 'Field location harus berupa objek: { name, latitude, longitude }.');
      }
      const e = await svc.buatEvent({
        name: b.name, date: b.date,
        location: b.location.name, latitude: b.location.latitude, longitude: b.location.longitude
      });
      return sukses(res, 201, {
        message: 'Event berhasil dibuat.',
        data: keV2(e), ...peringatan(e)
      }, { Location: `/v2/events/${e.id}` });
    }
    return metodeTidakDiizinkan(res, ['GET', 'POST']);
  }

  // ----- /v2/events/:id -----
  if (sumber === 'events' && id && !anak) {
    if (method === 'GET') return sukses(res, 200, { data: keV2(svc.ambilEvent(id), { denganPeserta: true }) });
    if (method === 'PUT') {
      auth.wajibRole(auth.bacaPengguna(req), ['admin', 'editor']);
      svc.ambilEvent(id);
      const b = await parseRequestBody(req);
      const loc = b.location;
      if (loc !== undefined && (loc === null || typeof loc !== 'object' || Array.isArray(loc))) {
        throw auth.buatError(400, 'Field location harus berupa objek: { name, latitude, longitude }.');
      }
      const e = await svc.ubahEvent(id, {
        name: b.name, date: b.date,
        location: loc ? loc.name : undefined,
        latitude: loc ? loc.latitude : undefined,
        longitude: loc ? loc.longitude : undefined
      });
      return sukses(res, 200, { message: `Event '${id}' berhasil diperbarui.`, data: keV2(e), ...peringatan(e) });
    }
    if (method === 'DELETE') {
      auth.wajibRole(auth.bacaPengguna(req), ['admin']);
      svc.hapusEvent(id);
      return sukses(res, 200, { message: `Event '${id}' beserta pesertanya berhasil dihapus.` });
    }
    return metodeTidakDiizinkan(res, ['GET', 'PUT', 'DELETE']);
  }

  // ----- /v2/events/:id/participants -----
  if (sumber === 'events' && id && anak === 'participants' && bagian.length === 4) {
    if (method !== 'GET') return metodeTidakDiizinkan(res, ['GET']);
    const p = svc.daftarPeserta(id);
    return sukses(res, 200, { total: p.length, data: p.map(pesertaV2) });
  }

  // ----- /v2/participants -----
  if (sumber === 'participants' && !id) {
    if (method === 'GET') {
      const p = svc.daftarPeserta(query.get('eventId'));
      return sukses(res, 200, { total: p.length, data: p.map(pesertaV2) });
    }
    if (method === 'POST') {
      auth.wajibRole(auth.bacaPengguna(req), ['admin', 'editor']);
      const p = svc.buatPeserta(await parseRequestBody(req));
      return sukses(res, 201, { message: 'Peserta berhasil didaftarkan.', data: pesertaV2(p) }, { Location: `/v2/participants/${p.id}` });
    }
    return metodeTidakDiizinkan(res, ['GET', 'POST']);
  }

  // ----- /v2/participants/:id -----
  if (sumber === 'participants' && id && bagian.length === 3) {
    if (method === 'GET') return sukses(res, 200, { data: pesertaV2(svc.ambilPeserta(id)) });
    if (method === 'PUT') {
      auth.wajibRole(auth.bacaPengguna(req), ['admin', 'editor']);
      svc.ambilPeserta(id);
      const p = svc.ubahPeserta(id, await parseRequestBody(req));
      return sukses(res, 200, { message: `Peserta '${id}' berhasil diperbarui.`, data: pesertaV2(p) });
    }
    if (method === 'DELETE') {
      auth.wajibRole(auth.bacaPengguna(req), ['admin']);
      svc.hapusPeserta(id);
      return sukses(res, 200, { message: `Peserta '${id}' berhasil dihapus.` });
    }
    return metodeTidakDiizinkan(res, ['GET', 'PUT', 'DELETE']);
  }
  return null;
}

// ===================== GraphQL =====================
async function tanganiGraphQL(req, res) {
  if (req.method !== 'POST') return metodeTidakDiizinkan(res, ['POST']);
  const b = await parseRequestBody(req);
  if (typeof b.query !== 'string' || !b.query.trim()) {
    throw auth.buatError(400, 'Body harus memuat field "query" (string GraphQL).');
  }
  const hasil = await graphql({
    schema,
    source: b.query,
    variableValues: b.variables,
    operationName: b.operationName,
    contextValue: { pengguna: () => auth.bacaPengguna(req) }
  });

  let kode = 200;
  if (hasil.errors && hasil.errors.length) {
    const terkontrol = hasil.errors.find((e) => e.extensions && e.extensions.statusCode);
    kode = terkontrol ? terkontrol.extensions.statusCode : (hasil.data ? 200 : 400);
  }
  return sendResponse(res, kode, {
    ...(hasil.data !== undefined ? { data: hasil.data } : {}),
    ...(hasil.errors ? { errors: hasil.errors.map((e) => ({ message: e.message, extensions: e.extensions })) } : {})
  });
}

// ===================== Handler utama =====================
const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, CORS);
    return res.end();
  }

  const parsedUrl = new URL(req.url, `http://${req.headers.host || 'localhost'}`);
  const pathname = parsedUrl.pathname.replace(/\/+$/, '') || '/';
  const query = parsedUrl.searchParams;
  const method = req.method;

  try {
    // KEAMANAN LAPIS 1: seluruh request wajib membawa API key (header x-api-key)
    const aplikasi = auth.periksaApiKey(req);
    console.log(`[AUTH] ${method} ${pathname} dari aplikasi: ${aplikasi.client}`);

    // POST /api/login (admin / editor -> token JWT)
    if (pathname === '/api/login') {
      if (method !== 'POST') return metodeTidakDiizinkan(res, ['POST']);
      const body = await parseRequestBody(req);
      if (typeof body.username !== 'string' || typeof body.password !== 'string' || !body.username || !body.password) {
        throw auth.buatError(400, 'Body harus memuat username dan password.');
      }
      const hasilLogin = auth.login(body.username, body.password);
      return sukses(res, 200, { message: `Login berhasil sebagai ${hasilLogin.user.role}.`, ...hasilLogin });
    }

    if (pathname === '/graphql') return await tanganiGraphQL(req, res);

    if (pathname === '/v1/events') {
      if (await tanganiV1(req, res, pathname, query) !== null) return;
    }
    if (pathname === '/v2' || pathname.startsWith('/v2/')) {
      if (await tanganiV2(req, res, pathname, query) !== null) return;
    }
    if (pathname === '/api/events') {
      return sendResponse(res, 410, {
        status: 'fail',
        statusCode: 410,
        message: "Rute '/api/events' sudah tidak tersedia. Gunakan '/v1/events' (deprecated) atau '/v2/events'."
      });
    }

    return sendResponse(res, 404, {
      status: 'fail',
      statusCode: 404,
      message: `Rute '${method} ${pathname}' tidak ditemukan pada server ini.`
    });
  } catch (error) {
    // Error terkontrol dari validasi / lapisan keamanan (400 / 401 / 403 / 404 / 409 / 429)
    if (error.statusCode) {
      const header = pathname === '/v1/events'
        ? { Deprecation: 'true', Sunset: SUNSET_V1, Link: '</v2/events>; rel="successor-version"' }
        : {};
      return sendResponse(res, error.statusCode, {
        status: error.statusCode >= 500 ? 'error' : 'fail',
        statusCode: error.statusCode,
        message: error.message
      }, header);
    }
    console.error('[Server Internal Error]:', error);
    return sendResponse(res, 500, {
      status: 'error',
      statusCode: 500,
      message: 'Terjadi kesalahan internal pada server.',
      detail: error.message
    });
  }
});

server.listen(PORT, () => {
  console.log(`[INFO] Server HTTP aktif berjalan pada: http://localhost:${PORT}`);
  console.log(`[INFO] Penyimpanan lokal: data/events.json & data/participants.json`);
  console.log(`[INFO] Endpoint: /api/login | /v1/events (deprecated) | /v2/events, /v2/participants | /graphql`);
  console.log(`[INFO] Keamanan aktif: API key + login JWT (role admin / editor)`);
  console.log(`[INFO] Siap menerima request dari Client Console, Flutter, atau Postman.\n`);
});
