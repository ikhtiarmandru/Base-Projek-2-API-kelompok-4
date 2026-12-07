import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

const _months = ['JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES'];

/// Ringkasan jumlah kegiatan per level keselamatan.
class EventStats {
  final int total;
  final int safe;
  final int warning;
  final int danger;
  const EventStats(this.total, this.safe, this.warning, this.danger);

  factory EventStats.from(List<EventModel> events) {
    int c(String level) => events.where((e) => e.weather?.safetyLevel == level).length;
    return EventStats(events.length, c('SAFE'), c('WARNING'), c('DANGER'));
  }
}

IconData weatherIconFor(String text) {
  final t = text.toLowerCase();
  if (t.contains('petir') || t.contains('thunder')) return Icons.thunderstorm_rounded;
  if (t.contains('hujan') || t.contains('rain') || t.contains('gerimis') || t.contains('drizzle')) {
    return Icons.water_drop_rounded;
  }
  if (t.contains('berawan') || t.contains('cloud') || t.contains('mendung')) {
    return Icons.wb_cloudy_rounded;
  }
  if (t.contains('cerah') || t.contains('clear') || t.contains('sun')) return Icons.wb_sunny_rounded;
  return Icons.cloud_queue_rounded;
}

/// Lencana tanggal oranye lembut (hari + bulan).
class DateBadge extends StatelessWidget {
  final String date;
  final double width;
  const DateBadge({super.key, required this.date, this.width = 56});

  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse(date);
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.sunsetBadgeTop, AppColors.sunsetBadgeBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.sunsetBadgeBottom.withAlpha(70),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: d == null
          ? const Icon(Icons.event_rounded, color: Colors.white)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  d.day.toString().padLeft(2, '0'),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, height: 1.1),
                ),
                Text(
                  _months[d.month - 1],
                  style: const TextStyle(
                      color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                ),
              ],
            ),
    );
  }
}

class InfoPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const InfoPill({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.skyLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.skyDeep),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Label status: Aman / Waspada / Bahaya.
class SafetyPill extends StatelessWidget {
  final String? level;
  const SafetyPill({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final s = SafetyStyle.of(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: s.bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s.icon, size: 13, color: s.fg),
          const SizedBox(width: 4),
          Text(s.label, style: TextStyle(color: s.fg, fontSize: 11.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// Tampilan kosong / error dengan ikon awan.
class StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(color: AppColors.skyTint, shape: BoxShape.circle),
          child: Icon(icon, size: 40, color: AppColors.skyDeep),
        ),
        const SizedBox(height: 16),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.inkSoft, height: 1.4)),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ],
    );
  }
}

Widget _iconText(IconData icon, String text, Color iconColor,
    {Color? textColor, double size = 12.5, FontWeight weight = FontWeight.w600}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: size + 1.5, color: iconColor),
      const SizedBox(width: 4),
      Flexible(
        child: Text(text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: size, fontWeight: weight, color: textColor ?? AppColors.ink)),
      ),
    ],
  );
}

/// Kartu lengkap kegiatan (dipakai di Beranda): info, cuaca, dan status keselamatan.
class EventCard extends StatelessWidget {
  final EventModel event;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const EventCard({
    super.key,
    required this.event,
    required this.canDelete,
    required this.onEdit,
    required this.onDelete,
  });

  Widget _stat(IconData icon, Color color, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(value,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.inkSoft)),
        ],
      ),
    );
  }

  Widget _weatherPanel(WeatherAnalysis w) {
    final s = SafetyStyle.of(w.safetyLevel);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.skyBorder),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.skyLight, Colors.white],
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _stat(Icons.thermostat_rounded, AppColors.sunsetBadgeBottom,
                  '${w.temperature}${w.temperatureUnit}', 'Suhu'),
              _stat(Icons.air_rounded, AppColors.skyDeep, '${w.windSpeed} ${w.windSpeedUnit}', 'Angin'),
              _stat(weatherIconFor(w.weatherDescription), AppColors.skyDeep, w.weatherDescription,
                  'Kondisi'),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: s.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: s.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(s.icon, size: 18, color: s.fg),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(w.safetyStatus,
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: s.fg)),
                    ),
                  ],
                ),
                if (w.recommendation.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(w.recommendation, style: const TextStyle(fontSize: 12, height: 1.4)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = event.weather;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateBadge(date: event.eventDate),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.25)),
                    const SizedBox(height: 4),
                    _iconText(Icons.place_rounded, event.location, AppColors.sunsetBadgeBottom, size: 13),
                    if (event.address != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(event.address!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft)),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Menu kegiatan',
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.inkSoft),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit_outlined, size: 20),
                      SizedBox(width: 12),
                      Text('Ubah'),
                    ]),
                  ),
                  if (canDelete)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFA32D2D)),
                        SizedBox(width: 12),
                        Text('Hapus', style: TextStyle(color: Color(0xFFA32D2D))),
                      ]),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoPill(icon: Icons.calendar_today_rounded, text: event.eventDate),
              InfoPill(icon: Icons.groups_rounded, text: '${event.participantCount} peserta'),
            ],
          ),
          const SizedBox(height: 12),
          if (w != null)
            _weatherPanel(w)
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.skyLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                const Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.inkSoft),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Data cuaca belum tersedia (${event.weatherReason ?? '-'})',
                      style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5)),
                ),
              ]),
            ),
          const SizedBox(height: 8),
          Text('ID: ${event.id}', style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft)),
        ],
      ),
    );
  }
}

/// Kartu ringkas kegiatan (dipakai di tab Kegiatan).
class EventListTile extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;
  const EventListTile({super.key, required this.event, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: cardDecoration(20),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DateBadge(date: event.eventDate, width: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(event.name,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800, height: 1.25)),
                          ),
                          const SizedBox(width: 8),
                          SafetyPill(level: event.weather?.safetyLevel),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _iconText(Icons.place_rounded, event.location, AppColors.sunsetBadgeBottom),
                          _iconText(Icons.groups_rounded, '${event.participantCount} peserta',
                              AppColors.skyDeep,
                              textColor: AppColors.inkSoft),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _iconText(Icons.shield_outlined, 'Diunggah oleh admin', AppColors.inkSoft,
                          textColor: AppColors.inkSoft, size: 11.5, weight: FontWeight.w500),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}