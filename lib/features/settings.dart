import 'package:cupertino_ui/cupertino_ui.dart' as ios;
import 'package:material_ui/material_ui.dart';

import '../core/game.dart';
import '../core/ui.dart';

class Settings extends StatelessWidget {
  const Settings(this.g, this.go, {super.key});
  final Game g;
  final ValueChanged<int> go;
  Future<void> rename(BuildContext ctx) async {
    final name = await ios.showCupertinoDialog<String>(
      context: ctx,
      builder: (_) => _NameDialog(g.name),
    );
    if (name != null) {
      await g.rename(name);
    }
  }

  @override
  Widget build(BuildContext context) => listPage([
    heading(
      'Pengaturan',
      end: IconButton(
        onPressed: () => go(0),
        tooltip: 'Kembali',
        icon: const Icon(Icons.close),
      ),
    ),
    section('Permainan'),
    small,
    CardBox(
      Column(
        children: [
          ListTile(
            title: const Text('Cara bermain'),
            trailing: const Icon(ios.CupertinoIcons.chevron_right, size: 17),
            onTap: () => showHelp(context),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Nama teman'),
            subtitle: Text(g.name),
            trailing: const Icon(ios.CupertinoIcons.chevron_right, size: 17),
            onTap: () => rename(context),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Kurangi gerakan'),
            trailing: ios.CupertinoSwitch(
              value: g.quiet,
              activeTrackColor: accent,
              onChanged: (_) => g.motion(),
            ),
            onTap: g.motion,
          ),
        ],
      ),
      padding: EdgeInsets.zero,
    ),
    gap,
    section('Data lokal'),
    small,
    CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Privasi', style: title(22)),
          small,
          const Text(
            'Kamar, jurnal, dan perjalanan tersimpan di HP ini. Menghapus aplikasi juga menghapus kenanganmu. Nemu tidak membaca lokasi. Sensor langkah hanya aktif selama sesi Jalan bersama.',
          ),
          TextButton(
            onPressed: () async {
              if (await confirm(
                context,
                'Hapus semua data?',
                'Semua perjalanan, benda, dan teman akan dihapus permanen dari HP ini.',
                'Hapus semua',
              )) {
                await g.reset();
              }
            },
            child: const Text('Hapus semua data', style: TextStyle(color: red)),
          ),
        ],
      ),
    ),
    gap,
    TextButton(
      onPressed: () =>
          showLicensePage(context: context, applicationName: 'Nemu'),
      child: const Text('Lisensi aplikasi dan font'),
    ),
  ]);
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);
  final String name;
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final controller = TextEditingController(text: widget.name);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ios.CupertinoAlertDialog(
    title: Text('Nama teman', style: title(18)),
    content: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ios.CupertinoTextField(
        controller: controller,
        autofocus: true,
        maxLength: 16,
        textAlign: TextAlign.center,
        onChanged: (_) => setState(() {}),
      ),
    ),
    actions: [
      ios.CupertinoDialogAction(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      ios.CupertinoDialogAction(
        isDefaultAction: true,
        onPressed: controller.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, controller.text.trim()),
        child: const Text('Simpan'),
      ),
    ],
  );
}
