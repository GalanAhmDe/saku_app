import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'coach.dart';
import 'logic.dart';
import 'models.dart';
import 'period_bar.dart';
import 'state.dart';
import 'ui.dart';

const _green = PdfColor.fromInt(0xFF16A34A);

String _p(int n) => '$n'.padLeft(2, '0');

class PdfPage extends StatefulWidget {
  const PdfPage({super.key});
  @override
  State<PdfPage> createState() => _PdfPageState();
}

class _PdfPageState extends State<PdfPage> {
  String month = _p(DateTime.now().month);
  String year = '${DateTime.now().year}';
  bool hide = app.mask;

  String _rp(num n) => hide ? 'Rp ****' : formatRp(n);

  List<Trx> get rows => app.trx.where((t) => (year == 'ALL' || t.trxDate.startsWith(year)) && (month == 'ALL' || t.trxDate.substring(5, 7) == month)).toList();

  String get period {
    final m = month == 'ALL' ? 'Semua bulan' : monthNames[int.parse(month) - 1];
    return '$m ${year == 'ALL' ? '(semua tahun)' : year}';
  }

  num _sum(String type) => rows.where((t) => t.type == type && !isTransferCat(t.categoryName)).fold<num>(0, (a, t) => a + t.amount);

  pw.Widget _table(List<String> head, List<List<String>> data, {Map<int, pw.TableColumnWidth>? widths}) => pw.TableHelper.fromTextArray(
        columnWidths: widths,
        cellPadding: const pw.EdgeInsets.all(4),
        headers: head,
        data: data,
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 8),
        headerDecoration: const pw.BoxDecoration(color: _green),
        cellStyle: const pw.TextStyle(fontSize: 8),
      );

  pw.Widget _title(String s) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(s, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      );

  pw.Widget _card(String label, String value) => pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.all(3),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
            pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ]),
        ),
      );

  Future<void> _print(bool formal) async {
    final list = rows;
    final bal = computeBalances(app.trx);
    final income = _sum('INCOME'), expense = _sum('EXPENSE');
    final cash = cashMoveStats(list);
    final cats = <(String, String), num>{};
    for (final t in list.where((t) => !isTransferCat(t.categoryName))) {
      final key = (t.type == 'INCOME' ? 'Pemasukan' : 'Pengeluaran', t.categoryName);
      cats[key] = (cats[key] ?? 0) + t.amount;
    }
    // Bijak memakai satu bulan: bulan terpilih, atau bulan ini jika periodenya lebih luas.
    final ym = month != 'ALL' && year != 'ALL' ? '$year-$month' : todayIso().substring(0, 7);
    final bijak = app.bijak == null ? null : bijakCalc(app.trx, app.bijak!, ym, todayIso().substring(0, 7));

    final doc = pw.Document();
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      maxPages: 500,
      build: (_) => [
        pw.Text('SAKU', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _green)),
        pw.Text('Laporan Keuangan - $period'),
        pw.Text('Tanggal cetak: ${todayIso()}', style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 10),
        if (formal) ...[
          _title('Ringkasan'),
          _table(['Keterangan', 'Jumlah'], [
            ['Total pemasukan', _rp(income)],
            ['Total pengeluaran', _rp(expense)],
            ['Selisih periode', _rp(income - expense)],
            ['Saldo rekening saat ini', _rp(bal.bank)],
            ['Saldo cash saat ini', _rp(bal.cash)],
            ['Total aset saat ini', _rp(bal.total)],
          ]),
        ] else ...[
          pw.Row(children: [_card('Pemasukan', _rp(income)), _card('Pengeluaran', _rp(expense))]),
          pw.Row(children: [_card('Rekening / Cash', '${_rp(bal.bank)} / ${_rp(bal.cash)}'), _card('Total Aset', _rp(bal.total))]),
        ],
        if (bijak != null) ...[
          _title('Rencana Bijak - ${monthNames[int.parse(ym.substring(5)) - 1]} ${ym.substring(0, 4)}'),
          _table(['Kantong', 'Porsi', 'Batas / Target', 'Terpakai / Terkumpul'], [
            for (final x in bijak.pockets) [x.pocket.name, '${x.pocket.pct}%', _rp(x.limit), _rp(x.spent)],
          ]),
        ],
        if (cash.tarikN + cash.setorN > 0) ...[
          _title('Tarik dan Setor Tunai'),
          _table(['Jenis', 'Frekuensi', 'Total'], [
            ['Tarik Tunai', '${cash.tarikN} kali', _rp(cash.tarikSum)],
            ['Setor Tunai', '${cash.setorN} kali', _rp(cash.setorSum)],
          ]),
        ],
        if (formal) ...[
          _title('Rekap Kategori'),
          _table(['Jenis', 'Kategori', 'Jumlah'], [for (final e in cats.entries) [e.key.$1, e.key.$2, _rp(e.value)]]),
          _title('Rincian Transaksi'),
          _table(['No', 'Tanggal', 'Jam', 'Jenis', 'Kategori', 'Sumber', 'Catatan', 'Jumlah'], [
            for (var i = 0; i < list.length; i++)
              [
                '${i + 1}',
                '${dayName(list[i].trxDate)}, ${list[i].trxDate}',
                (list[i].trxTime ?? '').length >= 5 ? list[i].trxTime!.substring(0, 5) : '-',
                list[i].type == 'INCOME' ? 'Masuk' : 'Keluar',
                list[i].categoryName,
                list[i].paymentMethod == 'CASH' ? 'Cash' : 'Rekening',
                list[i].note.isEmpty ? '-' : list[i].note,
                _rp(list[i].amount),
              ],
          ], widths: const {
            0: pw.FixedColumnWidth(22),
            1: pw.FixedColumnWidth(86),
            2: pw.FixedColumnWidth(32),
            3: pw.FixedColumnWidth(36),
            4: pw.FlexColumnWidth(2),
            5: pw.FixedColumnWidth(48),
            6: pw.FlexColumnWidth(3),
            7: pw.FixedColumnWidth(68),
          }),
          pw.SizedBox(height: 12),
          pw.Text('Dokumen ini dibuat otomatis oleh aplikasi SAKU.', style: const pw.TextStyle(fontSize: 8)),
        ] else ...[
          _title('Riwayat Transaksi'),
          for (final t in list)
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 4),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6))),
              child: pw.Row(children: [
                pw.Expanded(child: pw.Text('${t.categoryName} - ${t.paymentMethod == 'CASH' ? 'Cash' : 'Rekening'}\n${t.trxDate}  ${t.note}', style: const pw.TextStyle(fontSize: 9))),
                pw.Text('${t.type == 'INCOME' ? '+' : '-'} ${_rp(t.amount)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: t.type == 'INCOME' ? _green : PdfColors.red)),
              ]),
            ),
        ],
      ],
    ));
    try {
      await Printing.layoutPdf(name: 'SAKU $period', onLayout: (_) => doc.save());
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _content(context));

  Widget _content(BuildContext context) {
    final years = {'${DateTime.now().year}', ...app.trx.map((t) => t.trxDate.substring(0, 4))}.toList()..sort();
    final k = Tk.of(context);
    return ListView(padding: const EdgeInsets.all(12), children: [
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Pilih Periode Laporan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          PeriodBar(month: month, year: year, years: years, onMonth: (v) => setState(() => month = v), onYear: (v) => setState(() => year = v), onSearch: app.load),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GradientButton(label: 'PDF Kreatif', onPressed: () => _print(false))),
            const SizedBox(width: 8),
            Expanded(child: GradientButton(label: 'PDF Formal', onPressed: () => _print(true))),
            RoundIconBtn(tooltip: 'Sembunyikan nominal di PDF', icon: hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 46, onTap: () => setState(() => hide = !hide)),
          ]),
        ]),
      ),
      const SizedBox(height: 14),
      CoachCard(key: UniqueKey()),
    ]);
  }
}
