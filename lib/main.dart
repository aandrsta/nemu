import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/database.dart';
import 'core/game.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Chakra Petch',
    ], await rootBundle.loadString('assets/fonts/ChakraPetch-OFL.txt'));
    yield LicenseEntryWithLineBreaks([
      'Quicksand',
    ], await rootBundle.loadString('assets/fonts/Quicksand-OFL.txt'));
  });
  runApp(const Boot());
}

class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  Future<Game> open() async {
    final game = Game(await LocalStore.open());
    await game.load();
    return game;
  }

  late Future<Game> future = open();
  @override
  Widget build(BuildContext context) => FutureBuilder<Game>(
    future: future,
    builder: (context, s) {
      if (s.hasData) {
        return Nemu(s.data!);
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: s.hasError
                ? TextButton(
                    onPressed: () {
                      setState(() {
                        future = open();
                      });
                    },
                    child: const Text('Gagal membuka data. Coba lagi'),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
