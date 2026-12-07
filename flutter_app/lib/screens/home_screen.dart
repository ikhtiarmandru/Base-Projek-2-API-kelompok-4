import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/event_widgets.dart';
import '../widgets/sky_widgets.dart';

/// Tab Beranda: sapaan, ringkasan, dan kartu kegiatan lengkap dengan cuaca.
class HomeScreen extends StatelessWidget {
  final AppUser user;
  final Future<List<EventModel>> future;
  final Future<void> Function() onRefresh;
  final void Function(EventModel) onEdit;
  final void Function(EventModel) onDelete;
  final VoidCallback onLogout;

  const HomeScreen({
    super.key,
    required this.user,
    required this.future,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
    required this.onLogout,
  });

  Widget _summaryCard(IconData icon, Color iconColor, Color bg, int value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: cardDecoration(18),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$value',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1)),
                  const SizedBox(height: 2),
                  Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(AsyncSnapshot<List<EventModel>> snap) {
    const padding = EdgeInsets.fromLTRB(16, 8, 16, 130);
    const physics = AlwaysScrollableScrollPhysics();
    if (snap.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snap.hasError) {
      return ListView(
        physics: physics,
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 130),
        children: [
          StateMessage(
            icon: Icons.cloud_off_rounded,
            title: 'Gagal memuat data',
            message: '${snap.error}',
            onRetry: () => onRefresh(),
          ),
        ],
      );
    }
    final events = snap.data!;
    if (events.isEmpty) {
      return ListView(
        physics: physics,
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 130),
        children: const [
          StateMessage(
            icon: Icons.event_busy_rounded,
            title: 'Belum ada kegiatan',
            message: 'Tekan tombol + di navbar untuk membuat jadwal.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: physics,
      padding: padding,
      itemCount: events.length,
      itemBuilder: (c, i) => EventCard(
        event: events[i],
        canDelete: user.isAdmin,
        onEdit: () => onEdit(events[i]),
        onDelete: () => onDelete(events[i]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EventModel>>(
      future: future,
      builder: (context, snap) {
        final stats = EventStats.from(snap.data ?? const <EventModel>[]);
        return Column(
          children: [
            SkyHeader(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 50),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Selamat datang,',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(user.username,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15)),
                          ],
                        ),
                      ),
                      HeaderIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: 'Muat ulang',
                        onPressed: () => onRefresh(),
                      ),
                      HeaderIconButton(
                        icon: Icons.logout_rounded,
                        tooltip: 'Keluar',
                        onPressed: onLogout,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  HeaderPill(
                    icon: user.isAdmin ? Icons.admin_panel_settings_rounded : Icons.edit_rounded,
                    text: user.isAdmin ? 'Administrator' : user.role,
                  ),
                  const SizedBox(height: 14),
                  const Text('Jadwal Kegiatan Outdoor',
                      style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            // Kartu ringkasan menimpa sebagian header.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: 34,
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 0,
                  maxHeight: 64,
                  child: Transform.translate(
                    offset: const Offset(0, -30),
                    child: SizedBox(
                      height: 64,
                      child: Row(
                        children: [
                          _summaryCard(Icons.calendar_month_rounded, AppColors.skyDeep,
                              AppColors.skyTint, stats.total, 'Kegiatan'),
                          const SizedBox(width: 10),
                          _summaryCard(Icons.check_circle_outline_rounded, const Color(0xFF146C48),
                              const Color(0xFFE3F5EC), stats.safe, 'Aman'),
                          const SizedBox(width: 10),
                          _summaryCard(Icons.warning_amber_rounded, AppColors.sunsetBadgeBottom,
                              AppColors.sunsetSoft, stats.warning + stats.danger, 'Waspada'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.sunsetDeep,
                onRefresh: onRefresh,
                child: _list(snap),
              ),
            ),
          ],
        );
      },
    );
  }
}