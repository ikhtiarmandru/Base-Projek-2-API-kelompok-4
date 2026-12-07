const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const USER_FILE = path.join(__dirname, '..', 'data', 'users.json');
const KEY_FILE = path.join(__dirname, '..', 'data', 'api-keys.json');

const MASA_TOKEN = 3600; // detik (1 jam)
const BATAS_GAGAL_LOGIN = 3;
const DURASI_BLOKIR_LOGIN = 60 * 1000; // 60 detik

// ---------- util error ----------
function buatError(statusCode, pesan) {
  const err = new Error(pesan);
  err.statusCode = statusCode;
  return err;
}

// ---------- konfigurasi (.env) ----------
// Memuat file .env sederhana (KEY=VALUE) agar `npm start` langsung jalan.
function muatEnv() {
  const file = path.join(__dirname, '..', '.env');
  if (!fs.existsSync(file)) return;
  for (const baris of fs.readFileSync(file, 'utf8').split(/\r?\n/)) {
    const m = baris.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$/);
    if (m && process.env[m[1]] === undefined) {
      process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
    }
  }
}

function ambilSecret() {
  const secret = process.env.TOKEN_SECRET;
  if (!secret) {
    throw new Error('TOKEN_SECRET belum diatur. Salin .env.example menjadi .env lalu isi nilainya.');
  }
  return secret;
}

function bacaJSON(file) {
  if (!fs.existsSync(file)) return [];
  return JSON.parse(fs.readFileSync(file, 'utf8') || '[]');
}

// ---------- password (scrypt + salt) ----------
function samaAman(a, b) {
  const x = Buffer.from(a);
  const y = Buffer.from(b);
  return x.length === y.length && crypto.timingSafeEqual(x, y);
}

function hashPassword(password, salt) {
  return crypto.scryptSync(password, salt, 32).toString('hex');
}

function passwordCocok(password, user) {
  return samaAman(hashPassword(password, user.salt), user.passwordHash);
}

// ---------- token (JWT HS256) ----------
function keBase64Url(data) {
  return Buffer.from(JSON.stringify(data)).toString('base64url');
}

function tandaTangan(teks) {
  return crypto.createHmac('sha256', ambilSecret()).update(teks).digest('base64url');
}

function buatToken(user) {
  const header = keBase64Url({ alg: 'HS256', typ: 'JWT' });
  const payload = keBase64Url({
    sub: String(user.id),
    username: user.username,
    role: user.role,
    exp: Math.floor(Date.now() / 1000) + MASA_TOKEN
  });
  return `${header}.${payload}.${tandaTangan(`${header}.${payload}`)}`;
}

function bacaToken(token) {
  const bagian = token.split('.');
  if (bagian.length !== 3) throw buatError(401, 'Format token tidak valid');

  const [header, payload, ttd] = bagian;
  if (!samaAman(ttd, tandaTangan(`${header}.${payload}`))) {
    throw buatError(401, 'Tanda tangan token tidak cocok');
  }

  let isi;
  try {
    const h = JSON.parse(Buffer.from(header, 'base64url').toString('utf8'));
    if (h.alg !== 'HS256') throw new Error('alg');
    isi = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
  } catch (e) {
    throw buatError(401, 'Isi token tidak valid');
  }

  if (typeof isi.exp !== 'number' || isi.exp < Math.floor(Date.now() / 1000)) {
    throw buatError(401, 'Token sudah kedaluwarsa, silakan login kembali');
  }
  return isi;
}

// Mengembalikan data pengguna dari header Authorization, atau null bila tidak ada.
function bacaPengguna(req) {
  const nilai = req.headers['authorization'];
  if (!nilai || !nilai.startsWith('Bearer ')) return null;
  return bacaToken(nilai.slice(7));
}

function wajibLogin(pengguna) {
  if (!pengguna) {
    throw buatError(401, 'Anda belum login. Kirim token melalui header Authorization: Bearer <token>');
  }
  return pengguna;
}

function wajibRole(pengguna, roleYangBoleh) {
  wajibLogin(pengguna);
  if (!roleYangBoleh.includes(pengguna.role)) {
    throw buatError(403, `Role '${pengguna.role}' tidak berhak melakukan tindakan ini. Dibutuhkan: ${roleYangBoleh.join(' / ')}`);
  }
  return pengguna;
}

// ---------- API key ----------
function periksaApiKey(req) {
  const kunci = req.headers['x-api-key'];
  if (!kunci) {
    throw buatError(401, 'API key tidak disertakan. Kirim melalui header x-api-key');
  }
  const pemilik = bacaJSON(KEY_FILE).find((k) => k.key === kunci);
  if (!pemilik) throw buatError(401, 'API key tidak dikenal');
  return pemilik;
}

// ---------- login + pembatasan percobaan ----------
const percobaanLogin = new Map();

function login(username, password) {
  const sekarang = Date.now();
  const catatan = percobaanLogin.get(username);

  if (catatan && catatan.diblokirSampai) {
    if (sekarang < catatan.diblokirSampai) {
      const sisa = Math.ceil((catatan.diblokirSampai - sekarang) / 1000);
      throw buatError(429, `Terlalu banyak percobaan login. Coba lagi dalam ${sisa} detik`);
    }
    percobaanLogin.delete(username);
  }

  const user = bacaJSON(USER_FILE).find((u) => u.username === username);
  // scrypt tetap dihitung walau user tidak ada, agar waktu respons seragam
  const cocok = user
    ? passwordCocok(password, user)
    : (hashPassword(password, 'tidak-ada'), false);

  if (!cocok) {
    const data = percobaanLogin.get(username) || { gagal: 0, diblokirSampai: 0 };
    data.gagal += 1;
    percobaanLogin.set(username, data);

    if (data.gagal >= BATAS_GAGAL_LOGIN) {
      data.diblokirSampai = Date.now() + DURASI_BLOKIR_LOGIN;
      throw buatError(429, 'Login ditolak selama 60 detik karena 3 kali gagal berturut-turut');
    }
    throw buatError(401, `Username atau password salah. Sisa percobaan sebelum diblokir: ${BATAS_GAGAL_LOGIN - data.gagal}`);
  }

  percobaanLogin.delete(username);
  return {
    token: buatToken(user),
    tokenType: 'Bearer',
    expiresIn: MASA_TOKEN,
    user: { id: user.id, username: user.username, role: user.role }
  };
}

module.exports = {
  buatError,
  muatEnv,
  ambilSecret,
  hashPassword,
  bacaPengguna,
  wajibLogin,
  wajibRole,
  periksaApiKey,
  login,
  USER_FILE,
  KEY_FILE
};
