import 'package:flutter/material.dart';
import 'ui.dart';

/// Menu kapsul mengambang seperti menu samping website, ditaruh di bawah.
class BottomMenu extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const BottomMenu({super.key, required this.selected, required this.onSelect});

  static const _items = [
    (Icons.grid_view_outlined, 'Home'),
    (Icons.add_circle_outline, 'Catat'),
    (Icons.calendar_today_outlined, 'Kalender'),
    (Icons.format_list_bulleted, 'Riwayat'),
    (Icons.pie_chart_outline, 'Bijak'),
    (Icons.insert_drive_file_outlined, 'PDF'),
  ];

  Widget _item(IconData icon, String label, Color color, Color? bg, VoidCallback onTap) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            height: 52,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 21, color: color),
              const SizedBox(height: 3),
              FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: color))),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final k = Tk.of(context);
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: k.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: k.border),
          boxShadow: raised(k.border),
        ),
        child: Row(children: [
          for (var i = 0; i < _items.length; i++)
            _item(_items[i].$1, _items[i].$2, i == selected ? Colors.white : k.text, i == selected ? cGreen : null, () => onSelect(i)),
        ]),
      ),
    );
  }
}
