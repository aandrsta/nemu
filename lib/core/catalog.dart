import 'dart:math';
import 'dart:typed_data';

import '../features/exploration/track.dart';

const stepsPerFind = 250, maxFinds = 3;
const areas = ['Kebun Embun', 'Teluk Kerang', 'Kota Lentera'];
const thresholds = [0, 2, 5];
const slots = ['Jendela', 'Meja', 'Lantai', 'Dinding'];
// Stable IDs. Append new entries without changing the order of the originals.
const items = [
  'Bunga mentari',
  'Jamur merah',
  'Pakis kecil',
  'Lukisan bukit',
  'Kerang mutiara',
  'Kapal kayu',
  'Peti pelaut',
  'Bintang laut',
  'Lampu kunang-kunang',
  'Jam mungil',
  'Radio senja',
  'Bulan sabit',
];
const stories = [
  'Tadi aku hampir melewatkan bunga kecil itu. Sekarang dari tempat tidur pun aku bisa melihatnya.',
  'Di bawah daun lebar ada payung merah mungil. Aku duduk di sana sampai embunnya kering.',
  'Daun mudanya masih menggulung. Besok pagi kita lihat lagi, ya?',
  'Aku mencoba mengingat lengkung bukit tadi. Begitu sampai di kamar, langsung kugambar.',
  'Kalau kudekatkan ke telinga, aku masih bisa mendengar ombak.',
  'Perahu ini kecil sekali. Apa semut juga suka berlayar?',
  'Di sela papan ada sedikit pasir. Biar saja, itu bagian dari cerita kita.',
  'Lima ujungnya mirip bintang yang kulihat dari jendela. Kali ini kutemukan di tepi air.',
  'Cahayanya berkedip di sela rumput. Sekarang ada setitik malam di kamar kita.',
  'Aku mengikuti suara tik-tik sampai ke ujung gang. Ternyata ada jam sekecil telapak kakiku.',
  'Kita berhenti sebentar saat radio tua itu berbunyi. Ekorku masih bergoyang sejak tadi.',
  'Di antara atap toko kulihat hiasan bulan. Seperti senyum kecil yang bisa dibawa pulang.',
];
String dateLabel(int ms, int offset) {
  final d = DateTime.fromMillisecondsSinceEpoch(
    ms,
    isUtc: true,
  ).add(Duration(minutes: offset));
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${d.day} ${m[d.month - 1]} ${d.year} · ${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
}

typedef Data = Map<String, dynamic>;

class Trip {
  Trip(this.data, {this.route});
  final List<Fix>? route;
  bool get gps => data['gps'] == true;
  bool get review => data['review'] == true;
  double get metres => (data['metres'] as num?)?.toDouble() ?? 0;
  final Data data;
  String get id => data['id'];
  int get zone => data['zone'];
  int? get steps => data['steps'];
  bool get walking => steps != null;
  bool get paused => data['paused'];
  List<int> get tiles => List<int>.from(data['tiles']);
  List<int> get finds => List<int>.from(data['finds']);
  int get duration => data['duration'];
  int elapsed(int now) =>
      duration + (paused ? 0 : max(0, now - (data['since'] as int)));
  String get date => dateLabel(data['end'], data['offset']);
  String get story => data['story'];
  String get name => data['name'];
  String copy(int index) => '$id/$index';
  String get mode => walking ? 'Jalan bersama' : 'Jelajah dari rumah';
}

class Keepsake {
  const Keepsake(this.trip, this.index) : scan = null, png = null;
  const Keepsake.scan(this.scan, this.png) : trip = null, index = -1;
  final Trip? trip;
  final int index;
  final Data? scan;
  final Uint8List? png;
  int get item => trip?.finds[index] ?? -1;
  int get slot => scan?['slot'] ?? item % slots.length;
  String get key => scan?['id'] ?? trip!.copy(index);
  String get label => scan?['label'] ?? items[item];
  String get date => trip?.date ?? dateLabel(scan!['time'], scan!['offset']);
  String get origin => trip == null ? scan!['category'] : areas[trip!.zone];
  String? get routeId => scan?['route'];
  int? get pin => scan?['pin'];
}
