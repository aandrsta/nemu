import 'dart:math';
import 'dart:typed_data';

import '../features/exploration/track.dart';

const stepsPerFind = 250, maxFinds = 3;
const areas = ['kebun embun', 'teluk kerang', 'kota lentera'];
const thresholds = [0, 2, 5];
const slots = ['jendela', 'meja', 'lantai', 'dinding'];
// Stable IDs. Append new entries without changing the order of the originals.
const items = [
  'bunga mentari',
  'jamur merah',
  'pakis kecil',
  'lukisan bukit',
  'kerang mutiara',
  'kapal kayu',
  'peti pelaut',
  'bintang laut',
  'lampu kunang-kunang',
  'jam mungil',
  'radio senja',
  'bulan sabit',
];
const stories = [
  'tadi aku hampir melewatkan bunga kecil itu. sekarang dari tempat tidur pun aku bisa melihatnya.',
  'di bawah daun lebar ada payung merah mungil. aku duduk di sana sampai embunnya kering.',
  'daun mudanya masih menggulung. besok pagi kita lihat lagi, ya?',
  'aku mencoba mengingat lengkung bukit tadi. begitu sampai di kamar, langsung kugambar.',
  'kalau kudekatkan ke telinga, aku masih bisa mendengar ombak.',
  'perahu ini kecil sekali. apa semut juga suka berlayar?',
  'di sela papan ada sedikit pasir. biar saja, itu bagian dari cerita kita.',
  'lima ujungnya mirip bintang yang kulihat dari jendela. kali ini kutemukan di tepi air.',
  'cahayanya berkedip di sela rumput. sekarang ada setitik malam di kamar kita.',
  'aku mengikuti suara tik-tik sampai ke ujung gang. ternyata ada jam sekecil telapak kakiku.',
  'kita berhenti sebentar saat radio tua itu berbunyi. ekorku masih bergoyang sejak tadi.',
  'di antara atap toko kulihat hiasan bulan. seperti senyum kecil yang bisa dibawa pulang.',
];
String dateLabel(int ms, int offset) {
  final d = DateTime.fromMillisecondsSinceEpoch(
    ms,
    isUtc: true,
  ).add(Duration(minutes: offset));
  const m = [
    'jan',
    'feb',
    'mar',
    'apr',
    'mei',
    'jun',
    'jul',
    'agu',
    'sep',
    'okt',
    'nov',
    'des',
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
  String get mode => walking ? 'jalan bersama' : 'jelajah dari rumah';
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
