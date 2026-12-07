import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/sky_widgets.dart';

/// Tab Profil: data akun, alamat server, dan tombol keluar.
class ProfileScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback onLogout;
  const ProfileScreen({super.key, required this.user, required this.onLogout});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notif = true; // pengaturan tampilan saja (belum terhubung ke server)

  Future<void> _editServer() async {
    final c = TextEditingController(text: ApiService.instance.baseUrl);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Alamat server'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.url,
          decoration: appInput('URL server', icon: Icons.dns_rounded),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    c.dispose();
    if (result == null || !mounted) return;
    if (!result.startsWith('http')) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Alamat harus diawali http:// atau https://')));
      return;
    }
    setState(() => ApiService.instance.baseUrl = result.replaceAll(RegExp(r'/+$'), ''));
  }

  Widget _row(IconData icon, String label, String value,
      {Widget? trailing, VoidCallback? onTap, bool last = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFE3EFF8))),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: AppColors.skyTint, borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 18, color: AppColors.skyDeep),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.inkSoft, fontWeight: FontWeight.w600)),
                  Text(value,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _section(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: cardDecoration(22),
      child: Column(children: children),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Column(
      children: [
        SkyHeader(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.sunsetGold, AppColors.sunset],
                    ),
                    border: Border.all(color: Colors.white.withAlpha(215), width: 3),
                    boxShadow: const [
                      BoxShadow(color: Color(0x2E000000), blurRadius: 20, offset: Offset(0, 8)),
                    ],
                  ),
                  child: Text(
                    u.username.isEmpty ? '?' : u.username[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 12),
                Text(u.username,
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                HeaderPill(
                  icon: Icons.shield_outlined,
                  text: u.isAdmin ? 'Administrator' : u.role,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
            children: [
              _section([
                _row(Icons.person_rounded, 'Username', u.username),
                _row(Icons.shield_outlined, 'Peran', u.isAdmin ? 'Administrator' : u.role),
                _row(Icons.badge_outlined, 'ID pengguna', '${u.id}', last: true),
              ]),
              const SizedBox(height: 14),
              _section([
                _row(
                  Icons.dns_rounded,
                  'Alamat server',
                  ApiService.instance.baseUrl,
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
                  onTap: _editServer,
                ),
                _row(
                  Icons.notifications_none_rounded,
                  'Notifikasi cuaca buruk',
                  _notif ? 'Aktif' : 'Nonaktif',
                  trailing: Switch(
                    value: _notif,
                    activeColor: AppColors.skyDeep,
                    onChanged: (v) => setState(() => _notif = v),
                  ),
                  last: true,
                ),
              ]),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFA32D2D)),
                label: const Text('Keluar dari akun',
                    style: TextStyle(color: Color(0xFFA32D2D), fontWeight: FontWeight.w800)),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  side: const BorderSide(color: Color(0xFFD6DEE9), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text('SkyPlan v1.0.0 - Kelompok 4',
                    style: TextStyle(fontSize: 11.5, color: AppColors.inkSoft)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}