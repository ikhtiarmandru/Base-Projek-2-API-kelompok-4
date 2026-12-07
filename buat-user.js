// Membuat user baru (admin / editor) dengan password ter-hash (scrypt + salt).
// Cara pakai: node buat-user.js <username> <password> <admin|editor>
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { hashPassword, USER_FILE } = require('./services/authService');

const ROLE_SAH = ['admin', 'editor'];
const [username, password, role] = process.argv.slice(2);

if (!username || !password || !ROLE_SAH.includes(role)) {
  console.log('Cara pakai: node buat-user.js <username> <password> <admin|editor>');
  process.exit(1);
}

fs.mkdirSync(path.dirname(USER_FILE), { recursive: true });
let users = [];
if (fs.existsSync(USER_FILE)) {
  users = JSON.parse(fs.readFileSync(USER_FILE, 'utf8') || '[]');
}

if (users.some((u) => u.username === username)) {
  console.log(`Username ${username} sudah terdaftar`);
  process.exit(1);
}

const salt = crypto.randomBytes(16).toString('hex');
const id = users.length === 0 ? 1 : Math.max(...users.map((u) => u.id)) + 1;
users.push({ id, username, role, salt, passwordHash: hashPassword(password, salt) });

fs.writeFileSync(USER_FILE, JSON.stringify(users, null, 2));
console.log(`User ${username} dengan role ${role} berhasil dibuat`);
