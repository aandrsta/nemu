import 'package:cupertino_ui/cupertino_ui.dart' as ios;
import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../../core/game.dart';
import '../../core/pixels.dart';
import '../../core/ui.dart';
import '../../core/palette.dart';
import '../../core/scenery.dart';
import '../collection.dart';
import '../scan/scan.dart';
import 'route_map.dart';

class Explore extends StatefulWidget {
  const Explore(this.g, this.go, {super.key});
  final Game g;
  final ValueChanged<int> go;
  @override
  State<Explore> createState() => _ExploreState();
}

class _ExploreState extends State<Explore> {
  Game get g => widget.g;
  late int area = g.active?.zone ?? g.result?.zone ?? 0;
  Future<void> startWalk() async {
    final gps = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: paper,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: pad,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              heading('Jalan bersama', sub: 'Pilih cara menemani langkahmu'),
              ListTile(
                leading: const Icon(Icons.route),
                title: const Text('Rekam rute GPS'),
                subtitle: const Text('Peta, jarak, waktu aktif dan pace'),
                onTap: () => Navigator.pop(ctx, true),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.directions_walk),
                title: const Text('Langkah saja'),
                subtitle: const Text('Pakai sensor langkah tanpa lokasi'),
                onTap: () => Navigator.pop(ctx, false),
              ),
            ],
          ),
        ),
      ),
    );
    if (gps == null || !mounted) return;
    if (gps) {
      if (!await confirm(
        context,
        'Rekam rute GPS',
        'Izinkan lokasi presisi untuk menyimpan jalur dan titik foto di HP ini, termasuk saat layar terkunci. Aktivitas fisik untuk langkah, notifikasi untuk kontrol. OpenStreetMap menerima IP dan area peta yang dibuka. Hapus rute kapan saja di Jurnal.',
        'Mulai rekam',
      )) {
        return;
      }
      await g.start(area, gps: true);
      if (!mounted || g.active != null) return;
      if (!await confirm(
        context,
        'GPS belum siap',
        'Lokasi presisi dan GPS aktif diperlukan. Kamu bisa berjalan tanpa peta atau jelajah dari rumah.',
        'Langkah saja',
      )) {
        return;
      }
    }
    if (mounted &&
        await confirm(
          context,
          'Langkah saja',
          'Izinkan aktivitas fisik untuk menghitung langkah. Notifikasi menyediakan tombol jeda. Mode ini tidak merekam lokasi.',
          'Mulai jalan',
        )) {
      await g.start(area, walk: true);
    }
  }

  Widget scanButton() => ActionBtn(
    'Scan Benda',
    () => openScanner(context, g),
    alt: true,
    icon: Icons.center_focus_strong_rounded,
  );

  Widget gpsPage(Trip t) {
    final review = t.review;
    final status = review
        ? 'Rekaman selesai'
        : t.paused
        ? 'Dijeda'
        : g.track.fresh(g.now)
        ? 'GPS aktif'
        : 'Menunggu sinyal GPS';
    Future<void> discard() async {
      if (await confirm(
        context,
        'Buang rekaman?',
        'Rute dan hadiah langkah sementara akan hilang. Benda yang sudah dibawa pulang tetap di Tas.',
        'Buang rekaman',
      )) {
        if (await g.cancel()) await clearMapCache();
      }
    }

    return listPage([
      heading(review ? 'Perjalanan kita' : 'Jalan bersama', sub: status),
      RouteMap(
        g.track.points,
        g.onRoute(t.id),
        (o) => inspectFind(context, g, o, widget.go),
        live: !review,
        key: ValueKey(review),
      ),
      small,
      WalkStats(t, t.elapsed(g.now)),
      gap,
      if (review) ...[
        ActionBtn('Simpan ke Jurnal', () async {
          if (await g.finish(t.id)) widget.go(3);
        }),
        TextButton(
          onPressed: discard,
          child: const Text('Buang rekaman', style: TextStyle(color: red)),
        ),
      ] else ...[
        Row(
          children: [
            Expanded(
              child: ActionBtn(
                t.paused ? 'Lanjutkan' : 'Jeda',
                t.paused ? g.resume : g.pause,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: ActionBtn('Selesai', g.review, alt: true)),
          ],
        ),
        small,
        scanButton(),
        small,
        const Text(
          'Peta butuh internet. GPS tetap merekam saat luring. Garis terputus saat jeda atau sinyal hilang.',
          style: TextStyle(color: muted, fontSize: 13),
        ),
      ],
      if (t.finds.isNotEmpty) ...[
        gap,
        section('Hadiah langkah'),
        Wrap(children: [for (final id in t.finds) Toy(id)]),
      ],
      for (final f in g.onRoute(t.id))
        ListTile(
          leading: keepsakeArt(f),
          title: Text(f.label),
          onTap: () => inspectFind(context, g, f, widget.go),
        ),
      if (!review)
        TextButton(
          onPressed: discard,
          child: const Text(
            'Batalkan perjalanan',
            style: TextStyle(color: red),
          ),
        ),
    ], id: 'gps-${t.id}-$review');
  }

  @override
  Widget build(BuildContext context) {
    if (g.result case final result?) {
      return summary(result);
    }
    if (g.active case final active?) {
      return active.gps ? gpsPage(active) : journey(active);
    }
    final locked = g.bond < thresholds[area];
    final count = g.opened(area).length;
    return ListView(
      key: const PageStorageKey('atlas'),
      padding: EdgeInsets.zero,
      children: [
        AspectRatio(
          aspectRatio: 390 / 443,
          child: Stack(
            fit: StackFit.expand,
            children: [
              mapView((i) => setState(() => area = i)),
              Positioned(
                top: 10,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.tertiary,
                    borderRadius: corners,
                    border: Border.all(color: const Color(0x88ffffff)),
                  ),
                  child: Text(
                    'ATLAS',
                    style: title(13).copyWith(color: milk, letterSpacing: 2),
                  ),
                ),
              ),

              Positioned(
                top: 6,
                right: 10,
                child: Row(
                  children: [
                    hudButton('Perbesar peta', Icons.fullscreen, expandMap),
                    const SizedBox(width: 8),
                    hudButton(
                      'Cara bermain',
                      ios.CupertinoIcons.question,
                      () => showHelp(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        inset([
          section(
            locked ? 'Terkunci' : 'Wilayah pilihan',
            end: Text(
              locked
                  ? '${g.bond} / ${thresholds[area]} perjalanan'
                  : '$count / 6 petak',
              style: bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            areas[area],
            style: title(27).copyWith(color: regionColors[area]),
          ),
          small,
          if (locked) ...[
            meter(g.bond, thresholds[area]),
            gap,
            Text(
              'Bawa pulang temuan dari ${thresholds[area] - g.bond} perjalanan lagi untuk membuka wilayah ini.',
            ),
            gap,
            ActionBtn('Ke Kebun Embun', () => setState(() => area = 0)),
          ] else ...[
            meter(count, 6),
            gap,
            ActionBtn(
              'Jelajah dari rumah',
              () => g.start(area),
              icon: Icons.cottage_outlined,
            ),
            small,
            Builder(
              builder: (ctx) {
                final walk = ActionBtn(
                  'Jalan bersama',
                  startWalk,
                  alt: true,
                  icon: Icons.directions_walk,
                );
                if (g.guide >= 0) return walk;
                if (MediaQuery.sizeOf(ctx).width < 350 ||
                    MediaQuery.textScalerOf(ctx).scale(16) > 17) {
                  return Column(children: [walk, small, scanButton()]);
                }
                return Row(
                  children: [
                    Expanded(flex: 11, child: walk),
                    const SizedBox(width: 8),
                    Expanded(flex: 10, child: scanButton()),
                  ],
                );
              },
            ),
            small,
            const Text(
              'Satu temuan tiap $stepsPerFind langkah saat berjalan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: muted),
            ),
          ],
        ]),
      ],
    );
  }

  Widget mapView(ValueChanged<int> select) => LayoutBuilder(
    builder: (ctx, box) {
      final scale = (box.maxWidth / 390).clamp(.8, 1.3);
      return Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: DistrictMap(selected: area, hour: g.clock().hour),
              ),
            ),
          ),
          for (final (i, point) in DistrictMap.sites.indexed)
            Positioned(
              left: box.maxWidth * (point.dx / 390 - .23),
              width: box.maxWidth * .46,
              top: box.maxHeight * point.dy / 450 - 69 * scale,
              child: site(i, scale, select),
            ),
        ],
      );
    },
  );

  Future<void> expandMap() async {
    final chosen = await showDialog<int>(
      context: context,
      useSafeArea: false,
      builder: (ctx) => Material(
        color: char,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    LayoutBuilder(
                      builder: (context, box) => InteractiveViewer(
                        constrained: false,
                        maxScale: 3,
                        child: SizedBox(
                          width: box.maxWidth,
                          height: box.maxHeight.clamp(390.0, double.infinity),
                          child: mapView((i) => Navigator.pop(ctx, i)),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: hudButton(
                        'Tutup peta',
                        Icons.fullscreen_exit,
                        () => Navigator.pop(ctx),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 12,
                      child: hudButton(
                        'Cara bermain',
                        ios.CupertinoIcons.question,
                        () => showHelp(ctx),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: pad,
                child: Text(
                  'Cubit untuk memperbesar. Ketuk wilayah untuk memilih.',
                  style: title(14).copyWith(color: milk),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && chosen != null) setState(() => area = chosen);
  }

  Widget site(int i, double scale, ValueChanged<int> select) {
    final chosen = area == i;
    final glow = Theme.of(context).colorScheme.onTertiary;
    final locked = g.bond < thresholds[i];
    final glyph = const [
      Icons.local_florist_outlined,
      Icons.waves,
      Icons.location_city,
    ][i];
    return Semantics(
      button: true,
      selected: chosen,
      child: GestureDetector(
        key: ValueKey('site-$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => select(i),
        child: Column(
          children: [
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context) || g.quiet
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              height: 48 * scale,
              width: 48 * scale,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: chosen ? glow : silver,
                boxShadow: [
                  BoxShadow(
                    color: chosen
                        ? glow.withValues(alpha: .76)
                        : const Color(0x60365367),
                    blurRadius: chosen ? 13 : 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: chosen ? regionColors[i] : graphite,
                ),
                child: Icon(glyph, color: milk, size: 26 * scale),
              ),
            ),
            SizedBox(height: 21 * scale),
            Container(
              decoration: BoxDecoration(
                color: chosen ? regionColors[i] : const Color(0xfaf6f7f9),
                borderRadius: corners,
                border: Border.all(color: chosen ? glow : milk, width: 1.4),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x44304259),
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (locked) ...[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: chosen ? milk : char,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      areas[i],
                      style: title(14).copyWith(color: chosen ? milk : char),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget journey(Trip t) {
    final count = t.finds.length;
    final guided = g.guide == 2 || g.guide == 3;
    return listPage([
      heading(
        areas[t.zone],
        sub: t.paused ? 'Dijeda' : t.mode,
        end: label('$count / $maxFinds', color: mist),
      ),
      if (t.paused || t.walking) ...[scene(t.zone), gap],
      if (t.paused) ...[
        const Text('Perjalanan dijeda. Temuanmu tetap tersimpan.'),
        gap,
        ActionBtn('Lanjutkan', g.resume),
      ] else if (t.walking) ...[
        CardBox(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${t.steps} langkah', style: title(30)),
              small,
              LinearProgressIndicator(
                value: count == maxFinds
                    ? 1
                    : (t.steps! % stepsPerFind) / stepsPerFind,
                minHeight: 9,
                borderRadius: corners,
              ),
              gap,
              Text(
                count == maxFinds
                    ? 'Tas perjalanan penuh. Saatnya pulang!'
                    : '${stepsPerFind - t.steps! % stepsPerFind} langkah lagi untuk temuan berikutnya. Simpan HP di saku selama berjalan.',
              ),
            ],
          ),
        ),
      ] else ...[
        ClipRRect(
          borderRadius: corners,
          child: AspectRatio(
            aspectRatio: 390 / 450,
            child: LayoutBuilder(
              builder: (ctx, box) => Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: DistrictMap(
                          selected: t.zone,
                          field: true,
                          hour: g.clock().hour,
                        ),
                      ),
                    ),
                  ),
                  for (final (i, point) in DistrictMap.points.indexed)
                    Positioned(
                      left: (point.dx - 35) * box.maxWidth / 390,
                      top: (point.dy - 35) * box.maxHeight / 450,
                      width: 70 * box.maxWidth / 390,
                      height: 70 * box.maxHeight / 450,
                      child: tile(t, i),
                    ),
                ],
              ),
            ),
          ),
        ),
        gap,
        if (g.guide == 2)
          HintCard(g)
        else if (!guided)
          Text(
            count == maxFinds ? 'Semua temuan sudah terkumpul.' : 'Ketuk petak berkabut. Daun menandai petak yang pernah kamu kunjungi.',
          ),
      ],
      gap,
      if (g.guide == 3 && !t.paused)
        HintCard(g, action: () => g.finish(t.id))
      else ...[
        if (count > 0) ...[
          Wrap(spacing: 5, children: [for (final id in t.finds) Toy(id)]),
          Text('Ditemukan · ${items[t.finds.last]}', style: bold),
          gap,
        ],
        if (!guided || count > 0)
          ActionBtn(
            count == 0 ? 'Pulang tanpa temuan' : 'Bawa pulang',
            () async {
              if (count == 0 &&
                  !await confirm(
                    context,
                    'Pulang sekarang?',
                    'Perjalanan tanpa temuan tidak menghasilkan cerita.',
                    'Pulang',
                  )) {
                return;
              }
              await g.finish(t.id);
            },
          ),
        if (!t.paused && !guided)
          TextButton(onPressed: g.pause, child: const Text('Jeda')),
      ],
      if (!guided) scanButton(),
      if (!guided || t.paused)
        TextButton(
          onPressed: () async {
            if (await confirm(
              context,
              'Batalkan perjalanan?',
              'Temuan sementara dari perjalanan ini akan hilang.',
              'Ya, batalkan',
            )) {
              await g.cancel();
              if (g.guide >= 0) {
                widget.go(0);
              }
            }
          },
          child: const Text(
            'Batalkan perjalanan',
            style: TextStyle(color: red),
          ),
        ),
    ], id: 'session-${t.id}');
  }

  Widget tile(Trip t, int i) {
    final n = t.tiles.indexOf(i);
    final marked = g.guide == 2 && i == 1;
    final enabled =
        n < 0 && t.finds.length < maxFinds && (g.guide < 0 || marked);
    final seen = g.opened(t.zone).contains(i);
    return Semantics(
      label: n >= 0
          ? items[t.finds[n]]
          : marked
          ? 'Buka petak kuning'
          : 'Petak ${i + 1}',
      button: true,
      enabled: enabled,
      child: Material(
        elevation: 3,
        shadowColor: char,
        color: n >= 0
            ? milk
            : marked
            ? sun
            : seen
            ? mist
            : regionTints[t.zone],
        shape: CircleBorder(
          side: BorderSide(color: marked ? char : milk, width: 3),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? () => g.reveal(i) : null,
          child: Center(
            child: n >= 0
                ? Toy(t.finds[n])
                : Icon(
                    marked
                        ? Icons.auto_awesome
                        : seen
                        ? Icons.eco
                        : Icons.cloud,
                    size: 32,
                    color: marked
                        ? char
                        : seen
                        ? const Color(0xff50836e)
                        : const Color(0xff397286),
                  ),
          ),
        ),
      ),
    );
  }

  Widget summary(Trip t) {
    final f = Keepsake(t, 0);
    return listPage([
      heading('Selamat pulang!', sub: '${areas[t.zone]} · ${timeOf(t)}'),
      scene(t.zone),
      gap,
      section('Hasil jelajah'),
      small,
      Text('${t.finds.length} benda masuk ke Tas', style: title(22)),
      for (final (i, id) in t.finds.indexed)
        ListTile(
          leading: Toy(id),
          title: Text(items[id]),
          subtitle: Text(slots[id % 4]),
          onTap: g.guide < 0
              ? () => preview(context, g, Keepsake(t, i), widget.go)
              : null,
        ),
      const Text('Satu halaman Jurnal baru · +1 kedekatan', style: bold),
      gap,
      if (g.guide == 4)
        HintCard(
          g,
          action: () async {
            if (await g.place(f)) {
              widget.go(0);
            }
          },
        )
      else ...[
        ActionBtn('Hias kamar', () async {
          if (await g.dismiss()) {
            widget.go(2);
          }
        }),
        small,
        ActionBtn('Baca kenangan', () async {
          if (await g.dismiss() && mounted) {
            read(context, g, t, widget.go);
          }
        }, alt: true),
        TextButton(
          onPressed: () async {
            if (await g.dismiss()) {
              widget.go(0);
            }
          },
          child: const Text('Kembali ke kamar'),
        ),
      ],
    ], id: 'result-${t.id}');
  }
}
