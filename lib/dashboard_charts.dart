import 'dart:math';
import 'package:flutter/material.dart';
import 'logic.dart';
import 'models.dart';
import 'page_trx.dart';
import 'period_bar.dart';
import 'state.dart';
import 'ui.dart';

const _pie = [Color(0xFFFACC15), Color(0xFF38BDF8), Color(0xFFFB7185), Color(0xFFC084FC), Color(0xFFFB923C), Color(0xFF22D3EE), Color(0xFFF472B6)];

String _p(int n) => '$n'.padLeft(2, '0');

final dashMonth = ValueNotifier('ALL');
final dashYear = ValueNotifier('ALL');

class DashboardHeader extends StatelessWidget {
  final VoidCallback onCatat;
  const DashboardHeader({super.key, required this.onCatat});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([app, dashMonth, dashYear]),
        builder: (context, _) {
          final k = Tk.of(context);
          final m = dashMonth.value, y = dashYear.value;
          final years = {'${DateTime.now().year}', ...app.trx.map((t) => t.trxDate.substring(0, 4))}.toList()..sort();
          final period = m == 'ALL' && y == 'ALL' ? 'Semua Periode' : '${m == 'ALL' ? 'Semua Bulan' : monthNames[int.parse(m) - 1]} ${y == 'ALL' ? '' : y}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Dashboard Keuangan', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              Text('Periode: $period', style: TextStyle(fontSize: 12, color: k.muted)),
              const SizedBox(height: 10),
              PeriodBar(month: m, year: y, years: years, onMonth: (v) => dashMonth.value = v, onYear: (v) => dashYear.value = v, onSearch: app.load, onAdd: onCatat),
            ]),
          );
        },
      );
}

class DashboardCharts extends StatefulWidget {
  const DashboardCharts({super.key});
  @override
  State<DashboardCharts> createState() => _DashboardChartsState();
}

class _DashboardChartsState extends State<DashboardCharts> {
  String get month => dashMonth.value;
  String get year => dashYear.value;

  bool _match(Trx t) => (year == 'ALL' || t.trxDate.startsWith(year)) && (month == 'ALL' || t.trxDate.substring(5, 7) == month);

  // 12 bulan jika hanya tahun dipilih, selain itu 6 bulan terakhir (sama dengan website).
  List<DateTime> get _months {
    final now = DateTime.now();
    final whole = year != 'ALL' && month == 'ALL';
    final endY = year == 'ALL' ? now.year : int.parse(year);
    final endM = whole ? 12 : (month == 'ALL' ? now.month : int.parse(month));
    final count = whole ? 12 : 6;
    return [for (var i = count - 1; i >= 0; i--) DateTime(endY, endM - i)];
  }

  List<Trx> _inMonth(DateTime d) => app.trx.where((t) => t.trxDate.startsWith('${d.year}-${_p(d.month)}')).toList();

  Widget _bars(String title, String sub, List<(String, num, num)> data, Color a, Color b) {
    final k = Tk.of(context);
    final top = data.fold<num>(1, (m, d) => max(m, max(d.$2, d.$3)));
    Widget bar(num v, Color c) => Container(width: 8, height: 110 * max(0.0, v / top), margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)));
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(sub, style: TextStyle(fontSize: 12, color: k.muted)),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final d in data)
            Expanded(
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [bar(d.$2, a), bar(d.$3, b)]),
                const SizedBox(height: 4),
                Text(d.$1, style: TextStyle(fontSize: 9.5, color: k.muted)),
              ]),
            ),
        ]),
      ]),
    );
  }

  Widget _composition(String type, String title) {
    final map = <String, num>{};
    for (final t in app.trx) {
      if (t.type != type || !_match(t) || isTransferCat(t.categoryName)) continue;
      final name = t.categoryName.isEmpty ? 'Lainnya' : t.categoryName;
      map[name] = (map[name] ?? 0) + t.amount;
    }
    final items = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sum = items.fold<num>(0, (a, e) => a + e.value);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: CustomPaint(
              painter: _Donut([for (final e in items) sum > 0 ? e.value / sum : 0], Tk.of(context).border),
              child: Center(child: Text('${money(sum)}\n${items.length} kat', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800))),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty) const Text('Belum ada data pada periode ini.', textAlign: TextAlign.center),
        for (var i = 0; i < items.length; i++)
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryDetail(type: type, name: items[i].key, month: month, year: year))),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                Container(width: 10, height: 10, color: _pie[i % _pie.length]),
                const SizedBox(width: 8),
                Expanded(child: Text(items[i].key, style: const TextStyle(fontWeight: FontWeight.w700))),
                Text('${(items[i].value / sum * 100).round()}% • ${money(items[i].value)}', style: const TextStyle(fontSize: 12.5)),
              ]),
            ),
          ),
      ]),
    );
  }

  // Dengarkan app agar ikon mata dan data baru langsung terlihat.
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([app, dashMonth, dashYear]), builder: (context, _) => _content(context));

  Widget _content(BuildContext context) {
    final flow = <(String, num, num)>[];
    final moves = <(String, num, num)>[];
    var tn = 0, sn = 0;
    num ts = 0, ss = 0;
    for (final d in _months) {
      final rows = _inMonth(d);
      final label = monthNames[d.month - 1].substring(0, 3);
      num sum(String type) => rows.where((t) => t.type == type && !isTransferCat(t.categoryName)).fold<num>(0, (a, t) => a + t.amount);
      flow.add((label, sum('INCOME'), sum('EXPENSE')));
      final c = cashMoveStats(rows);
      moves.add((label, c.tarikSum, c.setorSum));
      tn += c.tarikN;
      sn += c.setorN;
      ts += c.tarikSum;
      ss += c.setorSum;
    }
    final k = Tk.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _bars('Grafik Cash Flow', 'Hijau: Masuk • Merah: Keluar', flow, k.green, k.red),
      const SizedBox(height: 12),
      _bars('Grafik Tarik & Setor Tunai', 'Ungu: Tarik $tn kali, ${money(ts)}\nBiru: Setor $sn kali, ${money(ss)}', moves, const Color(0xFFA855F7), const Color(0xFF38BDF8)),
      const SizedBox(height: 12),
      _composition('EXPENSE', 'Komposisi Pengeluaran'),
      const SizedBox(height: 12),
      _composition('INCOME', 'Komposisi Penghasilan'),
    ]);
  }
}

class _Donut extends CustomPainter {
  final List<num> parts;
  final Color empty;
  _Donut(this.parts, this.empty);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(11);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..color = empty;
    if (parts.isEmpty) canvas.drawArc(rect, 0, 2 * pi, false, paint);
    var start = -pi / 2;
    for (var i = 0; i < parts.length; i++) {
      final sweep = parts[i] * 2 * pi;
      canvas.drawArc(rect, start, sweep, false, paint..color = _pie[i % _pie.length]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Donut old) => true;
}

class CategoryDetail extends StatelessWidget {
  final String type, name, month, year;
  const CategoryDetail({super.key, required this.type, required this.name, required this.month, required this.year});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Rincian: $name')),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final rows = app.trx
              .where((t) => t.type == type && t.categoryName == name && (year == 'ALL' || t.trxDate.startsWith(year)) && (month == 'ALL' || t.trxDate.substring(5, 7) == month))
              .toList();
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('${rows.length} transaksi • ${money(rows.fold<num>(0, (a, t) => a + t.amount))}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            TrxGroups(rows: rows, scope: 'cat', onEdit: (t) => editTrx(context, t), onDelete: (t) => deleteTrx(context, t)),
          ]);
        },
      ),
    );
  }
}
