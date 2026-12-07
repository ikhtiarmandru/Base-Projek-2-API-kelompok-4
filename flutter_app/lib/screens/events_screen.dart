import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/event_widgets.dart';
import '../widgets/sky_widgets.dart';

/// Tab Kegiatan: semua kegiatan yang diunggah admin, dengan filter status cuaca.
class EventsScreen extends StatefulWidget {
  final Future<List<EventModel>> future;
  final bool canDelete;
  final Future<void> Function() onRefresh;
  final void Function(EventModel) onEdit;
  final void Function(EventModel) onDelete;

  const EventsScreen({
    super.key,
    required this.future,
    required this.canDelete,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String? _filter; // null = semua, selain itu SAFE / WARNING / DANGER

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return Material(
      color: active ? Colors.white : Colors.white.withAlpha(51),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w800 : FontWeight.w700,
              color: active ? AppColors.skyDeep : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  void _showActions(EventModel e) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(e.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: AppColors.skyDeep),
                title: const Text('Ubah kegiatan'),
                onTap: () {
                  Navigator.pop(c);
                  widget.onEdit(e);
                },
              ),
              if (widget.canDelete)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFA32D2D)),
                  title: const Text('Hapus kegiatan', style: TextStyle(color: Color(0xFFA32D2D))),
                  onTap: () {
                    Navigator.pop(c);
                    widget.onDelete(e);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(AsyncSnapshot<List<EventModel>> snap, List<EventModel> shown) {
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
            onRetry: () => widget.onRefresh(),
          ),
        ],
      );
    }
    if (shown.isEmpty) {
      return ListView(
        physics: physics,
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 130),
        children: [
          StateMessage(
            icon: Icons.event_busy_rounded,
            title: 'Tidak ada kegiatan',
            message: _filter == null
                ? 'Belum ada kegiatan yang diunggah admin.'
                : 'Tidak ada kegiatan dengan status ini.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: physics,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
      itemCount: shown.length,
      itemBuilder: (c, i) => EventListTile(event: shown[i], onTap: () => _showActions(shown[i])),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EventModel>>(
      future: widget.future,
      builder: (context, snap) {
        final events = snap.data ?? const <EventModel>[];
        final stats = EventStats.from(events);
        final shown = _filter == null
            ? events
            : events.where((e) => e.weather?.safetyLevel == _filter).toList();
        return Column(
          children: [
            SkyHeader(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Daftar jadwal',
                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  const Text('Kegiatan',
                      style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Semua kegiatan yang diunggah oleh admin',
                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _chip('Semua ${stats.total}', _filter == null, () => setState(() => _filter = null)),
                        const SizedBox(width: 6),
                        _chip('Aman ${stats.safe}', _filter == 'SAFE', () => setState(() => _filter = 'SAFE')),
                        const SizedBox(width: 6),
                        _chip('Waspada ${stats.warning}', _filter == 'WARNING',
                            () => setState(() => _filter = 'WARNING')),
                        const SizedBox(width: 6),
                        _chip('Bahaya ${stats.danger}', _filter == 'DANGER',
                            () => setState(() => _filter = 'DANGER')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.sunsetDeep,
                onRefresh: widget.onRefresh,
                child: _list(snap, shown),
              ),
            ),
          ],
        );
      },
    );
  }
}