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
      backgroundColor: paper,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: pad,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              heading('jalan bersama', sub: 'pilih cara menemani langkahmu'),
              ListTile(
                title: const Text('rekam rute gps'),
                subtitle: const Text('peta, jarak, waktu aktif dan pace'),
                onTap: () => Navigator.pop(ctx, true),
              ),
              const Divider(),
              ListTile(
                title: const Text('langkah saja'),
                subtitle: const Text('pakai sensor langkah tanpa lokasi'),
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
        'rekam rute gps',
        'izinkan lokasi presisi untuk menyimpan jalur dan titik foto di hp ini, termasuk saat layar terkunci. aktivitas fisik untuk langkah, notifikasi untuk kontrol. openstreetmap menerima ip dan area peta yang dibuka. hapus rute kapan saja di jurnal.',
        'mulai rekam',
      )) {
        return;
      }
      await g.start(area, gps: true);
      if (!mounted || g.active != null) return;
      if (!await confirm(
        context,
        'gps belum siap',
        'lokasi presisi dan gps aktif diperlukan. kamu bisa berjalan tanpa peta atau jelajah dari rumah.',
        'langkah saja',
      )) {
        return;
      }
    }
    if (mounted &&
        await confirm(
          context,
          'langkah saja',
          'izinkan aktivitas fisik untuk menghitung langkah. notifikasi menyediakan tombol jeda. mode ini tidak merekam lokasi.',
          'mulai jalan',
        )) {
      await g.start(area, walk: true);
    }
  }

  Widget scanButton() =>
      ActionBtn('scan benda', () => openScanner(context, g), alt: true);

  Widget gpsPage(Trip t) {
    final review = t.review;
    final status = review
        ? 'rekaman selesai'
        : t.paused
        ? 'dijeda'
        : g.track.fresh(g.now)
        ? 'gps aktif'
        : 'menunggu sinyal gps';
    Future<void> discard() async {
      if (await confirm(
        context,
        'buang rekaman?',
        'rute dan hadiah langkah sementara akan hilang. benda yang sudah dibawa pulang tetap di tas.',
        'buang rekaman',
      )) {
        if (await g.cancel()) await clearMapCache();
      }
    }

    return listPage([
      heading(review ? 'perjalanan kita' : 'jalan bersama', sub: status),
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
        ActionBtn('simpan ke jurnal', () async {
          if (await g.finish(t.id)) widget.go(3);
        }),
        TextButton(
          onPressed: discard,
          child: const Text('buang rekaman', style: danger),
        ),
      ] else ...[
        Row(
          children: [
            Expanded(
              child: ActionBtn(
                t.paused ? 'lanjutkan' : 'jeda',
                t.paused ? g.resume : g.pause,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: ActionBtn('selesai', g.review, alt: true)),
          ],
        ),
        small,
        scanButton(),
        small,
        const Text(
          'peta butuh internet. gps tetap merekam saat luring. garis terputus saat jeda atau sinyal hilang.',
          style: TextStyle(color: muted, fontSize: 13),
        ),
      ],
      if (t.finds.isNotEmpty) ...[
        gap,
        section('hadiah langkah'),
        Wrap(children: [for (final id in t.finds) Toy(id)]),
      ],
      for (final f in g.onRoute(t.id))
        ListTile(
          leading: keepsakeArt(f),
          title: Text(f.label.toLowerCase()),
          onTap: () => inspectFind(context, g, f, widget.go),
        ),
      if (!review)
        TextButton(
          onPressed: discard,
          child: const Text('batalkan perjalanan', style: danger),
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
                    border: Border.all(color: const Color(0x88ffffff)),
                  ),
                  constraints: const BoxConstraints(maxWidth: 86),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'atlas',
                      style: title(13).copyWith(color: milk),
                    ),
                  ),
                ),
              ),

              Positioned(
                top: 6,
                right: 10,
                child: Row(
                  children: [
                    hudButton('perbesar peta', 'perbesar', expandMap),
                    const SizedBox(width: 8),
                    hudButton(
                      'cara bermain',
                      'panduan',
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
            locked ? 'terkunci' : 'wilayah pilihan',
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
              'bawa pulang temuan dari ${thresholds[area] - g.bond} perjalanan lagi untuk membuka wilayah ini.',
            ),
            gap,
            ActionBtn('ke kebun embun', () => setState(() => area = 0)),
          ] else ...[
            meter(count, 6),
            gap,
            ActionBtn('jelajah dari rumah', () => g.start(area)),
            small,
            Builder(
              builder: (ctx) {
                final walk = ActionBtn('jalan bersama', startWalk, alt: true);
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
              'satu temuan tiap $stepsPerFind langkah saat berjalan.',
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
                        'tutup peta',
                        'tutup',
                        () => Navigator.pop(ctx),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 12,
                      child: hudButton(
                        'cara bermain',
                        'panduan',
                        () => showHelp(ctx),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: pad,
                child: Text(
                  'cubit untuk memperbesar. ketuk wilayah untuk memilih.',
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
    final glyph = locked ? '🔒' : const ['🌱', '🌊', '🏙️'][i];
    return Semantics(
      button: true,
      selected: chosen,
      label: locked ? 'terkunci' : null,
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
              decoration: BoxDecoration(
                color: chosen ? char : paper,
                border: Border.all(
                  color: chosen ? glow : graphite,
                  width: chosen ? 3 : 1,
                ),
              ),
              child: GameEmoji(glyph, 24 * scale),
            ),
            SizedBox(height: 21 * scale),
            Container(
              decoration: BoxDecoration(
                color: chosen ? char : paper,
                border: Border.all(color: chosen ? glow : graphite, width: 1),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  areas[i],
                  style: title(14).copyWith(color: chosen ? milk : char),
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
        sub: t.paused ? 'dijeda' : t.mode,
        end: label('$count / $maxFinds', color: mist),
      ),
      if (t.paused || t.walking) ...[scene(t.zone), gap],
      if (t.paused) ...[
        const Text('perjalanan dijeda. temuanmu tetap tersimpan.'),
        gap,
        ActionBtn('lanjutkan', g.resume),
      ] else if (t.walking) ...[
        CardBox(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${t.steps} langkah', style: title(30)),
              small,
              LinearProgressIndicator(
                borderRadius: BorderRadius.zero,
                value: count == maxFinds
                    ? 1
                    : (t.steps! % stepsPerFind) / stepsPerFind,
                minHeight: 9,
              ),
              gap,
              Text(
                count == maxFinds
                    ? 'tas perjalanan penuh. saatnya pulang!'
                    : '${stepsPerFind - t.steps! % stepsPerFind} langkah lagi untuk temuan berikutnya. simpan hp di saku selama berjalan.',
              ),
            ],
          ),
        ),
      ] else ...[
        ClipRect(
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
            count == maxFinds ? 'semua temuan sudah terkumpul.' : 'ketuk petak berkabut. daun menandai petak yang pernah kamu kunjungi.',
          ),
      ],
      gap,
      if (g.guide == 3 && !t.paused)
        HintCard(g, action: () => g.finish(t.id))
      else ...[
        if (count > 0) ...[
          Wrap(spacing: 5, children: [for (final id in t.finds) Toy(id)]),
          Text('ditemukan · ${items[t.finds.last]}', style: bold),
          gap,
        ],
        if (!guided || count > 0)
          ActionBtn(
            count == 0 ? 'pulang tanpa temuan' : 'bawa pulang',
            () async {
              if (count == 0 &&
                  !await confirm(
                    context,
                    'pulang sekarang?',
                    'perjalanan tanpa temuan tidak menghasilkan cerita.',
                    'pulang',
                  )) {
                return;
              }
              await g.finish(t.id);
            },
          ),
        if (!t.paused && !guided)
          TextButton(onPressed: g.pause, child: const Text('jeda')),
      ],
      if (!guided) scanButton(),
      if (!guided || t.paused)
        TextButton(
          onPressed: () async {
            if (await confirm(
              context,
              'batalkan perjalanan?',
              'temuan sementara dari perjalanan ini akan hilang.',
              'ya, batalkan',
            )) {
              await g.cancel();
              if (g.guide >= 0) {
                widget.go(0);
              }
            }
          },
          child: const Text('batalkan perjalanan', style: danger),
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
          ? 'buka petak berbintang'
          : 'petak ${i + 1}',
      button: true,
      enabled: enabled,
      child: Material(
        color: n >= 0
            ? milk
            : marked
            ? char
            : seen
            ? silver
            : paper,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: marked ? milk : char, width: marked ? 3 : 1),
        ),
        child: InkWell(
          onTap: enabled ? () => g.reveal(i) : null,
          child: Center(
            child: n >= 0
                ? Toy(t.finds[n])
                : GameEmoji(
                    marked
                        ? '✨'
                        : seen
                        ? '🍃'
                        : '☁️',
                    29,
                  ),
          ),
        ),
      ),
    );
  }

  Widget summary(Trip t) {
    final f = Keepsake(t, 0);
    return listPage([
      heading('selamat pulang!', sub: '${areas[t.zone]} · ${timeOf(t)}'),
      scene(t.zone),
      gap,
      section('hasil jelajah'),
      small,
      Text('${t.finds.length} benda masuk ke tas', style: title(22)),
      for (final (i, id) in t.finds.indexed)
        ListTile(
          leading: Toy(id),
          title: Text(items[id]),
          subtitle: Text(slots[id % 4]),
          onTap: g.guide < 0
              ? () => preview(context, g, Keepsake(t, i), widget.go)
              : null,
        ),
      const Text('satu halaman jurnal baru · +1 kedekatan', style: bold),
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
        ActionBtn('hias kamar', () async {
          if (await g.dismiss()) {
            widget.go(2);
          }
        }),
        small,
        ActionBtn('baca kenangan', () async {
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
          child: const Text('kembali ke kamar'),
        ),
      ],
    ], id: 'result-${t.id}');
  }
}
