import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/cities.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/sky_widgets.dart';

/// Form tambah (event == null) atau ubah kegiatan.
/// pop(true) = berhasil disimpan, pop(false) = sesi habis, pop(int) = pindah ke tab lewat navbar.
class EventFormScreen extends StatefulWidget {
  final EventModel? event;
  const EventFormScreen({super.key, this.event});
  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _date;
  late final TextEditingController _lat;
  late final TextEditingController _lon;
  bool _loading = false;
  String? _error;
  String? _cityPicked;

  bool get _edit => widget.event != null;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _name = TextEditingController(text: e?.name ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _date = TextEditingController(text: e?.eventDate ?? '');
    _lat = TextEditingController(text: e?.latitude.toString() ?? '');
    _lon = TextEditingController(text: e?.longitude.toString() ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _location, _date, _lat, _lon]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_date.text) ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (d != null) _date.text = DateFormat('yyyy-MM-dd').format(d);
  }

  void _pickCity(City c) {
    _cityPicked = c.name;
    _lat.text = c.lat.toString();
    _lon.text = c.lon.toString();
    if (_location.text.trim().isEmpty) _location.text = c.name;
  }

  String? _coord(String? v, double min, double max) {
    final n = double.tryParse((v ?? '').trim());
    if (n == null) return 'Harus berupa angka';
    if (n < min || n > max) return 'Rentang $min s/d $max';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ApiService.instance;
    try {
      if (_edit) {
        await api.updateEvent(
          widget.event!.id,
          name: _name.text.trim(),
          location: _location.text.trim(),
          date: _date.text.trim(),
          latitude: double.parse(_lat.text.trim()),
          longitude: double.parse(_lon.text.trim()),
        );
      } else {
        await api.createEvent(
          name: _name.text.trim(),
          location: _location.text.trim(),
          latitude: double.parse(_lat.text.trim()),
          longitude: double.parse(_lon.text.trim()),
          date: _date.text.trim(),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (e.sessionExpired && mounted) return Navigator.of(context).pop(false);
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _sectionTitle(IconData icon, Color bg, Color fg, String text) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 17, color: fg),
        ),
        const SizedBox(width: 10),
        Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: AppColors.skyLight,
      bottomNavigationBar: AppBottomNav(
        current: -1,
        addActive: true,
        onTap: (i) => Navigator.of(context).pop(i),
        onAdd: () {},
      ),
      body: Column(
        children: [
          SkyHeader(
            padding: const EdgeInsets.fromLTRB(12, 12, 20, 26),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Material(
                    color: Colors.white.withAlpha(51),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kegiatan outdoor',
                          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                      Text(_edit ? 'Ubah Kegiatan' : 'Tambah Kegiatan',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.15)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _sectionTitle(Icons.flag_outlined, AppColors.sunsetSoft,
                              AppColors.sunsetText, 'Informasi kegiatan'),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _name,
                            decoration: appInput('Nama kegiatan', icon: Icons.flag_outlined),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _location,
                            decoration: appInput('Lokasi / tempat', icon: Icons.place_outlined),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _date,
                            readOnly: true,
                            onTap: _pickDate,
                            decoration:
                                appInput('Tanggal (YYYY-MM-DD)', icon: Icons.calendar_month_outlined),
                            validator: (v) => (v == null || v.isEmpty) ? 'Pilih tanggal' : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _sectionTitle(Icons.place_outlined, AppColors.skyTint, AppColors.skyDeep,
                              'Koordinat lokasi'),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final c in kCities)
                                ActionChip(
                                  label: Text(c.name),
                                  labelStyle: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: _cityPicked == c.name ? FontWeight.w800 : FontWeight.w700,
                                    color: _cityPicked == c.name
                                        ? AppColors.sunsetText
                                        : AppColors.skyDeep,
                                  ),
                                  backgroundColor:
                                      _cityPicked == c.name ? AppColors.sunsetSoft : AppColors.skyLight,
                                  side: BorderSide(
                                    color: _cityPicked == c.name
                                        ? AppColors.sunsetBadgeBottom
                                        : AppColors.skyBorder,
                                  ),
                                  shape: const StadiumBorder(),
                                  onPressed: () => setState(() => _pickCity(c)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(children: [
                            Expanded(
                              child: TextFormField(
                                controller: _lat,
                                keyboardType:
                                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                                decoration: appInput('Latitude'),
                                validator: (v) => _coord(v, -90, 90),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _lon,
                                keyboardType:
                                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                                decoration: appInput('Longitude'),
                                validator: (v) => _coord(v, -180, 180),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF3FA),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.cloud_queue_rounded, size: 18, color: Color(0xFF4A5B78)),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Analisis cuaca diambil otomatis dari Open-Meteo oleh server.',
                                    style: TextStyle(fontSize: 12, color: Color(0xFF4A5B78), height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBE3E3),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFF0B4B4)),
                        ),
                        child: Text(_error!, style: const TextStyle(color: Color(0xFFA32D2D))),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SunsetButton(
                      label: _edit ? 'SIMPAN PERUBAHAN' : 'SIMPAN KEGIATAN',
                      icon: Icons.save_outlined,
                      loading: _loading,
                      onPressed: _loading ? null : _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}