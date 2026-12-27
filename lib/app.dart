import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/game.dart';
import 'core/ui.dart';
import 'core/palette.dart';
import 'features/home/home.dart';
import 'features/exploration/explore.dart';
import 'features/collection.dart';
import 'features/settings.dart';

class Nemu extends StatefulWidget {
  const Nemu(this.game, {super.key});
  final Game game;
  @override
  State<Nemu> createState() => _NemuState();
}

class _NemuState extends State<Nemu> {
  late Daylight light = Daylight.at(widget.game.clock().hour);
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      final current = Daylight.at(widget.game.clock().hour);
      if (light != current) setState(() => light = current);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'nemu',
    debugShowCheckedModeBanner: false,
    theme: theme(light),
    home: Shell(widget.game),
  );
}

class Shell extends StatefulWidget {
  const Shell(this.game, {super.key});
  final Game game;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  Game get g => widget.game;
  late int tab = g.active != null || g.result != null ? 1 : 0;
  late bool returning = g.guide > 0;
  late Timer timer;
  bool visible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    g.addListener(changed);
    timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || !visible) {
        return;
      }
      if (g.active?.walking == true && !g.active!.paused) {
        g.sync();
      }
    });
  }

  void changed() {
    if (!mounted) {
      return;
    }
    if (g.message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(g.message!.toLowerCase())));
      g.message = null;
    }
    setState(() {
      if (g.name.isEmpty) {
        tab = 0;
        returning = false;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    visible = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.paused && g.active?.walking == false) {
      g.pause();
    }
    if (visible && g.active?.walking == true) {
      g.sync();
    }
  }

  @override
  void dispose() {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    g.removeListener(changed);
    super.dispose();
  }

  void go(int i) {
    if (mounted) {
      setState(() {
        tab = i;
        returning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final named = g.name.isNotEmpty;
    final glow = Theme.of(context).colorScheme.onTertiary;
    final tutorial = named && g.guide >= 0;
    final resume = tutorial && returning;
    const tabs = ['rumah', 'jelajah', 'tas', 'jurnal', 'dunia'];
    final page = !named
        ? NamePage(g)
        : resume
        ? listPage([
            heading('selamat kembali!'),
            scene(0),
            gap,
            Text(
              'petualanganmu bersama ${g.name.toLowerCase()} tersimpan. kita lanjut dari langkah ${g.guide}?',
            ),
            gap,
            ActionBtn('lanjutkan panduan', () async {
              if (g.active?.paused == true) {
                await g.resume();
              }
              go(g.active != null || g.result != null ? 1 : 0);
            }),
            TextButton(onPressed: g.skip, child: const Text('lewati panduan')),
          ])
        : switch (tab) {
            1 => Explore(g, go),
            2 => Bag(g, go),
            3 => Journal(g, go),
            4 => World(g, go),
            5 => Settings(g, go),
            _ => Home(g, go),
          };
    return PopScope(
      canPop: tab == 0 || resume,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) {
          go(0);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: page,
            ),
          ),
        ),
        bottomNavigationBar: !named || tutorial || tab == 5
            ? null
            : Material(
                color: Theme.of(context).colorScheme.tertiary,
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      for (final i in [0, 2, 1, 3, 4])
                        Expanded(
                          child: Semantics(
                            selected: i == tab,
                            button: true,
                            child: InkWell(
                              onTap: () => go(i),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 17),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      tabs[i],
                                      style: title(14).copyWith(
                                        color: i == tab ? glow : silver,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Container(
                                    height: 2,
                                    width: 28,
                                    color: i == tab ? glow : Colors.transparent,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
