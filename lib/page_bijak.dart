import 'package:flutter/material.dart';
import 'logic.dart';
import 'models.dart';
import 'state.dart';
import 'ui.dart';

// key, nama, jenis, persen, kategori bawaan (sama dengan website)
const _defaults = [
  ('kebutuhan', 'Kebutuhan pokok', 'limit', 20, ['Makan & Minum', 'Bensin', 'Tagihan']),
  ('orangtua', 'Orang Tua', 'limit', 10, ['Orang Tua']),
  ('barang', 'Beli barang', 'limit', 10, ['Belanja']),
  ('main', 'Dana main', 'limit', 10, ['Hiburan', 'Nongkrong']),
  ('berbagi', 'Berbagi', 'limit', 5, ['Traktir', 'Sedekah', 'Hadiah']),
  ('darurat', 'Dana darurat', 'target', 10, ['Dana Darurat']),
  ('investasi', 'Investasi', 'target', 10, ['Investasi', 'Peralatan Kamera']),
  ('tabungan', 'Tabungan', 'target', 25, ['Tabungan']),
];

Future<void> _saveConfig(BijakConfig cfg) async {
  await app.sb.from('bijak_settings').upsert({'user_id': app.uid, 'config': cfg.toJson(), 'updated_at': DateTime.now().toUtc().toIso8601String()});
  await app.load();
}

String _label(PocketResult p) {
  final target = p.pocket.kind == 'target';
  return switch (p.state) {
    'over' => target ? 'Minus ${money(-p.spent)}' : 'Melebihi ${money(p.spent - p.limit)}',
    'full' => 'Penuh',
    'none' => 'Belum ada pemasukan',
    'warn' => target ? 'Kurang ${money(p.limit - p.spent)}' : 'Hampir penuh',
    'done' => p.pocket.key == 'tabungan' ? 'Di atas target' : (p.ongoing ? 'Terisi penuh (perkiraan)' : 'Terisi penuh'),
    _ => 'Sisa ${money(p.limit - p.spent)}',
  };
}

Widget _row(String a, String b) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [Expanded(child: Text(a)), Text(b, style: const TextStyle(fontWeight: FontWeight.w700))]),
    );

class BijakPage extends StatefulWidget {
  const BijakPage({super.key});
  @override
  State<BijakPage> createState() => _BijakPageState();
}

class _BijakPageState extends State<BijakPage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  bool busy = false;

  Future<void> _activate() async {
    if (!await confirmDialog(context, title: 'Aktifkan Bijak', message: 'Kategori pengeluaran yang belum ada akan dibuat dan dikelompokkan ke 8 kantong. Lanjutkan?', ok: 'Aktifkan')) return;
    setState(() => busy = true);
    try {
      final old = await app.sb.from('categories').select().eq('user_id', app.uid).eq('type', 'EXPENSE');
      final map = <String, String>{};
      for (final (key, _, _, _, names) in _defaults) {
        for (final name in names) {
          final found = old.where((c) => '${c['name']}'.toLowerCase() == name.toLowerCase()).toList();
          final String id;
          if (found.isEmpty) {
            id = await app.addCategory(name, 'EXPENSE');
          } else {
            id = '${found.first['category_id']}';
            await app.sb.from('categories').update({'is_active': true}).eq('category_id', id);
          }
          map[id] = key;
        }
      }
      await _saveConfig(BijakConfig(pockets: [for (final (k, n, kind, pct, _) in _defaults) Pocket(key: k, name: n, kind: kind, pct: pct)], map: map));
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
    if (mounted) setState(() => busy = false);
  }

  void _detail(BijakResult r, PocketResult p) {
    final key = p.pocket.key;
    final actual = p.cats.fold<num>(0, (a, e) => a + e.value);
    num spentOf(String k) => r.pockets.where((x) => x.pocket.key == k).fold<num>(0, (a, x) => a + x.spent);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${p.pocket.name} • ${p.pocket.pct}%', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(_label(p)),
          const Divider(),
          for (final c in p.cats) _row(c.key, '${money(c.value)} • ${actual > 0 ? (c.value / actual * 100).round() : 0}%'),
          if (key == 'tabungan') ...[
            _row('Pemasukan', money(r.income)),
            _row('Dikurangi pos batas', money(r.income - p.spent - spentOf('darurat') - spentOf('investasi'))),
            _row('Dikurangi Dana darurat', money(spentOf('darurat'))),
            _row('Dikurangi Investasi', money(spentOf('investasi'))),
          ],
          if (key == 'darurat' || key == 'investasi') _row('Terisi otomatis dari sisa', money(p.spent - actual)),
          const Divider(),
          _row(p.pocket.kind == 'limit' ? 'Terpakai' : 'Terkumpul', money(p.spent)),
          _row(p.pocket.kind == 'limit' ? 'Batas' : 'Target', money(p.limit)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final k = Tk.of(context);
        final cfg = app.bijak;
        final ym = isoDate(month).substring(0, 7);
        final r = cfg == null ? null : bijakCalc(app.trx, cfg, ym, todayIso().substring(0, 7));
        return Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: [
            if (r == null)
              GradientButton(label: 'Aktifkan Bijak', loading: busy, onPressed: busy || app.loading ? null : _activate)
            else ...[
              GlassCard(
                child: Column(children: [
                  Row(children: [
                    Expanded(
                      child: Container(
                        height: 42,
                        decoration: BoxDecoration(color: k.subtle, border: Border.all(color: k.border), borderRadius: BorderRadius.circular(12), boxShadow: raised(k.border, depth: 3)),
                        child: Row(children: [
                          IconButton(tooltip: 'Bulan sebelumnya', icon: const Icon(Icons.chevron_left), padding: EdgeInsets.zero, onPressed: () => setState(() => month = DateTime(month.year, month.month - 1))),
                          Expanded(child: Text('${monthNames[month.month - 1]} ${month.year}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
                          IconButton(tooltip: 'Bulan berikutnya', icon: const Icon(Icons.chevron_right), padding: EdgeInsets.zero, onPressed: () => setState(() => month = DateTime(month.year, month.month + 1))),
                        ]),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 42,
                      child: FilledButton(
                        style: FilledButton.styleFrom(elevation: 6, shadowColor: darker(cGreen), backgroundColor: cGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BijakSettings(cfg: cfg!))),
                        child: const Text('Atur'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  _row('Pemasukan', money(r.income)),
                  _row('Pengeluaran', money(r.spentAll)),
                  if (r.unmapped > 0) _row('Belum dikelompokkan', money(r.unmapped)),
                ]),
              ),
              for (final p in r.pockets)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: InkWell(
                    onTap: () => _detail(r, p),
                    child: GlassCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        _row(p.pocket.name, '${p.pocket.pct}%'),
                        Text('${p.pocket.kind == 'limit' ? 'Batas' : 'Target'} ${money(p.limit)}', style: TextStyle(fontSize: 12, color: k.muted)),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: p.ratio.clamp(0, 1).toDouble(),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                          color: p.state == 'over' ? k.red : (p.state == 'warn' || p.state == 'full' ? k.amber : k.green),
                        ),
                        const SizedBox(height: 8),
                        Text('${p.pocket.kind == 'limit' ? 'Terpakai' : 'Terkumpul'} ${money(p.spent)}', style: const TextStyle(fontSize: 12.5)),
                        Text(_label(p), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
                ),
            ],
          ]),
        );
      },
    );
  }
}

class BijakSettings extends StatefulWidget {
  final BijakConfig cfg;
  const BijakSettings({super.key, required this.cfg});
  @override
  State<BijakSettings> createState() => _BijakSettingsState();
}

class _BijakSettingsState extends State<BijakSettings> {
  late final pct = {for (final p in widget.cfg.pockets) p.key: TextEditingController(text: '${p.pct}')};
  late final map = Map<String, String>.from(widget.cfg.map);

  @override
  void dispose() {
    for (final c in pct.values) {
      c.dispose();
    }
    super.dispose();
  }

  int get total => pct.values.fold(0, (a, c) => a + (int.tryParse(c.text) ?? 0));

  Future<void> _save() async {
    if (total != 100) return toast(context, 'Total persentase harus 100%.', error: true);
    try {
      await _saveConfig(BijakConfig(
        pockets: [for (final p in widget.cfg.pockets) Pocket(key: p.key, name: p.name, kind: p.kind, pct: int.tryParse(pct[p.key]!.text) ?? 0)],
        map: map,
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = app.cats.where((c) => c.type == 'EXPENSE' && !const ['tarik tunai', 'setor tunai', 'pengalihan harta', 'penyesuaian'].contains(c.name.toLowerCase())).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return Scaffold(
      appBar: AppBar(title: const Text('Atur Bijak')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final p in widget.cfg.pockets)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: pct[p.key],
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: fieldDeco(context, '${p.name} (%)'),
            ),
          ),
        Text('Total: $total% (harus 100%)', style: TextStyle(fontWeight: FontWeight.w800, color: total == 100 ? cGreen : cRed)),
        const SizedBox(height: 16),
        for (final c in cats)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Drop<String>(
              label: c.name,
              hint: 'Tidak dikelompokkan',
              value: pct.containsKey(map[c.categoryId]) ? map[c.categoryId] : '',
              items: [
                const DropdownMenuItem(value: '', child: Text('Tidak dikelompokkan')),
                for (final p in widget.cfg.pockets) DropdownMenuItem(value: p.key, child: Text(p.name)),
              ],
              onChanged: (v) => setState(() => v == null || v.isEmpty ? map.remove(c.categoryId) : map[c.categoryId] = v),
            ),
          ),
        GradientButton(label: 'Simpan', onPressed: _save),
      ]),
    );
  }
}
