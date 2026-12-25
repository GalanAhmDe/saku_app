import 'package:flutter/material.dart';
import 'logic.dart';
import 'models.dart';
import 'state.dart';
import 'theme.dart';

export 'theme.dart';

const cGreen = Color(0xFF16A34A);
const cRed = Color(0xFFDC2626);
const cBlue = Color(0xFF0284C7);
const cPurple = Color(0xFF9333EA);
const cAmber = Color(0xFFD97706);

/// Nominal yang ikut tersembunyi saat ikon mata aktif.
String money(num n) => app.mask ? 'Rp ****' : formatRp(n);

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String ok = 'Ya',
  bool danger = false,
}) async {
  final t = Tk.of(context);
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: t.cardBorder)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      content: Text(message),
      actions: [
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          GradientButton(label: ok, danger: danger, onPressed: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 6),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: t.text,
              side: BorderSide(color: t.muted, width: 1.4),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ),
        ]),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg, {bool error = false}) {
  final t = Tk.of(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg, style: TextStyle(color: error ? Colors.white : t.text, fontWeight: FontWeight.w600)),
      backgroundColor: error ? cRed : t.surface,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: error ? cRed : t.cardBorder)),
    ),
  );
}

/// Pilihan dropdown dengan label di atas, gaya sama seperti kolom isian di situs.
class Drop<T> extends StatelessWidget {
  final String label;
  final String hint;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const Drop({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final t = Tk.of(context);
    return InputDecorator(
      isEmpty: value == null,
      decoration: fieldDeco(context, label).copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: t.surface,
          borderRadius: BorderRadius.circular(12),
          hint: Text(hint, style: TextStyle(color: t.muted)),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

Widget badge(String text, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.withAlpha(36), borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c)),
    );

class TrxTile extends StatelessWidget {
  final Trx t;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TrxTile({super.key, required this.t, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final k = Tk.of(context);
    final income = t.type == 'INCOME';
    final cash = t.paymentMethod == 'CASH';
    final time = (t.trxTime != null && t.trxTime!.length >= 5) ? ' • ${t.trxTime!.substring(0, 5)}' : '';
    final small = TextStyle(fontSize: 12, color: k.muted, fontWeight: FontWeight.w500);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
      decoration: BoxDecoration(
        color: k.subtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: k.border),
        boxShadow: raised(k.border, depth: 3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(t.categoryName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    badge(income ? 'Pemasukan' : 'Pengeluaran', income ? k.green : k.red),
                    badge(cash ? 'Cash' : 'Rekening', cash ? cPurple : k.blue),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${t.trxDate}$time', style: small),
                Text(t.note.isEmpty ? 'Tanpa catatan' : t.note, style: small),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  '${income ? '+' : '-'} ${money(t.amount)}',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: income ? k.green : k.red),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RoundIconBtn(icon: Icons.edit_outlined, tooltip: 'Edit', color: k.amber, size: 32, onTap: onEdit),
                  RoundIconBtn(icon: Icons.delete_outline, tooltip: 'Hapus', color: k.red, size: 32, onTap: onDelete),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tanggal dengan lebih dari satu transaksi menjadi dropdown berjudul hari.
class TrxGroups extends StatelessWidget {
  final List<Trx> rows;
  final String scope;
  final void Function(Trx) onEdit;
  final void Function(Trx) onDelete;

  const TrxGroups({
    super.key,
    required this.rows,
    required this.scope,
    required this.onEdit,
    required this.onDelete,
  });

  Widget _tile(Trx t) => TrxTile(t: t, onEdit: () => onEdit(t), onDelete: () => onDelete(t));

  @override
  Widget build(BuildContext context) {
    final k = Tk.of(context);
    if (rows.isEmpty) {
      return const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Belum ada transaksi.')));
    }
    final groups = groupByDate(rows);
    return Column(
      children: [
        for (var i = 0; i < groups.length; i++)
          if (groups[i].rows.length == 1 && groups[i].date.compareTo(todayIso()) >= 0)
            _tile(groups[i].rows.first)
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: GlassCard(
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ExpansionTile(
                    key: PageStorageKey('$scope-${groups[i].date}'),
                    initiallyExpanded: i == 0,
                    shape: const Border(),
                    collapsedShape: const Border(),
                    iconColor: k.green,
                    collapsedIconColor: k.muted,
                    title: Text(dayLabel(groups[i].date), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: k.amber)),
                    subtitle: Text(_summary(groups[i].rows), style: TextStyle(fontSize: 12, color: k.muted)),
                    childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    children: groups[i].rows.map(_tile).toList(),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  String _summary(List<Trx> g) {
    num inc = 0, exp = 0;
    for (final t in g) {
      if (isTransferCat(t.categoryName)) continue;
      if (t.type == 'INCOME') inc += t.amount;
      if (t.type == 'EXPENSE') exp += t.amount;
    }
    return '${g.length} transaksi • Masuk ${money(inc)} • Keluar ${money(exp)}';
  }
}
