import 'package:flutter/material.dart';
import '../data/cities.dart';
import '../services/weather_service.dart';
import '../theme/app_theme.dart';
import '../widgets/event_widgets.dart';
import '../widgets/sky_widgets.dart';

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _monthNames = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// Kode cuaca WMO (Open-Meteo) -> teks Indonesia.
String codeText(int c) {
  if (c == 0) return 'Cerah';
  if (c == 1) return 'Cerah berawan';
  if (c == 2) return 'Berawan sebagian';
  if (c == 3) return 'Berawan';
  if (c == 45 || c == 48) return 'Berkabut';
  if (c >= 51 && c <= 57) return 'Gerimis';
  if (c == 61 || c == 80) return 'Hujan ringan';
  if (c == 63 || c == 81) return 'Hujan sedang';
  if (c == 65 || c == 82) return 'Hujan lebat';
  if (c == 66 || c == 67) return 'Hujan beku';
  if ((c >= 71 && c <= 77) || c == 85 || c == 86) return 'Salju';
  if (c >= 95) return 'Hujan petir';
  return 'Berawan';
}

IconData codeIcon(int c) {
  if (c == 0) return Icons.wb_sunny_rounded;
  if (c <= 3) return Icons.wb_cloudy_rounded;
  if (c == 45 || c == 48) return Icons.cloud_queue_rounded;
  if ((c >= 71 && c <= 77) || c == 85 || c == 86) return Icons.ac_unit_rounded;
  if (c >= 95) return Icons.thunderstorm_rounded;
  return Icons.water_drop_rounded;
}

Color codeColor(int c) {
  if (c == 0) return AppColors.sunsetBadgeBottom;
  if (c <= 3) return AppColors.sky;
  if (c >= 95) return AppColors.cloudDark;
  return AppColors.skyDeep;
}

/// Tab Cuaca: prakiraan 7 hari (hari, tanggal, bulan, tahun, kondisi cuaca).
class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});
  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  City _city = kCities.first;
  late Future<ForecastData> _future;

  @override
  void initState() {
    super.initState();
    _future = WeatherService.fetch(_city);
  }

  Future<void> _reload() async {
    final f = WeatherService.fetch(_city);
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  void _pickCity() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Pilih lokasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            for (final c2 in kCities)
              ListTile(
                leading: Icon(Icons.place_rounded,
                    color: c2 == _city ? AppColors.sunsetBadgeBottom : AppColors.inkSoft),
                title: Text(c2.name,
                    style: TextStyle(fontWeight: c2 == _city ? FontWeight.w800 : FontWeight.w500)),
                trailing: c2 == _city ? const Icon(Icons.check_rounded, color: AppColors.skyDeep) : null,
                onTap: () {
                  Navigator.pop(c);
                  setState(() => _city = c2);
                  _reload();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _dayRow(DayForecast d, int index, bool last) {
    final dateText = '${d.date.day} ${_monthNames[d.date.month - 1]} ${d.date.year}';
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: index == 0
            ? const LinearGradient(colors: [AppColors.skyLight, Colors.white])
            : null,
        border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFE3EFF8))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 124,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(_days[d.date.weekday - 1],
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    if (index == 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                            color: AppColors.skyTint, borderRadius: BorderRadius.circular(10)),
                        child: const Text('Hari ini',
                            style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.skyDeep)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 1),
                Text(dateText, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Icon(codeIcon(d.code), size: 24, color: codeColor(d.code)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(codeText(d.code),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          Text.rich(
            TextSpan(
              text: '${d.max.round()}°',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              children: [
                TextSpan(
                  text: ' / ${d.min.round()}°',
                  style: const TextStyle(color: AppColors.inkSoft, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ForecastData>(
      future: _future,
      builder: (context, snap) {
        final data = snap.data;
        return Column(
          children: [
            SkyHeader(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Prakiraan 7 hari',
                      style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  const Text('Cuaca',
                      style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  HeaderPill(icon: Icons.place_rounded, text: _city.name, onTap: _pickCity),
                  const SizedBox(height: 14),
                  if (data != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text('${data.temperature.round()}°',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, height: 1)),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(codeText(data.code),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(Icons.air_rounded, size: 14, color: Colors.white),
                                const SizedBox(width: 5),
                                Text('Angin ${data.windSpeed.round()} km/h',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    const SizedBox(height: 44),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.sunsetDeep,
                onRefresh: _reload,
                child: _body(snap),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<ForecastData> snap) {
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
            title: 'Cuaca tidak tersedia',
            message: '${snap.error}',
            onRetry: () => _reload(),
          ),
        ],
      );
    }
    final days = snap.data!.days;
    return ListView(
      physics: physics,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
      children: [
        Container(
          decoration: cardDecoration(22),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Text('7 hari ke depan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              for (var i = 0; i < days.length; i++) _dayRow(days[i], i, i == days.length - 1),
            ],
          ),
        ),
      ],
    );
  }
}