import 'package:material_ui/material_ui.dart';

import '../core/catalog.dart';
import '../core/game.dart';
import '../core/pixels.dart';
import '../core/ui.dart';
import '../core/scenery.dart';
import 'home/home.dart';
import 'exploration/route_map.dart';
import 'scan/scan_art.dart';
import '../core/palette.dart';

Future<void> inspectFind(
  BuildContext context,
  Game g,
  Keepsake f,
  ValueChanged<int> go,
) async {
  if (f.trip case final trip?) {
    return read(context, g, trip, go);
  }
  final route = g.history.where((t) => t.id == f.routeId).firstOrNull;
  final data = f.scan!;
  await sheet(context, [
    heading(f.label.toLowerCase(), sub: '${f.origin} · ${f.date}'),
    ScanStage(keepsakeArt(f, size: 152)),
    gap,
    Text(
      (data['story'] as String).toLowerCase(),
      style: const TextStyle(fontSize: 18, height: 1.45),
    ),
    small,
    Text('— ${data["friend"]}'.toLowerCase(), style: title(19)),
    gap,
    if (route?.route != null) ...[
      RouteMap(route!.route!, g.onRoute(route.id), (o) {
        Navigator.pop(context);
        inspectFind(context, g, o, go);
      }),
      small,
      TextButton(
        onPressed: () {
          Navigator.pop(context);
          read(context, g, route, go);
        },
        child: Text('perjalanan · ${route.date}'),
      ),
    ],
    ActionBtn('lihat di kamar', () {
      Navigator.pop(context);
      preview(context, g, f, go);
    }),
  ]);
}

Future<void> preview(
  BuildContext context,
  Game g,
  Keepsake f,
  ValueChanged<int> go,
) async {
  final old = g.find(g.room['${f.slot}'] ?? '');
  final installed = g.placed(f);
  var comparing = false;
  await sheet(context, [
    heading(f.label.toLowerCase(), sub: '${f.origin} · ${f.date}'),
    StatefulBuilder(
      builder: (ctx, set) => Column(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * .42,
            ),
            child: CustomPaint(
              painter: Observatory(hour: g.clock().hour),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Room(g, preview: comparing ? null : f),
              ),
            ),
          ),
          if (!installed) ...[
            small,
            Segments(
              const ['saat ini', 'pratinjau'],
              comparing ? 0 : 1,
              (index) => set(() => comparing = index == 0),
            ),
          ],
        ],
      ),
    ),
    gap,
    if (!installed && old != null)
      Text('${old.label.toLowerCase()} akan kembali ke tas.'),
    small,
    ActionBtn(
      installed ? 'simpan di tas' : 'taruh di ${slots[f.slot]}',
      () async {
        if (await g.place(f, remove: installed) && context.mounted) {
          Navigator.pop(context);
          go(0);
        }
      },
    ),
    if (g.guide < 0)
      Center(
        child: TextButton(
          onPressed: () {
            Navigator.pop(context);
            inspectFind(context, g, f, go);
          },
          child: const Text('baca kenangan'),
        ),
      ),
  ]);
}

Future<void> read(
  BuildContext context,
  Game g,
  Trip t,
  ValueChanged<int> go,
) async {
  final tutorial = g.guide == 5;
  final shown = sheet(context, [
    heading(t.gps ? 'jalan bersama' : areas[t.zone], sub: t.date),
    if (t.gps) ...[
      if (t.route != null) ...[
        RouteMap(t.route!, g.onRoute(t.id), (o) {
          Navigator.pop(context);
          inspectFind(context, g, o, go);
        }),
        small,
      ],
      WalkStats(t, t.duration),
      for (final f in g.onRoute(t.id))
        ListTile(
          leading: keepsakeArt(f),
          title: Text(f.label.toLowerCase()),
          onTap: () {
            Navigator.pop(context);
            inspectFind(context, g, f, go);
          },
        ),
      if (t.route != null)
        TextButton(
          onPressed: () async {
            if (await confirm(
              context,
              'hapus rute?',
              'semua titik jalur dan penanda akan hilang. statistik, benda dan cerita tetap ada.',
              'hapus rute',
            )) {
              if (await g.eraseRoute(t.id) && context.mounted) {
                Navigator.pop(context);
                await clearMapCache();
              }
            }
          },
          child: const Text('hapus rute', style: danger),
        ),
    ] else
      scene(t.zone),
    gap,
    Text(
      t.story.toLowerCase(),
      style: const TextStyle(fontSize: 18, height: 1.48),
    ),
    gap,
    Text('— ${t.name.toLowerCase()}', style: title(21)),
    gap,
    Text(
      '${t.mode} · ${timeOf(t)}${t.walking ? ' · ${t.steps} langkah' : ''}',
      style: const TextStyle(color: muted),
    ),
    gap,
    if (!tutorial)
      for (final (i, id) in t.finds.indexed)
        ListTile(
          leading: Toy(id),
          title: Text(items[id]),
          subtitle: Text(g.placed(Keepsake(t, i)) ? 'di kamar' : 'di tas'),
          onTap: () {
            Navigator.pop(context);
            preview(context, g, Keepsake(t, i), go);
          },
        ),
    gap,
    ActionBtn('kembali ke kamar', () {
      Navigator.pop(context);
      go(0);
    }),
    if (tutorial) ...[
      small,
      ActionBtn('jelajah lagi', () {
        Navigator.pop(context);
        go(1);
      }, alt: true),
    ],
  ]);
  if (tutorial) {
    await g.readStory(t);
  }
  await shown;
}

class Bag extends StatefulWidget {
  const Bag(this.g, this.go, {super.key});
  final Game g;
  final ValueChanged<int> go;
  @override
  State<Bag> createState() => _BagState();
}

class _BagState extends State<Bag> {
  int filter = 0;
  @override
  Widget build(BuildContext context) {
    final g = widget.g;
    final all = g.collection.where(
      (o) =>
          filter == 0 ||
          filter == 1 && !g.placed(o) ||
          filter == 2 && g.placed(o),
    );
    return listPage([
      heading(
        'tas',
        sub:
            '${g.collection.length - g.room.length} tersimpan · ${g.room.length} di kamar',
      ),
      Segments(
        const ['semua', 'tersimpan', 'di kamar'],
        filter,
        (i) => setState(() => filter = i),
      ),
      gap,
      if (all.isEmpty) ...[
        const Text('belum ada benda di sini.'),
        gap,
        ActionBtn('ke jelajah', () => widget.go(1)),
      ],

      for (final z in [-1, 0, 1, 2])
        if (all.any((o) => (o.trip?.zone ?? -1) == z)) ...[
          section(z < 0 ? 'hasil scan' : areas[z]),
          small,
          for (final f in all.where((o) => (o.trip?.zone ?? -1) == z)) ...[
            InkWell(
              onTap: () => preview(context, g, f, widget.go),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 66,
                      height: 66,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: z < 0 ? mist : regionTints[z],
                      ),
                      child: keepsakeArt(f, size: 58),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.label.toLowerCase(), style: title(19)),
                          Text(
                            g.placed(f)
                                ? 'di ${slots[f.slot]}'
                                : 'pasang di ${slots[f.slot]}',
                            style: const TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            f.date,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
          ],
          gap,
        ],
    ], id: 'bag');
  }
}

class Journal extends StatelessWidget {
  const Journal(this.g, this.go, {super.key});
  final Game g;
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) => listPage([
    heading(
      'jurnal',
      sub: '${g.scans.length + g.history.length} cerita bersama ${g.name}',
    ),
    if (g.scans.isNotEmpty) ...[
      section('kenangan benda'),
      small,
      for (final f in g.scans)
        ListTile(
          leading: keepsakeArt(f),
          title: Text(f.label.toLowerCase()),
          subtitle: Text(f.date),
          onTap: () => inspectFind(context, g, f, go),
        ),
      gap,
      section('perjalanan'),
      gap,
    ],
    if (g.history.isEmpty && g.scans.isEmpty) ...[
      CardBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label('pratinjau'),
            gap,
            Text(stories[0]),
            gap,
            const Text('bawa pulang benda untuk menyimpan cerita pertamamu.'),
          ],
        ),
      ),
      gap,
      ActionBtn('ke jelajah', () => go(1)),
    ],
    for (final (i, t) in g.history.indexed) ...[
      section(
        'catatan ${(g.history.length - i).toString().padLeft(2, "0")}',
        end: Text(t.date, style: Theme.of(context).textTheme.bodySmall),
      ),
      small,
      InkWell(
        onTap: () => read(context, g, t, go),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (t.gps) WalkStats(t, t.duration) else scene(t.zone),
            gap,
            Text(
              t.gps ? 'jalan bersama' : areas[t.zone],
              style: title(24).copyWith(color: regionColors[t.zone]),
            ),
            small,
            Text(
              t.story.split('\n').last.toLowerCase(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final f in g.onRoute(t.id)) keepsakeArt(f, size: 40),
                for (final id in t.finds) Toy(id, size: 40),
                TextButton(
                  onPressed: () => read(context, g, t, go),
                  child: const Text('baca kenangan'),
                ),
              ],
            ),
          ],
        ),
      ),
      const Divider(),
      gap,
    ],
  ], id: 'journal');
}

class World extends StatelessWidget {
  const World(this.g, this.go, {super.key});
  final Game g;
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    final found = g.collection
        .where((f) => f.scan == null)
        .map((f) => f.item)
        .toSet();
    return listPage([
      heading(
        'dunia',
        sub: '${found.length} dari ${items.length} benda ditemukan',
      ),
      meter(found.length, items.length),
      gap,
      section(
        'perjalanan',
        end: TextButton(
          onPressed: () => go(1),
          child: const Text('buka atlas'),
        ),
      ),
      Text(
        '${g.history.fold<int>(0, (n, t) => n + (t.steps ?? 0))} langkah · ${g.bond} perjalanan',
        style: title(20),
      ),
      small,
      Text(
        g.bond == 0
            ? 'bawa pulang benda pertamamu.'
            : g.bond < 5
            ? 'selesaikan ${(g.bond < 2 ? 2 : 5) - g.bond} perjalanan lagi untuk membuka ${areas[g.bond < 2 ? 1 : 2]}.'
            : found.length < items.length
            ? 'lengkapi koleksi di tiap tempat.'
            : 'koleksimu lengkap! semua tempat sudah terbuka.',
      ),
      gap,
      const Divider(),
      gap,
      for (final (z, area) in areas.indexed) ...[
        section(
          area,
          end: Text(
            '${found.where((i) => i ~/ 4 == z).length} / 4',
            style: bold,
          ),
        ),
        small,
        Text(
          g.bond < thresholds[z]
              ? 'terbuka setelah ${thresholds[z]} perjalanan'
              : '${g.opened(z).length} dari 6 petak pernah dijelajahi',
        ),
        small,
        Row(
          children: [
            for (int i = z * 4; i < z * 4 + 4; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: found.contains(i) ? regionTints[z] : milk,
                      border: Border.all(color: line),
                    ),
                    child: found.contains(i)
                        ? Tooltip(
                            message: items[i],
                            child: InkWell(
                              onTap: () => preview(
                                context,
                                g,
                                g.collection.firstWhere(
                                  (o) => o.item == i && g.placed(o),
                                  orElse: () => g.collection.firstWhere(
                                    (o) => o.item == i,
                                  ),
                                ),
                                go,
                              ),
                              child: Center(child: Toy(i)),
                            ),
                          )
                        : Center(
                            child: g.bond < thresholds[z]
                                ? Semantics(
                                    label: 'terkunci',
                                    child: const GameEmoji('🔒', 18),
                                  )
                                : const Text('?', style: bold),
                          ),
                  ),
                ),
              ),
          ],
        ),
        gap,
      ],
    ], id: 'world');
  }
}
