import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'logic.dart';
import 'models.dart';

/// Satu-satunya sumber data aplikasi. Halaman cukup mendengarkan objek ini.
final AppState app = AppState();

String genId(String p) {
  final r = Random().nextInt(0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0');
  return '$p-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}$r';
}

class AppState extends ChangeNotifier {
  List<Trx> trx = [];
  List<Cat> cats = [];
  List<Note> notes = [];
  BijakConfig? bijak;
  bool loading = false;
  String? error;
  bool mask = true;
  ThemeMode themeMode = ThemeMode.system;

  SupabaseClient get sb => Supabase.instance.client;
  String get uid => sb.auth.currentUser!.id;
  String get email => sb.auth.currentUser?.email ?? '-';

  Future<void> initPrefs() async {
    final p = await SharedPreferences.getInstance();
    mask = p.getBool('mask') ?? true;
    final i = p.getInt('theme') ?? 0;
    themeMode = ThemeMode.values[(i < 0 || i > 2) ? 0 : i];
  }

  Future<void> toggleMask() async {
    mask = !mask;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('mask', mask);
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt('theme', m.index);
  }

  void clear() {
    trx = [];
    cats = [];
    notes = [];
    bijak = null;
    error = null;
    notifyListeners();
  }

  Future<void> load() async {
    if (sb.auth.currentUser == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final t = await sb.from('transactions').select();
      final c = await sb.from('categories').select().eq('is_active', true);
      final n = await sb.from('calendar_notes').select();
      trx = t.map((e) => Trx.fromMap(e)).toList()..sort(trxCompare);
      cats = c.map((e) => Cat.fromMap(e)).toList();
      notes = n.map((e) => Note.fromMap(e)).toList();
      try {
        final b = await sb.from('bijak_settings').select('config').maybeSingle();
        bijak = b == null ? null : BijakConfig.fromJson(Map<String, dynamic>.from(b['config'] as Map));
      } catch (_) {
        bijak = null; // tabel Bijak belum ada
      }
    } catch (e) {
      error = 'Gagal memuat data: $e';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> saveTransaction({
    Trx? edit,
    required String jenis, // EXPENSE | INCOME | TARIK | SETOR
    String? method,
    Cat? cat,
    required num amount,
    required String date,
    required String note,
  }) async {
    final transfer = jenis == 'TARIK' || jenis == 'SETOR';
    final Map<String, dynamic> base = {'amount': amount, 'trx_date': date, 'note': note};

    if (edit != null) {
      final partner = transfer ? findTransferPartner(trx, edit) : null;
      final Map<String, dynamic> upd = transfer
          ? base
          : {
              ...base,
              'type': jenis,
              'payment_method': method,
              'category_id': cat?.categoryId,
              'category_name': cat?.name,
            };
      await sb.from('transactions').update(upd).eq('trx_id', edit.trxId);
      if (partner != null) {
        await sb.from('transactions').update(base).eq('trx_id', partner.trxId);
      }
    } else {
      final rows = <Map<String, dynamic>>[];
      if (transfer) {
        final fromBank = jenis == 'TARIK';
        final name = fromBank ? 'Tarik Tunai' : 'Setor Tunai';
        rows.add({'type': 'EXPENSE', 'payment_method': fromBank ? 'BANK' : 'CASH', 'category_name': name});
        rows.add({'type': 'INCOME', 'payment_method': fromBank ? 'CASH' : 'BANK', 'category_name': name});
      } else {
        rows.add({
          'type': jenis,
          'payment_method': method,
          'category_id': cat?.categoryId,
          'category_name': cat?.name,
        });
      }
      final time = nowTime();
      final ins = rows
          .map((r) => <String, dynamic>{
                'trx_id': genId('TRX'),
                'user_id': uid,
                'auth_user_id': uid,
                'trx_time': time,
                ...r,
                ...base,
              })
          .toList();
      try {
        await sb.from('transactions').insert(ins);
      } on PostgrestException catch (e) {
        if (!e.message.contains('trx_time')) rethrow;
        // Kolom jam belum dibuat di database: simpan tanpa jam.
        await sb.from('transactions').insert(ins.map((r) => Map<String, dynamic>.from(r)..remove('trx_time')).toList());
      }
    }
    await load();
  }

  Future<void> deleteTransaction(Trx t) async {
    final partner = findTransferPartner(trx, t);
    await sb.from('transactions').delete().eq('trx_id', t.trxId);
    if (partner != null) {
      await sb.from('transactions').delete().eq('trx_id', partner.trxId);
    }
    await load();
  }

  Future<String> addCategory(String name, String type) async {
    final id = genId('CAT');
    await sb.from('categories').insert({
      'category_id': id,
      'user_id': uid,
      'auth_user_id': uid,
      'name': name,
      'type': type,
      'is_active': true,
    });
    await load();
    return id;
  }

  Future<void> deleteCategory(String categoryId) async {
    await sb.from('categories').update({'is_active': false}).eq('category_id', categoryId);
    await load();
  }

  Future<void> signOut() async {
    await sb.auth.signOut();
    clear();
  }
}
