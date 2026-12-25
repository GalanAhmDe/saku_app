import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'logic.dart';
import 'models.dart';
import 'state.dart';
import 'ui.dart';

Future<void> editTrx(BuildContext context, Trx t) async {
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CatatPage(edit: t)));
}

Future<void> deleteTrx(BuildContext context, Trx t) async {
  final partner = findTransferPartner(app.trx, t);
  final ok = await confirmDialog(
    context,
    title: 'Hapus Transaksi',
    message: partner != null
        ? 'Transaksi ini bagian dari ${t.categoryName}. Pasangannya (${partner.paymentMethod == 'CASH' ? 'Cash' : 'Rekening'}) ikut dihapus. Lanjutkan?'
        : 'Yakin menghapus transaksi ini? Saldo Rekening/Cash akan disesuaikan.',
    ok: 'Ya, Hapus',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  try {
    await app.deleteTransaction(t);
    if (context.mounted) toast(context, 'Transaksi dihapus.');
  } catch (e) {
    if (context.mounted) toast(context, '$e', error: true);
  }
}

/// Form catat transaksi. Dipakai sebagai tab (baru) dan sebagai halaman edit.
class CatatPage extends StatefulWidget {
  final Trx? edit;
  const CatatPage({super.key, this.edit});

  @override
  State<CatatPage> createState() => _CatatPageState();
}

class _CatatPageState extends State<CatatPage> {
  String? jenis; // EXPENSE | INCOME | TARIK | SETOR
  String? method; // BANK | CASH
  String? catId;
  final amount = TextEditingController();
  final note = TextEditingController();
  DateTime date = DateTime.now();
  bool saving = false;

  bool get transfer => jenis == 'TARIK' || jenis == 'SETOR';

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    if (e != null) {
      if (isTransferCat(e.categoryName)) {
        jenis = e.categoryName.toLowerCase() == 'tarik tunai' ? 'TARIK' : 'SETOR';
      } else {
        jenis = e.type;
        method = e.paymentMethod;
        catId = e.categoryId;
      }
      amount.text = e.amount.round().toString();
      note.text = e.note;
      date = DateTime.tryParse(e.trxDate) ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      jenis = null;
      method = null;
      catId = null;
      amount.clear();
      note.clear();
      date = DateTime.now();
    });
  }

  List<Cat> _cats() {
    if (jenis != 'EXPENSE' && jenis != 'INCOME') return [];
    final l = app.cats.where((c) => c.type == jenis && !isTransferCat(c.name)).toList();
    l.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return l;
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => date = d);
  }

  Future<void> _addCategory() async {
    if (jenis != 'EXPENSE' && jenis != 'INCOME') {
      toast(context, 'Pilih jenis Pengeluaran atau Pemasukan dulu.', error: true);
      return;
    }
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kategori Baru'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Nama kategori')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Tambah')),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    if (isTransferCat(name)) {
      toast(context, 'Tarik/Setor Tunai adalah jenis transaksi, bukan kategori.', error: true);
      return;
    }
    try {
      final id = await app.addCategory(name, jenis!);
      if (mounted) {
        setState(() => catId = id);
        toast(context, 'Kategori ditambahkan.');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Future<void> _deleteCategory() async {
    if (catId == null) {
      toast(context, 'Pilih kategori yang mau dihapus.', error: true);
      return;
    }
    final c = app.cats.where((x) => x.categoryId == catId).toList();
    if (c.isEmpty) return;
    final ok = await confirmDialog(
      context,
      title: 'Hapus Kategori',
      message: 'Hapus kategori "${c.first.name}"? Transaksi lama tetap tersimpan.',
      ok: 'Ya, Hapus',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await app.deleteCategory(catId!);
      if (mounted) {
        setState(() => catId = null);
        toast(context, 'Kategori dihapus.');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Future<void> _save() async {
    if (jenis == null) return toast(context, 'Pilih jenis transaksi.', error: true);
    if (!transfer && method == null) return toast(context, 'Pilih sumber dana.', error: true);
    if (!transfer && catId == null) return toast(context, 'Pilih kategori.', error: true);
    final amt = int.tryParse(amount.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (amt == null || amt <= 0) return toast(context, 'Isi nominal dengan benar.', error: true);

    final iso = isoDate(date);
    final verb = jenis == 'TARIK' ? 'Tarik Tunai' : 'Setor Tunai';
    final msg = transfer && widget.edit == null
        ? '$verb ${formatRp(amt)} pada $iso. Otomatis tercatat 2 transaksi: ${jenis == 'TARIK' ? 'keluar dari Rekening dan masuk ke Cash' : 'keluar dari Cash dan masuk ke Rekening'}.'
        : '${widget.edit == null ? 'Catat transaksi baru' : 'Simpan perubahan transaksi'} sebesar ${formatRp(amt)} pada $iso?';
    final ok = await confirmDialog(
      context,
      title: widget.edit == null ? 'Simpan Transaksi' : 'Perbarui Transaksi',
      message: msg,
      ok: widget.edit == null ? 'Simpan' : 'Perbarui',
    );
    if (!ok || !mounted) return;

    setState(() => saving = true);
    try {
      Cat? cat;
      for (final c in app.cats) {
        if (c.categoryId == catId) cat = c;
      }
      await app.saveTransaction(
        edit: widget.edit,
        jenis: jenis!,
        method: method,
        cat: cat,
        amount: amt,
        date: iso,
        note: note.text.trim(),
      );
      if (!mounted) return;
      toast(context, widget.edit == null ? 'Transaksi tersimpan.' : 'Transaksi diperbarui.');
      if (widget.edit != null) {
        Navigator.of(context).pop();
      } else {
        _reset();
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final cats = _cats();
        final catValue = cats.any((c) => c.categoryId == catId) ? catId : null;
        final body = ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Drop<String>(
              label: 'Jenis Transaksi',
              hint: 'Pilih jenis...',
              value: jenis,
              items: const [
                DropdownMenuItem(value: 'EXPENSE', child: Text('Pengeluaran')),
                DropdownMenuItem(value: 'INCOME', child: Text('Pemasukan')),
                DropdownMenuItem(value: 'TARIK', child: Text('Tarik Tunai')),
                DropdownMenuItem(value: 'SETOR', child: Text('Setor Tunai')),
              ],
              onChanged: widget.edit != null && isTransferCat(widget.edit!.categoryName)
                  ? (_) {}
                  : (v) => setState(() {
                        jenis = v;
                        catId = null;
                      }),
            ),
              ),
              if (!transfer) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Drop<String>(
                label: 'Sumber / Alur Dana',
                hint: 'Pilih sumber...',
                value: method,
                items: const [
                  DropdownMenuItem(value: 'BANK', child: Text('Rekening')),
                  DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                ],
                onChanged: (v) => setState(() => method = v),
              ),
                ),
              ],
            ]),
            const SizedBox(height: 12),
            if (transfer)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  jenis == 'TARIK' ? 'Tarik Tunai: Rekening berkurang, Cash bertambah (2 transaksi otomatis).' : 'Setor Tunai: Cash berkurang, Rekening bertambah (2 transaksi otomatis).',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else ...[
              Row(children: [
                Expanded(
                  child: Drop<String>(
                    label: 'Kategori',
                    hint: jenis == null ? 'Pilih jenis dulu' : 'Pilih kategori...',
                    value: catValue,
                    items: cats.map((c) => DropdownMenuItem(value: c.categoryId, child: Text(c.name))).toList(),
                    onChanged: (v) => setState(() => catId = v),
                  ),
                ),
                RoundIconBtn(tooltip: 'Tambah kategori', icon: Icons.add, color: cGreen, size: 46, onTap: _addCategory),
                RoundIconBtn(tooltip: 'Hapus kategori', icon: Icons.delete_outline, color: cRed, size: 46, onTap: _deleteCategory),
              ]),
              const SizedBox(height: 12),
            ],
            Row(children: [
              Expanded(
                child: TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: fieldDeco(context, 'Nominal (Rp)', hint: '35000'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: fieldDeco(context, 'Tanggal'),
                    child: Text(isoDate(date)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: fieldDeco(context, 'Catatan (opsional)', hint: 'Contoh: makan siang / transfer'),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GradientButton(label: widget.edit == null ? 'Simpan Transaksi' : 'Perbarui', loading: saving, onPressed: saving ? null : _save),
                ),
                if (widget.edit == null) ...[
                  const SizedBox(width: 10),
                  Expanded(child: GradientButton(label: 'Reset', danger: true, onPressed: _reset)),
                ],
              ],
            ),
          ],
        );
        if (widget.edit == null) return body;
        final k = Tk.of(context);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit Transaksi', style: TextStyle(fontWeight: FontWeight.w800)),
            backgroundColor: k.surface,
            foregroundColor: k.text,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            shape: Border(bottom: BorderSide(color: k.border)),
          ),
          body: body,
        );
      },
    );
  }
}

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  String jenisF = 'ALL';
  String srcF = 'ALL';
  final q = TextEditingController();

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final s = q.text.trim().toLowerCase();
        final rows = app.trx.where((t) {
          final tr = isTransferCat(t.categoryName);
          if (jenisF == 'INCOME' && (t.type != 'INCOME' || tr)) return false;
          if (jenisF == 'EXPENSE' && (t.type != 'EXPENSE' || tr)) return false;
          if (jenisF == 'TRANSFER' && !tr) return false;
          if (srcF != 'ALL' && t.paymentMethod != srcF) return false;
          if (s.isNotEmpty && !'${t.categoryName} ${t.note}'.toLowerCase().contains(s)) return false;
          return true;
        }).toList();
        return RefreshIndicator(
          onRefresh: app.load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Drop<String>(
                      label: 'Jenis',
                      hint: 'Semua',
                      value: jenisF,
                      items: const [
                        DropdownMenuItem(value: 'ALL', child: Text('Semua jenis')),
                        DropdownMenuItem(value: 'INCOME', child: Text('Pemasukan')),
                        DropdownMenuItem(value: 'EXPENSE', child: Text('Pengeluaran')),
                        DropdownMenuItem(value: 'TRANSFER', child: Text('Tarik/Setor')),
                      ],
                      onChanged: (v) => setState(() => jenisF = v ?? 'ALL'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Drop<String>(
                      label: 'Sumber',
                      hint: 'Semua',
                      value: srcF,
                      items: const [
                        DropdownMenuItem(value: 'ALL', child: Text('Rekening & Cash')),
                        DropdownMenuItem(value: 'BANK', child: Text('Rekening')),
                        DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                      ],
                      onChanged: (v) => setState(() => srcF = v ?? 'ALL'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: q,
                onChanged: (_) => setState(() {}),
                decoration: fieldDeco(context, 'Cari kategori / catatan', prefix: const Icon(Icons.search)),
              ),
              const SizedBox(height: 8),
              TrxGroups(rows: rows, scope: 'hist', onEdit: (t) => editTrx(context, t), onDelete: (t) => deleteTrx(context, t)),
            ],
          ),
        );
      },
    );
  }
}
