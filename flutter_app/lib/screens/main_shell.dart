import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import 'event_form_screen.dart';
import 'events_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'weather_screen.dart';

/// Kerangka utama: 4 tab (Beranda, Kegiatan, Cuaca, Profil) + tombol tambah di tengah navbar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final api = ApiService.instance;
  int _tab = 0;
  late Future<List<EventModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = api.getEvents();
  }

  Future<void> _refresh() async {
    final f = api.getEvents();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  void _toLogin() {
    api.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? const Color(0xFFA32D2D) : null,
    ));
  }

  Future<void> _openForm([EventModel? event]) async {
    final r = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(builder: (_) => EventFormScreen(event: event)),
    );
    if (!mounted) return;
    if (r == true) {
      _snack(event == null ? 'Kegiatan berhasil ditambahkan' : 'Kegiatan berhasil diperbarui');
      _refresh();
    } else if (r is int) {
      setState(() => _tab = r); // pindah tab lewat navbar di form
    } else if (!api.loggedIn) {
      _toLogin();
    }
  }

  Future<void> _delete(EventModel e) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Hapus kegiatan?'),
        content: Text("'${e.name}' akan dihapus permanen."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await api.deleteEvent(e.id);
      _snack('Kegiatan dihapus');
      _refresh();
    } on ApiException catch (err) {
      if (err.sessionExpired) return _toLogin();
      _snack(err.message, error: true);
    }
  }

  Future<void> _confirmLogout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Keluar'),
        content: Text("Keluar dari akun '${api.user!.username}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (yes == true) _toLogin();
  }

  @override
  Widget build(BuildContext context) {
    final user = api.user!;
    return Scaffold(
      extendBody: true,
      backgroundColor: AppColors.skyLight,
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            user: user,
            future: _future,
            onRefresh: _refresh,
            onEdit: _openForm,
            onDelete: _delete,
            onLogout: _confirmLogout,
          ),
          EventsScreen(
            future: _future,
            canDelete: user.isAdmin,
            onRefresh: _refresh,
            onEdit: _openForm,
            onDelete: _delete,
          ),
          const WeatherScreen(),
          ProfileScreen(user: user, onLogout: _confirmLogout),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        current: _tab,
        onTap: (i) => setState(() => _tab = i),
        onAdd: () => _openForm(),
      ),
    );
  }
}