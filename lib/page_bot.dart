import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'state.dart';
import 'ui.dart';

class BotPage extends StatefulWidget {
  const BotPage({super.key});
  @override
  State<BotPage> createState() => _BotPageState();
}

class _BotPageState extends State<BotPage> {
  String status = 'Memeriksa...';
  String? qr;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    timer?.cancel();
    try {
      final d = await app.sb.from('wa_links').select().eq('user_id', app.uid).maybeSingle();
      if (!mounted) return;
      timer?.cancel();
      setState(() {
        qr = null;
        if (d == null) {
          status = '❌ Belum terhubung. Bot belum bisa digunakan.';
        } else if (d['phone'] != null) {
          status = '✅ Terhubung. Kirim /saku ke chat diri sendiri (+${d['phone']}).';
        } else {
          qr = d['qr'] as String?;
          status = qr == null ? 'Menunggu QR dari server bot...' : 'Scan dari WhatsApp > Perangkat tertaut > Tautkan perangkat.';
          timer = Timer(const Duration(seconds: 3), _check);
        }
      });
    } catch (e) {
      if (mounted) setState(() => status = 'Gagal cek status: $e');
    }
  }

  Future<void> _link(bool connect) async {
    final ok = await confirmDialog(
      context,
      title: connect ? 'Tautkan WhatsApp' : 'Putuskan WhatsApp',
      message: connect ? 'Server bot SAKU akan ditautkan sebagai perangkat di WhatsApp Anda, sehingga pengelola server secara teknis bisa mengakses chat Anda. Ada juga risiko nomor diblokir WhatsApp. Lanjutkan?' : 'Putuskan koneksi bot WhatsApp?',
      ok: connect ? 'Saya Setuju' : 'Putuskan',
      danger: !connect,
    );
    if (!ok) return;
    try {
      await app.sb.from('wa_links').delete().eq('user_id', app.uid);
      if (connect) await app.sb.from('wa_links').insert({'user_id': app.uid});
      await _check();
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    const commands = {
      '/saku': 'Menu utama',
      '/saldo': 'Rekening, cash, dan total',
      '/transaksi': 'Catat transaksi',
      '/riwayat': '10 transaksi terakhir, ubah atau hapus',
      '/laporan': 'Ringkasan bulanan per kategori',
      '/kategori': 'Lihat, tambah, hapus kategori',
      '/catatan': 'Notes dan pengingat WA',
      '/putus': 'Putuskan koneksi',
      '/kembali': 'Mundur satu langkah',
      '/batal': 'Batalkan proses',
    };
    return ListView(padding: const EdgeInsets.all(16), children: [
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Bot WhatsApp SAKU', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(status),
          if (qr != null) Center(child: Container(color: Colors.white, margin: const EdgeInsets.only(top: 12), child: QrImageView(data: qr!, size: 230))),
          const SizedBox(height: 12),
          GradientButton(label: 'Koneksi', onPressed: () => _link(true)),
          TextButton(onPressed: _check, child: const Text('Cek Status')),
          TextButton(onPressed: () => _link(false), child: const Text('Putuskan')),
        ]),
      ),
      const SizedBox(height: 12),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Instruksi (ketik di chat ke diri sendiri)', style: TextStyle(fontWeight: FontWeight.w800)),
          for (final e in commands.entries) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${e.key}  —  ${e.value}')),
        ]),
      ),
    ]);
  }
}
