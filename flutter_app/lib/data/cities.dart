/// Kota-kota pilihan: dipakai di form kegiatan dan layar Cuaca.
class City {
  final String name;
  final double lat;
  final double lon;
  const City(this.name, this.lat, this.lon);
}

const kCities = [
  City('Makassar', -5.1477, 119.4327),
  City('Jakarta', -6.2088, 106.8456),
  City('Surabaya', -7.2575, 112.7521),
  City('Bandung', -6.9175, 107.6191),
  City('Yogyakarta', -7.7956, 110.3695),
  City('Denpasar', -8.6705, 115.2126),
  City('Medan', 3.5952, 98.6722),
];