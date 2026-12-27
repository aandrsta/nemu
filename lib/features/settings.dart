import 'package:material_ui/material_ui.dart';

import '../core/game.dart';
import 'exploration/route_map.dart';
import '../core/ui.dart';

class Settings extends StatelessWidget {
  const Settings(this.g, this.go, {super.key});
  final Game g;
  final ValueChanged<int> go;
  Future<void> rename(BuildContext ctx) async {
    final name = await showDialog<String>(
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
      'pengaturan',
      end: TextButton(onPressed: () => go(0), child: const Text('kembali')),
    ),
    section('permainan'),
    small,
    CardBox(
      Column(
        children: [
          ListTile(
            title: const Text('cara bermain'),
            onTap: () => showHelp(context),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('nama teman'),
            subtitle: Text(g.name.toLowerCase()),
            onTap: () => rename(context),
          ),
          const Divider(height: 1),
          Semantics(
            toggled: g.quiet,
            child: ListTile(
              title: const Text('kurangi gerakan'),
              trailing: Container(
                color: g.quiet ? char : mist,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Text(
                  g.quiet ? 'aktif' : 'nonaktif',
                  style: title(13).copyWith(color: g.quiet ? milk : char),
                ),
              ),
              onTap: g.motion,
            ),
          ),
        ],
      ),
      padding: EdgeInsets.zero,
    ),
    gap,
    section('data lokal'),
    small,
    CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('privasi', style: title(22)),
          small,
          const Text(
            'kamar, jurnal, dan perjalanan tersimpan di hp ini. menghapus aplikasi juga menghapus kenanganmu. gps hanya aktif saat kamu merekam rute, juga di layar terkunci. openstreetmap menerima ip dan area peta yang ditampilkan. hapus jalur dan penanda lewat jurnal. foto diproses di hp, hanya siluet, warna, pilihan ilustrasi dan catatan yang disimpan.',
          ),
          TextButton(
            onPressed: () async {
              if (await confirm(
                context,
                'hapus semua data?',
                'semua perjalanan, benda, dan teman akan dihapus permanen dari hp ini.',
                'hapus semua',
              )) {
                if (await g.reset()) await clearMapCache();
              }
            },
            child: const Text('hapus semua data', style: danger),
          ),
        ],
      ),
    ),
    gap,
    TextButton(
      onPressed: () =>
          showLicensePage(context: context, applicationName: 'nemu'),
      child: const Text('lisensi aplikasi dan font'),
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
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('nama teman', style: title(18)),
    content: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        decoration: const InputDecoration(counterText: ''),
        controller: controller,
        autofocus: true,
        maxLength: 16,
        textAlign: TextAlign.center,
        onChanged: (_) => setState(() {}),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('batal'),
      ),
      TextButton(
        onPressed: controller.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, controller.text.trim()),
        child: const Text('simpan'),
      ),
    ],
  );
}
