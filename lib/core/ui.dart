import 'package:cupertino_ui/cupertino_ui.dart' as ios;
import 'package:material_ui/material_ui.dart';

import 'pixels.dart';
import 'catalog.dart';
import 'game.dart';

const paper = Color(0xffe7ecf0),
    milk = Color(0xffffffff),
    accent = Color(0xff006d76),
    tide = Color(0xff0ba89d),
    mint = Color(0xff71f5df),
    mist = Color(0xffdcf4f1),
    sky = Color(0xffd0e1e9),
    char = Color(0xff2b3c4c),
    line = Color(0xffc2cfd7),
    sun = Color(0xffffda73),
    red = Color(0xffb32e4a),
    muted = Color(0xff506475);
const corners = BorderRadius.all(Radius.circular(5));
const pad = EdgeInsets.all(16),
    gap = SizedBox(height: 14),
    small = SizedBox(height: 7);
TextStyle title([double size = 25]) => TextStyle(
  fontFamily: 'ChakraPetch',
  fontWeight: size >= 18 ? FontWeight.w500 : FontWeight.w700,
  fontSize: size,
  letterSpacing: size >= 18 ? 0.15 : 0.5,
  color: char,
  height: 1.19,
);
const bold = TextStyle(fontWeight: FontWeight.w700, color: char);
ThemeData theme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Quicksand',
  scaffoldBackgroundColor: paper,
  splashFactory: NoSplash.splashFactory,
  dividerColor: line,
  cupertinoOverrideTheme: const ios.CupertinoThemeData(
    primaryColor: accent,
    brightness: Brightness.light,
  ),
  colorScheme: const ColorScheme.light(
    primary: accent,
    secondary: tide,
    surface: milk,
    onSurface: char,
    onSurfaceVariant: muted,
    outline: line,
    outlineVariant: line,
    primaryContainer: mist,
    secondaryContainer: sky,
    error: red,
  ),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(
      fontSize: 15,
      height: 1.42,
      fontWeight: FontWeight.w600,
      color: char,
    ),
    bodyLarge: TextStyle(
      color: char,
      fontWeight: FontWeight.w600,
      fontSize: 16,
    ),
    bodySmall: TextStyle(
      color: muted,
      fontWeight: FontWeight.w600,
      fontSize: 13,
    ),
    labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: char,
    ),
  ),
  iconTheme: const IconThemeData(color: accent),
  listTileTheme: const ListTileThemeData(
    iconColor: accent,
    titleTextStyle: TextStyle(
      fontFamily: 'Quicksand',
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: char,
    ),
    subtitleTextStyle: TextStyle(
      fontFamily: 'Quicksand',
      fontWeight: FontWeight.w600,
      fontSize: 13,
      color: muted,
    ),
  ),
  iconButtonTheme: const IconButtonThemeData(
    style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(accent)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: milk,
    labelStyle: const TextStyle(color: muted),
    prefixIconColor: accent,
    border: OutlineInputBorder(
      borderSide: const BorderSide(color: line),
      borderRadius: corners,
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: accent, width: 1.4),
      borderRadius: corners,
    ),
  ),
);

class CardBox extends StatelessWidget {
  const CardBox(this.child, {this.color = milk, super.key, this.padding = pad});
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: line, width: 1),
      borderRadius: corners,
      boxShadow: const [
        BoxShadow(
          offset: Offset(0, 4),
          blurRadius: 14,
          color: Color(0x10163744),
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class ActionBtn extends StatelessWidget {
  const ActionBtn(
    this.text,
    this.action, {
    super.key,
    this.alt = false,
  });
  final String text;
  final VoidCallback? action;
  final bool alt;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: corners,
      gradient: action == null || alt
          ? null
          : const LinearGradient(
              colors: [Color(0xff087c79), Color(0xff146683)],
            ),
      boxShadow: alt || action == null
          ? null
          : const [
              BoxShadow(
                color: Color(0x2304515b),
                blurRadius: 9,
                offset: Offset(0, 3),
              ),
            ],
    ),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: action,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          side: alt ? const BorderSide(color: Color(0xff80adb2)) : null,
          backgroundColor: alt ? const Color(0xbfffffff) : Colors.transparent,
          foregroundColor: alt ? accent : milk,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          shape: const RoundedRectangleBorder(borderRadius: corners),
          textStyle: title(16),
        ),
        child: Text(text, textAlign: TextAlign.center),
      ),
    ),
  );
}

Widget heading(String text, {String? sub, Widget? end}) => Padding(
  padding: const EdgeInsets.only(top: 6, bottom: 18),
  child: Column(
    children: [
      Row(
        children: [
          if (end != null) const SizedBox(width: 44),
          Expanded(
            child: Text(text, style: title(26), textAlign: TextAlign.center),
          ),
          ?end,
        ],
      ),
      const SizedBox(height: 8),
      const Row(
        children: [
          Expanded(child: Divider(height: 1)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.diamond_outlined, size: 14, color: accent),
          ),
          Expanded(child: Divider(height: 1)),
        ],
      ),
      if (sub != null) ...[
        small,
        Text(
          sub,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 14),
        ),
      ],
    ],
  ),
);

Widget label(String text, {Color color = sky}) => Container(
  decoration: BoxDecoration(color: color, borderRadius: corners),
  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
  child: Text(
    text,
    style: const TextStyle(
      color: char,
      fontWeight: FontWeight.w700,
      fontSize: 13,
    ),
  ),
);

class Segments extends StatelessWidget {
  const Segments(this.names, this.current, this.select, {super.key});
  final List<String> names;
  final int current;
  final ValueChanged<int> select;
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: line)),
    ),
    child: Row(
      children: [
        for (final (i, name) in names.indexed)
          Expanded(
            child: Semantics(
              selected: i == current,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => select(i),
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 3,
                  ),
                  alignment: Alignment.center,
                  constraints: const BoxConstraints(minHeight: 40),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: i == current ? accent : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: i == current ? accent : muted,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

Widget scene(int zone) => ClipRRect(
  borderRadius: corners,
  child: AspectRatio(
    aspectRatio: 2,
    child: CustomPaint(painter: Landscape(zone)),
  ),
);
Widget listPage(List<Widget> children, {String? id}) => ListView(
  key: id == null ? null : PageStorageKey(id),
  padding: const EdgeInsets.fromLTRB(18, 12, 18, 42),
  children: children,
);
Future<void> sheet(BuildContext context, List<Widget> children) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            24 + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    );
Future<bool> confirm(
  BuildContext ctx,
  String question,
  String desc,
  String yes,
) async =>
    await ios.showCupertinoDialog<bool>(
      context: ctx,
      builder: (ctx) => ios.CupertinoAlertDialog(
        title: Text(question, style: title(18)),
        content: Text(desc),
        actions: [
          ios.CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Kembali'),
          ),
          ios.CupertinoDialogAction(
            isDestructiveAction:
                yes.startsWith("Hapus") || yes.contains("batalkan"),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;
Widget section(String text, {Widget? end}) => Builder(
  builder: (ctx) {
    final caption = Text(
      text.toUpperCase(),
      style: title(13).copyWith(letterSpacing: 1.6, color: muted),
    );
    if (end == null) return caption;
    if (MediaQuery.textScalerOf(ctx).scale(14) > 17) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [caption, end],
      );
    }
    return Row(
      children: [
        Expanded(child: caption),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: end),
        ),
      ],
    );
  },
);
Widget meter(int value, int total) => Row(
  children: [
    for (int i = 0; i < total; i++)
      Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          height: 4,
          color: i < value ? tide : line,
        ),
      ),
  ],
);

/// A single translucent sheet overlaps the scene, keeping controls legible.
Widget inset(List<Widget> children) => Padding(
  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
  child: Transform.translate(
    offset: const Offset(0, -14),
    child: Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xfaffffff), Color(0xeaf3f7f9)],
        ),
        border: Border.all(color: milk, width: 1.5),
        borderRadius: corners,
        boxShadow: const [
          BoxShadow(
            color: Color(0x2326374b),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  ),
);

Widget hudButton(String tooltip, IconData icon, VoidCallback action) =>
    IconButton(
      tooltip: tooltip,
      onPressed: action,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xc62c4053),
        foregroundColor: milk,
        side: const BorderSide(color: Color(0xbbffffff)),
        minimumSize: const Size(44, 44),
      ),
      icon: Icon(icon, size: 22),
    );

const tips = [
  'Jendela kita masih kosong. Yuk, cari sesuatu di Kebun Embun! Kita bisa mulai dari rumah.',
  'Ada yang kuning di balik kabut itu. Coba ketuk petaknya.',
  'Bawa bunga ini pulang, yuk. Nanti potnya ada di Tas.',
  'Sepertinya bunga ini cocok di dekat jendela.',
  'Aku menulis cerita tentang hari ini. Ketuk potnya untuk membaca.',
];
const instructions = [
  'Jelajah dari rumah',
  'Buka petak',
  'Bawa pulang',
  'Taruh di jendela',
  'Baca kenangan',
];

class HintCard extends StatelessWidget {
  const HintCard(this.g, {super.key, this.action});
  final Game g;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) {
    final i = g.guide;
    if (i < 0 || i > 5) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(i == 0 ? 'Cara bermain' : g.name, style: title(22)),
            ),
            if (i != 0) label('$i / 5', color: mist),
          ],
        ),
        if (i > 0) ...[
          small,
          Row(
            children: [
              for (int step = 1; step <= 5; step++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: step <= i ? accent : line,
                      borderRadius: corners,
                    ),
                    height: 4,
                  ),
                ),
            ],
          ),
        ],
        small,
        Text(
          i == 0
              ? 'Hai, aku ${g.name}! Ayo kita jelajahi tempat baru dan bawa pulang benda untuk menghias kamar. Tiap benda punya cerita yang bisa kamu baca lagi.'
              : tips[i - 1],
        ),
        if (action != null) ...[
          gap,
          ActionBtn(
            i == 0 ? 'Coba bersama ${g.name}' : instructions[i - 1],
            action,
          ),
        ],
        TextButton(onPressed: g.skip, child: const Text('Lewati panduan')),
      ],
    );
  }
}

void showHelp(BuildContext context) => sheet(context, [
  heading('Cara bermain', sub: 'Bunga di jendela'),
  scene(0),
  gap,
  for (int i = 0; i < 5; i++) ...[
    Row(
      children: [
        if (i < 2)
          Icon(
            i == 0 ? Icons.explore_outlined : Icons.grid_view_rounded,
            size: 42,
            color: accent,
          )
        else
          const Toy(0, size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${i + 1}. ${instructions[i]}', style: bold),
              Text(tips[i]),
            ],
          ),
        ),
      ],
    ),
    gap,
  ],
  const Text('Jalan bersama', style: bold),
  const Text(
    'Pilih area dan mulai berjalan. Setiap $stepsPerFind langkah memberi satu temuan, maksimal tiga. Jeda untuk berhenti menghitung. Pilih Pulang untuk menyimpan cerita. Dari rumah, cukup buka sampai tiga petak. Semua koleksi bisa ditemukan tanpa sensor.',
  ),
  gap,
  ActionBtn('Mengerti', () => Navigator.pop(context)),
]);
String timeOf(Trip t) {
  final mins = t.duration ~/ 60000;
  return mins < 1 ? '${t.duration ~/ 1000} detik' : '$mins menit';
}
