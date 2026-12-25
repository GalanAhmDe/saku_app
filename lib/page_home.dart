import 'package:flutter/material.dart';
import 'dashboard_charts.dart';
import 'logic.dart';
import 'page_bijak.dart';
import 'page_pdf.dart';
import 'state.dart';
import 'ui.dart';
import 'page_trx.dart';

class DashboardPage extends StatelessWidget {
  final VoidCallback onSeeAll;
  final VoidCallback onCatat;
  const DashboardPage({super.key, required this.onSeeAll, required this.onCatat});

  Widget _mini(BuildContext context, String label, String value, Color color, String sub) {
    final k = Tk.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: k.muted)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: color)),
          ),
          Text(sub, style: TextStyle(fontSize: 11.5, color: k.muted)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = Tk.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final b = computeBalances(app.trx);
        return RefreshIndicator(
          onRefresh: app.load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashboardHeader(onCatat: onCatat),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(gradient: k.hero, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const Expanded(child: Text('Total Aset', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600))),
                    IconButton(
                      onPressed: app.toggleMask,
                      icon: Icon(app.mask ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white, size: 18),
                      style: IconButton.styleFrom(backgroundColor: Colors.white24, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    ),
                  ]),
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(money(b.total), style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w700))),
                  const Text('Rekening + Cash', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _mini(context, 'Rekening', money(b.bank), k.blue, 'Saldo rekening')),
                const SizedBox(width: 12),
                Expanded(child: _mini(context, 'Cash', money(b.cash), cGreen, 'Saldo tunai')),
              ]),
              const SizedBox(height: 16),
              const DashboardCharts(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Transaksi Terbaru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  OutlinedButton(
                    style: secondaryStyle(context),
                    onPressed: onSeeAll,
                    child: const Text('Lihat Semua', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TrxGroups(
                rows: app.trx.take(8).toList(),
                scope: 'dash',
                onEdit: (t) => editTrx(context, t),
                onDelete: (t) => deleteTrx(context, t),
              ),
            ],
          ),
        );
      },
    );
  }
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final k = Tk.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Row(
                children: [
                  const BrandLogo(size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Akun', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: k.muted)),
                        Text(app.email, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.pie_chart_outline, color: k.green),
                title: const Text('Bijak', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BijakPage())),
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.picture_as_pdf_outlined, color: k.green),
                title: const Text('Laporan PDF', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PdfPage())),
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tema', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                      ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                    ],
                    selected: {app.themeMode},
                    onSelectionChanged: (s) => app.setTheme(s.first),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.logout, color: k.red),
                title: Text('Keluar', style: TextStyle(color: k.red, fontWeight: FontWeight.w700)),
                onTap: () async {
                  final ok = await confirmDialog(context, title: 'Keluar', message: 'Keluar dari akun ini?', ok: 'Keluar', danger: true);
                  if (ok) await app.signOut();
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
