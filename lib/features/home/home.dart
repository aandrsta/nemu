import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../../core/game.dart';
import '../../core/pixels.dart';
import '../../core/ui.dart';
import '../../core/palette.dart';
import '../../core/scenery.dart';
import '../collection.dart';

class Room extends StatefulWidget {
  const Room(this.g, {super.key, this.tap, this.inspect, this.preview});
  final Game g;
  final VoidCallback? tap;
  final ValueChanged<Keepsake>? inspect;
  final Keepsake? preview;
  @override
  State<Room> createState() => _RoomState();
}

class _RoomState extends State<Room> with SingleTickerProviderStateMixin {
  late final AnimationController cycle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  bool greeted = false;
  @override
  void dispose() {
    cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.g;
    final hour = g.clock().hour;
    final quiet = g.quiet || MediaQuery.disableAnimationsOf(context);
    if (quiet && cycle.isAnimating) {
      cycle.stop();
    } else if (!quiet && !cycle.isAnimating) {
      cycle.repeat();
    }
    final objs = [
      for (int i = 0; i < 4; i++)
        widget.preview?.slot == i ? widget.preview : g.find(g.room['$i'] ?? ''),
    ];
    return ClipRect(
      child: AspectRatio(
        aspectRatio: RoomLayout.size.aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: RoomPainter(
                  hour,
                  objs.map((e) => e?.scan == null ? e?.item : null).toList(),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final view = constraints.biggest;
                return AnimatedBuilder(
                  animation: cycle,
                  builder: (ctx, _) {
                    final t = quiet ? 0.0 : cycle.value;
                    final sleeping = hour < 5 || hour >= 22;
                    final visit =
                        g.guide == 5 ||
                        g.guide < 0 && !sleeping && objs.first != null;
                    final walk = visit
                        ? (math.sin(t * math.pi * 2) * 1.45).clamp(0.0, 1.0)
                        : 0.0;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final obj in objs)
                          if (obj != null && obj.png != null)
                            Positioned.fromRect(
                              rect: RoomLayout.project(artBounds(obj), view),
                              child: keepsakeArt(obj),
                            ),
                        CustomPaint(
                          painter: FriendPainter(
                            t,
                            greeted || walk == 1,
                            sleeping,
                            walk,
                          ),
                        ),
                        if (widget.tap != null)
                          Positioned.fromRect(
                            rect: RoomLayout.target(
                              RoomLayout.petBody(walk),
                              view,
                            ),
                            child: Semantics(
                              label: 'sapa ${g.name.toLowerCase()}',
                              button: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  widget.tap!();
                                  setState(() => greeted = true);
                                  Future.delayed(
                                    const Duration(seconds: 2),
                                    () {
                                      if (mounted) {
                                        setState(() => greeted = false);
                                      }
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        if (widget.inspect != null)
                          for (final obj in objs)
                            if (obj != null)
                              Positioned.fromRect(
                                rect: RoomLayout.target(artBounds(obj), view),
                                child: Semantics(
                                  label: 'kenangan ${obj.label.toLowerCase()}',
                                  button: true,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => widget.inspect!(obj),
                                  ),
                                ),
                              ),
                        if (widget.preview case final focus?)
                          Positioned.fromRect(
                            rect: RoomLayout.project(
                              artBounds(focus),
                              view,
                            ).inflate(6),
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border.all(color: milk, width: 2),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x4525282e),
                                      blurRadius: 6,
                                      blurStyle: BlurStyle.outer,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class NamePage extends StatefulWidget {
  const NamePage(this.g, {super.key});
  final Game g;
  @override
  State<NamePage> createState() => _NamePageState();
}

class _NamePageState extends State<NamePage> {
  final name = TextEditingController(text: 'mochi');
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.zero,
    children: [
      Semantics(
        label: 'nemu',
        child: AspectRatio(
          aspectRatio: 390 / 400,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: Observatory(
                      intro: true,
                      hour: widget.g.clock().hour,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 26,
                left: 16,
                right: 16,
                child: Text(
                  'nemu',
                  textAlign: TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: title(41).copyWith(
                    color: milk,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 5,
                    shadows: const [
                      Shadow(
                        color: Color(0x9025282e),
                        blurRadius: 2,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      inset([
        section('petualangan pertama'),
        small,
        Text('siapa namaku?', style: title(31)),
        small,
        const Text(
          'aku akan ikut menjelajah, mengumpulkan benda, dan menghias kamar bersamamu.',
        ),
        const SizedBox(height: 22),
        TextField(
          controller: name,
          maxLength: 16,
          onChanged: (_) => setState(() {}),
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) {
              widget.g.rename(v);
            }
          },
          decoration: const InputDecoration(
            labelText: 'nama temanmu',
            counterText: '',
          ),
        ),
        gap,
        ActionBtn(
          'mulai berteman',
          name.text.trim().isEmpty ? null : () => widget.g.rename(name.text),
        ),
      ]),
    ],
  );
}

class Home extends StatefulWidget {
  const Home(this.g, this.go, {super.key});
  final Game g;
  final ValueChanged<int> go;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool hello = false;
  late Timer minute;
  @override
  void initState() {
    super.initState();
    minute = Timer.periodic(const Duration(minutes: 1), (_) {
      setState(() {});
    });
  }

  @override
  void dispose() {
    minute.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.g, go = widget.go;
    final hour = g.clock().hour;
    final phase = Daylight.at(hour).label.toLowerCase();
    final trip = g.active != null || g.result != null;
    final display = g.room.values.isEmpty ? null : g.find(g.room.values.last);
    final says = hello
        ? (g.bond >= 7
              ? 'kamu pulang! tadi aku sengaja menyisakan tempat duduk di sampingku.'
              : g.bond >= 3
              ? 'aku paling suka saat kita pulang bersama.'
              : 'mrrp! aku suka saat kamu menyapaku.')
        : hour >= 22 || hour < 5
        ? 'aku mau tidur sebentar. besok kita lanjut, ya.'
        : g.bond == 0
        ? 'aku penasaran ada apa di balik kabut kebun itu.'
        : display == null
        ? 'mau cari harta kecil lagi hari ini?'
        : display.scan != null
        ? 'aku suka warna ${display.scan!["color"]} pada ${display.label.toLowerCase()}.'
        : [
            'aku sudah memeriksa ${items[display.item]} kita pagi ini. kamar jadi terasa seperti kebun.',
            'kalau aku duduk dekat ${items[display.item]}, rasanya seperti kembali ke teluk.',
            'tadi aku menjaga ${items[display.item]} sambil menunggu lampu kota menyala.',
          ][display.trip!.zone];
    final sapa = ActionBtn(
      'sapa',
      () => setState(() => hello = !hello),
      alt: true,
    );
    final jalan = ActionBtn('ayo jalan', () => go(1));

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        CustomPaint(
          painter: Observatory(hour: hour),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 11,
                          ),
                          decoration: BoxDecoration(
                            color: Color(Daylight.at(hour).ink),
                            border: Border.all(color: const Color(0x88ffffff)),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              phase,
                              style: title(
                                15,
                              ).copyWith(color: Color(Daylight.at(hour).neon)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    hudButton(
                      'cara bermain',
                      'panduan',
                      () => showHelp(context),
                    ),
                    const SizedBox(width: 8),
                    hudButton('pengaturan', 'setelan', () => go(5)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 43),
                child: Room(
                  g,
                  tap: () => setState(() => hello = !hello),
                  inspect: (o) => inspectFind(context, g, o, go),
                ),
              ),
            ],
          ),
        ),
        inset([
          if (trip) ...[
            ActionBtn(
              g.active != null
                  ? 'kembali ke perjalanan'
                  : 'lihat hasil perjalanan',
              () => go(1),
            ),
            gap,
          ],
          if (g.guide >= 0 && !trip)
            HintCard(
              g,
              action: () async {
                switch (g.guide) {
                  case 0:
                    await g.accept();
                  case 1:
                    if (await g.start(0)) {
                      go(1);
                    }
                  case 4:
                    if (context.mounted) {
                      preview(context, g, g.collection.last, go);
                    }
                  case 5:
                    if (context.mounted) {
                      read(context, g, g.history.last, go);
                    }
                }
              },
            )
          else if (g.guide < 0) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(g.name.toLowerCase(), style: title(28)),
                Text(
                  'kedekatan ${g.bond}',
                  style: title(15).copyWith(color: muted),
                ),
              ],
            ),
            small,
            Text(says),
            gap,
            if (trip)
              sapa
            else if (MediaQuery.textScalerOf(context).scale(16) > 19 ||
                MediaQuery.sizeOf(context).width < 350) ...[
              jalan,
              small,
              sapa,
            ] else
              Row(
                children: [
                  Expanded(child: sapa),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: jalan),
                ],
              ),
            const SizedBox(height: 18),
            section(
              'dekorasi',
              end: TextButton(
                onPressed: () => go(2),
                child: const Text('atur kamar'),
              ),
            ),
            Row(
              children: [
                for (int i = 0; i < 4; i++)
                  Expanded(
                    child: Builder(
                      builder: (ctx) {
                        final obj = g.find(g.room['$i'] ?? '');
                        return Tooltip(
                          message: obj == null
                              ? slots[i]
                              : obj.label.toLowerCase(),
                          child: InkWell(
                            onTap: () => obj == null
                                ? go(2)
                                : inspectFind(context, g, obj, go),
                            child: Column(
                              children: [
                                Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  height: 54,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: obj == null ? line : char,
                                    ),
                                    color: obj == null
                                        ? paper
                                        : Theme.of(ctx)
                                              .colorScheme
                                              .primaryContainer,
                                  ),
                                  child: obj == null
                                      ? Text(
                                          'isi',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        )
                                      : keepsakeArt(obj),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  slots[i],
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
        ]),
      ],
    );
  }
}
