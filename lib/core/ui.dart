import 'package:material_ui/material_ui.dart';

import 'pixels.dart';
import 'catalog.dart';
import 'game.dart';
import 'palette.dart';

const paper = frost,
    panel = Color(0xfffbfcfd),
    milk = Color(0xffffffff),
    accent = graphite,
    mist = Color(0xffdfe2e6),
    char = graphite,
    line = silver,
    muted = Color(0xff50555d);
const square = RoundedRectangleBorder();
const danger = TextStyle(
  color: char,
  fontWeight: FontWeight.w700,
  decoration: TextDecoration.underline,
);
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
ThemeData theme([Daylight light = Daylight.morning]) => ThemeData(
  useMaterial3: true,
  fontFamily: 'Quicksand',
  scaffoldBackgroundColor: Color(light.page),
  splashFactory: NoSplash.splashFactory,
  dividerColor: line,
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(shape: square),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(shape: square),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    shape: square,
    surfaceTintColor: Colors.transparent,
  ),
  dialogTheme: const DialogThemeData(
    shape: square,
    backgroundColor: paper,
    surfaceTintColor: Colors.transparent,
  ),
  chipTheme: const ChipThemeData(
    shape: square,
    backgroundColor: panel,
    selectedColor: silver,
    side: BorderSide(color: titanium),
  ),
  sliderTheme: const SliderThemeData(
    trackShape: RectangularSliderTrackShape(),
    thumbShape: HandleThumbShape(),
    overlayColor: Colors.transparent,
  ),
  snackBarTheme: const SnackBarThemeData(shape: square, backgroundColor: char),
  tooltipTheme: const TooltipThemeData(decoration: BoxDecoration(color: char)),
  colorScheme: ColorScheme.light(
    primary: Color(light.primary),
    secondary: Color(light.secondary),
    tertiary: Color(light.ink),
    onTertiary: Color(light.neon),
    tertiaryContainer: silver,
    surfaceTint: Colors.transparent,
    surfaceContainerHighest: mist,
    surfaceContainer: paper,
    surfaceContainerLow: panel,
    surfaceContainerHigh: mist,
    inverseSurface: char,
    onInverseSurface: paper,
    surface: panel,
    onPrimary: paper,
    onSecondary: paper,
    onSurface: char,
    onSurfaceVariant: muted,
    outline: line,
    outlineVariant: line,
    primaryContainer: Color(light.page),
    secondaryContainer: mist,
    error: char,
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
    fillColor: panel,
    labelStyle: const TextStyle(color: muted),
    prefixIconColor: accent,
    border: OutlineInputBorder(
      borderSide: const BorderSide(color: line),
      borderRadius: BorderRadius.zero,
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: accent, width: 1.4),
      borderRadius: BorderRadius.zero,
    ),
  ),
);

class CardBox extends StatelessWidget {
  const CardBox(
    this.child, {
    this.color = panel,
    super.key,
    this.padding = pad,
  });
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
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class ActionBtn extends StatelessWidget {
  const ActionBtn(this.text, this.action, {super.key, this.alt = false});
  final String text;
  final VoidCallback? action;
  final bool alt;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: action,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        side: alt ? const BorderSide(color: titanium) : null,
        backgroundColor: alt ? panel : Theme.of(context).colorScheme.primary,
        foregroundColor: alt ? char : milk,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
        textStyle: title(alt ? 14 : 16),
      ),
      child: Text(text, textAlign: TextAlign.center),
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
      if (sub != null) ...[
        small,
        Text(
          sub.toLowerCase(),
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 14),
        ),
      ],
    ],
  ),
);

Widget label(String text, {Color color = mist}) => Container(
  color: color,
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
    padding: const EdgeInsets.all(4),
    color: panel,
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
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: BoxDecoration(
                    color: i == current ? char : Colors.transparent,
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
                            color: i == current ? milk : muted,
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

Widget scene(int zone) => ClipRect(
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
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: paper,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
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
    await showDialog<bool>(
      context: ctx,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(question, style: title(18)),
        content: Text(desc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('kembali'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              yes,
              style:
                  yes.startsWith('hapus') ||
                      yes.startsWith('buang') ||
                      yes.contains('batalkan')
                  ? danger
                  : null,
            ),
          ),
        ],
      ),
    ) ??
    false;
Widget section(String text, {Widget? end}) => Builder(
  builder: (ctx) {
    final caption = Text(
      text,
      style: title(13).copyWith(color: Theme.of(ctx).colorScheme.primary),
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
          decoration: BoxDecoration(color: i < value ? accent : line),
        ),
      ),
  ],
);

Widget inset(List<Widget> children) => Padding(
  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
  child: Transform.translate(
    offset: const Offset(0, -22),
    child: Container(
      decoration: BoxDecoration(
        color: paper,
        border: Border.all(color: line),
      ),
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  ),
);

Widget hudButton(String tooltip, String label, VoidCallback action) => Tooltip(
  message: tooltip,
  child: TextButton(
    onPressed: action,
    style: TextButton.styleFrom(
      backgroundColor: const Color(0xe325282e),
      foregroundColor: milk,
      side: const BorderSide(color: Color(0x99ffffff)),
      minimumSize: const Size(48, 48),
      maximumSize: const Size(96, double.infinity),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: title(14),
    ),
    child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
  ),
);

// Map and game pieces are fixed-size illustrations with separate semantics.
class GameEmoji extends StatelessWidget {
  const GameEmoji(this.glyph, this.size, {super.key});
  final String glyph;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          glyph,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: 'Noto Color Emoji',
            fontFamilyFallback: const ['Apple Color Emoji', 'Segoe UI Emoji'],
            fontSize: size,
            height: 1,
            letterSpacing: 0,
          ),
        ),
      ),
    ),
  );
}

const tips = [
  'jendela kita masih kosong. yuk, cari sesuatu di kebun embun! kita bisa mulai dari rumah.',
  'ada yang berkilau di balik kabut itu. coba ketuk petak berbintang.',
  'bawa bunga ini pulang, yuk. nanti potnya ada di tas.',
  'sepertinya bunga ini cocok di dekat jendela.',
  'aku menulis cerita tentang hari ini. ketuk potnya untuk membaca.',
];
const instructions = [
  'jelajah dari rumah',
  'buka petak',
  'bawa pulang',
  'taruh di jendela',
  'baca kenangan',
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
              child: Text(
                i == 0 ? 'cara bermain' : g.name.toLowerCase(),
                style: title(22),
              ),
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
                    decoration: BoxDecoration(color: step <= i ? accent : line),
                    height: 4,
                  ),
                ),
            ],
          ),
        ],
        small,
        Text(
          i == 0
              ? 'hai, aku ${g.name.toLowerCase()}! ayo kita jelajahi tempat baru dan bawa pulang benda untuk menghias kamar. tiap benda punya cerita yang bisa kamu baca lagi.'
              : tips[i - 1],
        ),
        if (action != null) ...[
          gap,
          ActionBtn(
            i == 0
                ? 'coba bersama ${g.name.toLowerCase()}'
                : instructions[i - 1],
            action,
          ),
        ],
        TextButton(onPressed: g.skip, child: const Text('lewati panduan')),
      ],
    );
  }
}

void showHelp(BuildContext context) => sheet(context, [
  heading('cara bermain', sub: 'bunga di jendela'),
  scene(0),
  gap,
  for (int i = 0; i < 5; i++) ...[
    Text('${i + 1}. ${instructions[i]}', style: bold),
    Text(tips[i]),
    gap,
  ],
  const Text('jalan bersama', style: bold),
  const Text(
    'pilih area dan mulai berjalan. setiap $stepsPerFind langkah memberi satu temuan, maksimal tiga. jeda untuk berhenti menghitung. pilih pulang untuk menyimpan cerita. dari rumah, cukup buka sampai tiga petak. semua koleksi bisa ditemukan tanpa sensor.',
  ),
  gap,
  const Text('rekam rute gps', style: bold),
  const Text(
    'di jalan bersama, pilih gps lalu mulai rekam. selesai membuka ringkasan. simpan ke jurnal meski belum ada temuan.',
  ),
  gap,
  const Text('scan benda', style: bold),
  const Text(
    'berhenti di tempat aman. potret satu benda, rapikan potongan dan beri nama. bawa pulang untuk menyimpannya di tas.',
  ),
  gap,
  ActionBtn('mengerti', () => Navigator.pop(context)),
]);
String timeOf(Trip t) {
  final mins = t.duration ~/ 60000;
  return mins < 1 ? '${t.duration ~/ 1000} detik' : '$mins menit';
}
