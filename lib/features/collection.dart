import 'package:cupertino_ui/cupertino_ui.dart' as ios;
import 'package:material_ui/material_ui.dart';

import '../core/catalog.dart';
import '../core/game.dart';
import '../core/pixels.dart';
import '../core/ui.dart';
import '../core/scenery.dart';
import 'home/home.dart';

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
    heading(items[f.item], sub: '${areas[f.trip.zone]} · ${f.trip.date}'),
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
              const ['Saat ini', 'Pratinjau'],
              comparing ? 0 : 1,
              (index) => set(() => comparing = index == 0),
            ),
          ],
        ],
      ),
    ),
    gap,
    if (!installed && old != null)
      Text('${items[old.item]} akan kembali ke Tas.'),
    small,
    ActionBtn(
      installed ? 'Simpan di Tas' : 'Taruh di ${slots[f.slot].toLowerCase()}',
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
            read(context, g, f.trip, go);
          },
          child: const Text('Baca kenangan'),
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
    heading(areas[t.zone], sub: t.date),
    scene(t.zone),
    gap,
    Text(t.story, style: const TextStyle(fontSize: 18, height: 1.48)),
    gap,
    Text('— ${t.name}', style: title(21)),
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
          subtitle: Text(g.placed(Keepsake(t, i)) ? 'Di kamar' : 'Di Tas'),
          trailing: const Icon(ios.CupertinoIcons.chevron_right),
          onTap: () {
            Navigator.pop(context);
            preview(context, g, Keepsake(t, i), go);
          },
        ),
    gap,
    ActionBtn('Kembali ke kamar', () {
      Navigator.pop(context);
      go(0);
    }),
    if (tutorial) ...[
      small,
      ActionBtn('Jelajah lagi', () {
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
        'Tas',
        sub:
            '${g.collection.length - g.room.length} tersimpan · ${g.room.length} di kamar',
      ),
      Segments(
        const ['Semua', 'Tersimpan', 'Di kamar'],
        filter,
        (i) => setState(() => filter = i),
      ),
      gap,
      if (all.isEmpty) ...[
        const Text('Belum ada benda di sini.'),
        gap,
        ActionBtn('Ke Jelajah', () => widget.go(1)),
      ],

      for (final z in [0, 1, 2])
        if (all.any((o) => o.trip.zone == z)) ...[
          section(areas[z]),
          small,
          for (final f in all.where((o) => o.trip.zone == z)) ...[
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
                        color: [mist, sky, const Color(0xffdedfee)][z],
                        borderRadius: corners,
                      ),
                      child: Toy(f.item, size: 58),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(items[f.item], style: title(19)),
                          Text(
                            g.placed(f)
                                ? 'Di ${slots[f.slot].toLowerCase()}'
                                : 'Pasang di ${slots[f.slot].toLowerCase()}',
                            style: const TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            f.trip.date,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      g.placed(f) ? Icons.home : Icons.chevron_right,
                      color: accent,
                      size: 21,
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
    heading('Jurnal', sub: '${g.bond} cerita bersama ${g.name}'),
    if (g.history.isEmpty) ...[
      CardBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label('Pratinjau'),
            gap,
            Text(stories[0]),
            gap,
            const Text('Bawa pulang benda untuk menyimpan cerita pertamamu.'),
          ],
        ),
      ),
      gap,
      ActionBtn('Ke Jelajah', () => go(1)),
    ],
    for (final (i, t) in g.history.indexed) ...[
      section(
        'Catatan ${(g.history.length - i).toString().padLeft(2, "0")}',
        end: Text(t.date, style: Theme.of(context).textTheme.bodySmall),
      ),
      small,
      InkWell(
        onTap: () => read(context, g, t, go),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            scene(t.zone),
            gap,
            Text(areas[t.zone], style: title(24)),
            small,
            Text(
              t.story.split('\n').last,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final id in t.finds) Toy(id, size: 40),
                TextButton(
                  onPressed: () => read(context, g, t, go),
                  child: const Text('Baca kenangan  ›'),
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
    final found = g.collection.map((f) => f.item).toSet();
    return listPage([
      heading(
        'Dunia',
        sub: '${found.length} dari ${items.length} benda ditemukan',
      ),
      meter(found.length, items.length),
      gap,
      section(
        'Perjalanan',
        end: TextButton(
          onPressed: () => go(1),
          child: const Text('Buka atlas ›'),
        ),
      ),
      Text(
        '${g.history.fold<int>(0, (n, t) => n + (t.steps ?? 0))} langkah · ${g.bond} perjalanan',
        style: title(20),
      ),
      small,
      Text(
        g.bond == 0
            ? 'Bawa pulang benda pertamamu.'
            : g.bond < 5
            ? 'Selesaikan ${(g.bond < 2 ? 2 : 5) - g.bond} perjalanan lagi untuk membuka ${areas[g.bond < 2 ? 1 : 2]}.'
            : found.length < items.length
            ? 'Lengkapi koleksi di tiap tempat.'
            : 'Koleksimu lengkap! Semua tempat sudah terbuka.',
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
              ? 'Terbuka setelah ${thresholds[z]} perjalanan'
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
                      color: found.contains(i) ? [mist, sky, sun][z] : milk,
                      border: Border.all(color: line),
                      borderRadius: corners,
                    ),
                    child: found.contains(i)
                        ? Tooltip(
                            message: items[i],
                            child: InkWell(
                              borderRadius: corners,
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
                        : Icon(
                            g.bond < thresholds[z]
                                ? ios.CupertinoIcons.lock_fill
                                : ios.CupertinoIcons.question,
                            color: muted,
                            size: 18,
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
