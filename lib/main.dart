import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/database.dart';
import 'core/game.dart';
import 'core/ui.dart';
import 'features/scan/capture.dart';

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
    try {
      await clearInterruptedPhotos();
    } on PlatformException {
      // A missing cache directory must not prevent opening the player profile.
    }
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
        theme: theme(),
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
                    child: const Text('gagal membuka data. coba lagi'),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}
