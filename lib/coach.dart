import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'logic.dart';
import 'state.dart';
import 'ui.dart';

String _svg(String level) {
  const ink = '#2B1B12';
  final bg = {'sangat': '#DCFCE7', 'lumayan': '#E0F2FE', 'okelah': '#FEF9C3', 'kurang': '#FEE2E2'}[level];
  String ln(String d) => '<path d="$d" stroke="$ink" stroke-width="2.8" fill="none" stroke-linecap="round"/>';
  const dots = '<circle cx="51" cy="53" r="3.4" fill="$ink"/><circle cx="69" cy="53" r="3.4" fill="$ink"/>';
  final face = switch (level) {
    'sangat' => '${ln('M44 54 Q50 46 56 54')}${ln('M64 54 Q70 46 76 54')}<path d="M48 64 Q60 80 72 64 Z" fill="#7A2E2E"/>',
    'lumayan' => '$dots${ln('M50 65 Q60 73 70 65')}',
    'kurang' => '$dots${ln('M44 41 L56 45')}${ln('M76 41 L64 45')}${ln('M51 71 Q60 63 69 71')}<path d="M90 34 q5 8 0 12 q-5 -4 0 -12z" fill="#60A5FA"/>',
    _ => '$dots${ln('M45 44 L56 44')}${ln('M64 44 L75 44')}${ln('M52 67 L68 67')}',
  };
  return '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg"><defs><clipPath id="c"><circle cx="60" cy="60" r="58"/></clipPath></defs>'
      '<circle cx="60" cy="60" r="58" fill="$bg"/><g clip-path="url(#c)"><rect x="52" y="76" width="16" height="18" rx="6" fill="#E3AE88"/>'
      '<path d="M12 124 C12 98 34 90 60 90 C86 90 108 98 108 124Z" fill="#16A34A"/><path d="M48 90 L60 102 L72 90Z" fill="#E3AE88"/>'
      '<circle cx="33" cy="57" r="5.5" fill="#E9B896"/><circle cx="87" cy="57" r="5.5" fill="#E9B896"/><ellipse cx="60" cy="54" rx="26" ry="28" fill="#F2C4A0"/>'
      '<path d="M33 52 C30 26 46 15 62 16 C80 16 91 30 87 52 C82 41 72 35 60 35 C48 35 39 41 33 52Z" fill="#3B2A20"/>'
      '<circle cx="44" cy="63" r="5" fill="#F9A8A8" opacity=".55"/><circle cx="76" cy="63" r="5" fill="#F9A8A8" opacity=".55"/>$face</g></svg>';
}

class CoachCard extends StatelessWidget {
  const CoachCard({super.key});

  @override
  Widget build(BuildContext context) {
    var level = 'okelah', title = 'Bijak belum aktif', text = 'Aktifkan Bijak agar pengelolaan uangmu bisa dinilai.';
    if (app.bijak != null) {
      final ym = todayIso().substring(0, 7);
      final c = bijakCalc(app.trx, app.bijak!, ym, ym);
      if (c.income <= 0) {
        title = 'Belum ada pemasukan bulan ini';
        text = 'Catat pemasukan dulu supaya penilaian bisa dihitung.';
      } else {
        final limits = c.pockets.where((p) => p.pocket.kind == 'limit');
        final over = limits.where((p) => p.state == 'over').toList();
        final warn = limits.where((p) => p.state == 'warn' || p.state == 'full').toList();
        final found = c.pockets.where((p) => p.pocket.key == 'tabungan').toList();
        final tab = found.isEmpty ? null : found.first;
        final allDone = ['darurat', 'investasi', 'tabungan'].every((k) => c.pockets.any((p) => p.pocket.key == k && p.state == 'done'));
        if ((tab != null && tab.spent < 0) || over.length >= 2) {
          level = 'kurang';
        } else if (over.length == 1 || (tab != null && tab.state != 'done')) {
          level = 'okelah';
        } else if (warn.isNotEmpty || !allDone) {
          level = 'lumayan';
        } else {
          level = 'sangat';
        }
        title = {
          'sangat': 'Luar biasa, pengelolaan uangmu sangat baik!',
          'lumayan': 'Lumayan baik, tinggal sedikit lagi',
          'okelah': 'Okelah, masih ada yang perlu dijaga',
          'kurang': 'Kurang baik, yuk rem pengeluaran',
        }[level]!;
        final notes = [
          for (final p in over) '${p.pocket.name} melebihi batas ${money(p.spent - p.limit)}',
          for (final p in warn) '${p.pocket.name} hampir mencapai batas',
          if (tab != null && tab.spent < 0) 'Tabungan minus ${money(-tab.spent)}' else if (tab != null && tab.state != 'done') 'Tabungan masih di bawah target',
        ];
        text = notes.isEmpty ? 'Semua pos terkendali dan Tabungan di atas target. Pertahankan!' : '${notes.join('. ')}.';
      }
    }
    final k = Tk.of(context);
    return GlassCard(
      child: Row(children: [
        SvgPicture.string(_svg(level), width: 96, height: 96),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Penilaian Bijak (real-time, bulan berjalan)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: k.muted)),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(text, style: TextStyle(fontSize: 12.5, color: k.muted)),
          ]),
        ),
      ]),
    );
  }
}
