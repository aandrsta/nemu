import 'package:flutter/services.dart';

// ImageNet indices in labels_without_background.txt embedded in Lite0.
const _names = <int, String>{
  1: 'Ikan mas',
  8: 'Ayam',
  15: 'Burung',
  84: 'Merak',
  88: 'Burung nuri',
  112: 'Kerang',
  117: 'Kerang',
  113: 'Siput',
  281: 'Kucing',
  282: 'Kucing',
  284: 'Kucing',
  283: 'Kucing',
  285: 'Kucing',
  309: 'Lebah',
  301: 'Kumbang',
  319: 'Capung',
  323: 'Kupu-kupu',
  327: 'Bintang laut',
  333: 'Hamster',
  388: 'Panda',
  402: 'Gitar',
  409: 'Jam',
  414: 'Ransel',
  417: 'Balon',
  418: 'Pulpen',
  429: 'Bola bisbol',
  430: 'Bola basket',
  438: 'Gelas ukur',
  440: 'Botol',
  441: 'Gelas',
  446: 'Map',
  447: 'Teropong',
  453: 'Rak buku',
  455: 'Tutup botol',
  463: 'Ember',
  470: 'Lilin',
  472: 'Perahu',
  478: 'Kardus',
  481: 'Kaset',
  487: 'Ponsel',
  488: 'Rantai',
  492: 'Peti',
  494: 'Lonceng',
  503: 'Pengocok minuman',
  504: 'Cangkir',
  505: 'Teko kopi',
  508: 'Papan ketik',
  510: 'Kapal',
  519: 'Peti',
  526: 'Meja',
  527: 'Komputer',
  528: 'Telepon',
  530: 'Jam digital',
  531: 'Jam tangan',
  532: 'Meja makan',
  541: 'Drum',
  545: 'Kipas angin',
  546: 'Gitar listrik',
  549: 'Amplop',
  550: 'Mesin kopi',
  558: 'Seruling',
  563: 'Pena',
  567: 'Wajan',
  572: 'Gelas',
  574: 'Bola golf',
  576: 'Perahu',
  587: 'Palu',
  593: 'Harmonika',
  604: 'Jam pasir',
  611: 'Teka-teki',
  613: 'Tuas permainan',
  618: 'Sendok sayur',
  619: 'Kap lampu',
  620: 'Laptop',
  629: 'Lipstik',
  631: 'Losion',
  632: 'Pengeras suara',
  633: 'Kaca pembesar',
  635: 'Kompas',
  643: 'Topeng',
  644: 'Korek api',
  647: 'Gelas ukur',
  650: 'Mikrofon',
  653: 'Kaleng susu',
  659: 'Mangkuk',
  664: 'Monitor',
  671: 'Sepeda',
  673: 'Tetikus',
  679: 'Kalung',
  681: 'Laptop',
  695: 'Gembok',
  696: 'Kuas',
  709: 'Kotak pensil',
  710: 'Rautan',
  711: 'Parfum',
  719: 'Celengan',
  720: 'Botol obat',
  721: 'Bantal',
  723: 'Kincir',
  725: 'Kendi',
  732: 'Kamera',
  737: 'Botol soda',
  738: 'Pot',
  748: 'Tas',
  754: 'Radio',
  759: 'Kamera',
  761: 'Remot',
  767: 'Penghapus',
  770: 'Sepatu',
  773: 'Tempat garam',
  774: 'Sandal',
  780: 'Kapal',
  782: 'Layar',
  784: 'Obeng',
  804: 'Botol sabun',
  805: 'Bola',
  806: 'Kaus kaki',
  809: 'Mangkuk',
  813: 'Spatula',
  814: 'Perahu',
  818: 'Lampu sorot',
  826: 'Stopwatch',
  836: 'Kacamata',
  837: 'Kacamata',
  846: 'Lampu meja',
  849: 'Teko',
  850: 'Boneka beruang',
  851: 'Televisi',
  852: 'Bola tenis',
  862: 'Obor',
  868: 'Nampan',
  872: 'Tripod',
  879: 'Payung',
  883: 'Vas',
  889: 'Biola',
  890: 'Bola voli',
  892: 'Jam dinding',
  893: 'Dompet',
  898: 'Botol air',
  899: 'Kendi',
  902: 'Peluit',
  907: 'Botol',
  909: 'Wajan',
  910: 'Sendok kayu',
  917: 'Komik',
  921: 'Buku',
  923: 'Piring',
  928: 'Es krim',
  930: 'Roti',
  937: 'Brokoli',
  947: 'Jamur',
  948: 'Apel',
  949: 'Stroberi',
  950: 'Jeruk',
  951: 'Lemon',
  953: 'Nanas',
  954: 'Pisang',
  963: 'Piza',
  967: 'Kopi',
  968: 'Cangkir',
  985: 'Bunga',
  986: 'Anggrek',
  988: 'Biji ek',
  992: 'Jamur',
  997: 'Jamur',
};
String? localName(int i) =>
    _names[i] ??
    switch (i) {
      >= 151 && <= 268 => 'Anjing',
      >= 10 && <= 24 => 'Burung',
      >= 321 && <= 326 => 'Kupu-kupu',
      >= 330 && <= 332 => 'Kelinci',
      _ => null,
    };

typedef Guesses = ({String? first, List<String> choices});
const noGuesses = (first: null, choices: <String>[]);

Guesses candidates(List<int> indices) {
  if (indices.isEmpty) return noGuesses;
  return (
    first: localName(indices.first),
    choices: indices
        .map(localName)
        .whereType<String>()
        .toSet()
        .take(3)
        .toList(),
  );
}

class Recognizer {
  const Recognizer();
  Future<Guesses> guesses(Uint8List rgb) async {
    try {
      final indices = await const MethodChannel('nemu/vision')
          .invokeListMethod<int>('classify', rgb);
      return candidates(indices ?? const []);
    } on PlatformException {
      return noGuesses;
    } on MissingPluginException {
      return noGuesses;
    }
  }
}

typedef Suggestion = ({String category, int slot, int? match});
Suggestion suggest(String value, String shape) {
  final name = value.trim().toLowerCase();
  const catalog = {
    'bunga': 0,
    'jamur': 1,
    'pakis': 2,
    'lukisan': 3,
    'kerang': 4,
    'kapal': 5,
    'perahu': 5,
    'peti': 6,
    'bintang laut': 7,
    'lampu': 8,
    'jam': 9,
    'radio': 10,
    'bulan sabit': 11,
  };
  final key = catalog.keys
      .where((key) => name == key || name.startsWith('$key '))
      .firstOrNull;
  final id = catalog[key];
  final natural = RegExp(
    'bunga|anggrek|kerang|daun|pakis|jamur|bintang laut|buah|biji|apel|pisang|jeruk|stroberi|kupu-kupu',
  ).hasMatch(name);
  final kitchen = RegExp(
    'cangkir|mug|gelas|botol|teko|piring|mangkuk|kendi|sendok|kopi',
  ).hasMatch(name);
  final wall = RegExp('poster|foto|lukisan|bingkai|dinding').hasMatch(name);
  final category = natural
      ? 'Alam'
      : kitchen
      ? 'Peralatan makan'
      : wall
      ? 'Hiasan dinding'
      : id != null
      ? 'Dekorasi'
      : 'Benda sehari-hari';
  if (RegExp(r'\b(tetikus|mouse|maus|keyboard|laptop|papan ketik|gamepad)\b')
      .hasMatch(name)) {
    return (category: 'Elektronik', slot: 1, match: null);
  }
  return (
    category: category,
    slot: id != null
        ? id % 4
        : wall
        ? 3
        : natural
        ? 0
        : kitchen
        ? 1
        : shape == 'menjulang'
        ? 2
        : 1,
    match: id,
  );
}
