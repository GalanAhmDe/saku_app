import 'package:flutter/material.dart';
import 'logic.dart';
import 'ui.dart';

/// Baris [bulan] [tahun] [cari] (+ tambah) selebar layar.
class PeriodBar extends StatelessWidget {
  final String month, year;
  final List<String> years;
  final ValueChanged<String> onMonth, onYear;
  final VoidCallback onSearch;
  final VoidCallback? onAdd;
  const PeriodBar({super.key, required this.month, required this.year, required this.years, required this.onMonth, required this.onYear, required this.onSearch, this.onAdd});

  @override
  Widget build(BuildContext context) {
    final k = Tk.of(context);
    Widget pick(String value, Map<String, String> items, ValueChanged<String> set) => Expanded(
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: k.surface, border: Border.all(color: k.border), borderRadius: BorderRadius.circular(12), boxShadow: raised(k.border, depth: 3)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                isDense: true,
                style: DefaultTextStyle.of(context).style.copyWith(fontSize: 12.5, fontWeight: FontWeight.w600, color: k.text),
                items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => set(v!),
              ),
            ),
          ),
        );
    return Row(children: [
      pick(month, {'ALL': 'Semua', for (var i = 0; i < 12; i++) '${i + 1}'.padLeft(2, '0'): monthNames[i]}, onMonth),
      const SizedBox(width: 8),
      pick(year, {'ALL': 'Semua', for (final y in years) y: y}, onYear),
      RoundIconBtn(tooltip: 'Cari', icon: Icons.search, size: 42, onTap: onSearch),
      if (onAdd != null) RoundIconBtn(tooltip: 'Catat Transaksi', icon: Icons.add, size: 42, onTap: onAdd!),
    ]);
  }
}
