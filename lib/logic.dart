import 'dart:math';
import 'models.dart';

const monthNames = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];
const dayNames = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

String formatRp(num n) {
  final neg = n < 0;
  final s = n.abs().round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${neg ? '-' : ''}Rp $b';
}

String _p2(int x) => x.toString().padLeft(2, '0');
String isoDate(DateTime d) => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
String todayIso() => isoDate(DateTime.now());
String nowTime() {
  final d = DateTime.now();
  return '${_p2(d.hour)}:${_p2(d.minute)}:${_p2(d.second)}';
}

String dayName(String iso) => dayNames[DateTime.parse(iso).weekday % 7];
String dayLabel(String iso) {
  final d = DateTime.parse(iso);
  return '${dayNames[d.weekday % 7]}, ${d.day} ${monthNames[d.month - 1]} ${d.year}';
}

bool isTransferCat(String n) {
  final l = n.toLowerCase();
  return l == 'tarik tunai' || l == 'setor tunai';
}

bool _isExcluded(String n) => isTransferCat(n) || n.toLowerCase() == 'pengalihan harta' || n.toLowerCase() == 'penyesuaian';

/// Terbaru di atas: tanggal, lalu jam. Data lama tanpa jam berada di bawah.
int trxCompare(Trx a, Trx b) {
  var c = b.trxDate.compareTo(a.trxDate);
  if (c != 0) return c;
  c = (b.trxTime ?? '').compareTo(a.trxTime ?? '');
  if (c != 0) return c;
  return b.trxId.compareTo(a.trxId);
}

class DateGroup {
  final String date;
  final List<Trx> rows;
  DateGroup(this.date, this.rows);
}

List<DateGroup> groupByDate(List<Trx> rows) {
  final groups = <DateGroup>[];
  for (final t in rows) {
    if (groups.isNotEmpty && groups.last.date == t.trxDate) {
      groups.last.rows.add(t);
    } else {
      groups.add(DateGroup(t.trxDate, [t]));
    }
  }
  return groups;
}

class Balances {
  final num bank;
  final num cash;
  const Balances(this.bank, this.cash);
  num get total => bank + cash;
}

Balances computeBalances(List<Trx> all) {
  num bank = 0, cash = 0;
  for (final t in all) {
    final v = t.type == 'INCOME' ? t.amount : -t.amount;
    if (t.paymentMethod == 'CASH') {
      cash += v;
    } else {
      bank += v;
    }
  }
  return Balances(bank, cash);
}

/// Pasangan Tarik/Setor Tunai: sisi lawan pada tanggal, nominal, dan jam yang sama.
Trx? findTransferPartner(List<Trx> all, Trx t) {
  if (!isTransferCat(t.categoryName)) return null;
  for (final o in all) {
    if (o.trxId != t.trxId &&
        o.categoryName == t.categoryName &&
        o.type != t.type &&
        o.trxDate == t.trxDate &&
        o.amount == t.amount &&
        o.paymentMethod != t.paymentMethod &&
        (o.trxTime ?? '') == (t.trxTime ?? '')) {
      return o;
    }
  }
  return null;
}

class CashStats {
  final int tarikN;
  final num tarikSum;
  final int setorN;
  final num setorSum;
  const CashStats(this.tarikN, this.tarikSum, this.setorN, this.setorSum);
}

/// Tiap pasangan dihitung sekali, lewat sisi Rekening.
CashStats cashMoveStats(List<Trx> rows) {
  var tn = 0, sn = 0;
  num ts = 0, ss = 0;
  for (final t in rows) {
    if (t.paymentMethod != 'BANK') continue;
    final n = t.categoryName.toLowerCase();
    if (n == 'tarik tunai' && t.type == 'EXPENSE') {
      tn++;
      ts += t.amount;
    } else if (n == 'setor tunai' && t.type == 'INCOME') {
      sn++;
      ss += t.amount;
    }
  }
  return CashStats(tn, ts, sn, ss);
}

// ===================== BIJAK =====================

class PocketResult {
  final Pocket pocket;
  final int limit;
  final num spent;
  final String state; // ok | warn | full | over | done | none
  final double ratio;
  final bool ongoing;
  final List<MapEntry<String, num>> cats;
  const PocketResult(this.pocket, this.limit, this.spent, this.state, this.ratio, this.ongoing, this.cats);
}

class BijakResult {
  final num income;
  final num spentAll;
  final num unmapped;
  final bool ongoing;
  final List<PocketResult> pockets;
  const BijakResult(this.income, this.spentAll, this.unmapped, this.ongoing, this.pockets);
}

/// Memakai transaksi Rekening dan Cash. Pengalihan Harta serta Tarik/Setor Tunai diabaikan.
/// Pos "limit" mengurangi dana, sisa masuk Tabungan; Dana darurat lalu Investasi diisi dari sisa.
BijakResult bijakCalc(List<Trx> all, BijakConfig cfg, String ym, String todayYm) {
  num income = 0, spentAll = 0, unmapped = 0;
  final spentBy = <String, num>{};
  final byCat = <String, Map<String, num>>{};
  for (final t in all) {
    if (!t.trxDate.startsWith(ym) || _isExcluded(t.categoryName)) continue;
    if (t.type == 'INCOME') {
      income += t.amount;
    } else if (t.type == 'EXPENSE') {
      spentAll += t.amount;
      final k = cfg.map[t.categoryId];
      if (k == null) {
        unmapped += t.amount;
      } else {
        spentBy[k] = (spentBy[k] ?? 0) + t.amount;
        final m = byCat.putIfAbsent(k, () => <String, num>{});
        m[t.categoryName] = (m[t.categoryName] ?? 0) + t.amount;
      }
    }
  }
  final ongoing = ym.compareTo(todayYm) >= 0;
  int limitOf(Pocket p) => (income * p.pct / 100).round();
  num act(String k) => spentBy[k] ?? 0;
  Pocket? find(String k) {
    for (final p in cfg.pockets) {
      if (p.key == k) return p;
    }
    return null;
  }

  num neg = unmapped;
  for (final p in cfg.pockets) {
    if (p.kind == 'limit') neg += act(p.key);
  }
  final dP = find('darurat');
  final iP = find('investasi');
  final dT = dP == null ? 0 : limitOf(dP);
  final iT = iP == null ? 0 : limitOf(iP);
  final remaining = income - neg - act('darurat') - act('investasi') - act('tabungan');
  final fillD = min(max(0, dT - act('darurat')), max(0, remaining));
  final fillI = min(max(0, iT - act('investasi')), max(0, remaining - fillD));
  final dVal = act('darurat') + fillD;
  final iVal = act('investasi') + fillI;
  final val = <String, num>{
    'darurat': dVal,
    'investasi': iVal,
    'tabungan': income - neg - dVal - iVal,
  };

  final out = <PocketResult>[];
  for (final p in cfg.pockets) {
    final limit = limitOf(p);
    final spent = p.kind == 'limit' ? act(p.key) : (val[p.key] ?? act(p.key));
    var state = 'ok';
    if (income <= 0) {
      state = 'none';
    } else if (p.kind == 'target') {
      state = spent < 0 ? 'over' : (spent >= limit ? 'done' : 'warn');
    } else if (spent > limit) {
      state = 'over';
    } else if (spent == limit && limit > 0) {
      state = 'full';
    } else if (limit > 0 && spent / limit >= 0.8) {
      state = 'warn';
    }
    final ratio = limit > 0 ? max(0.0, spent / limit) : (spent > 0 ? 1.0 : 0.0);
    final cats = (byCat[p.key] ?? <String, num>{}).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    out.add(PocketResult(p, limit, spent, state, ratio, ongoing, cats));
  }
  const rank = ['tabungan', 'darurat', 'investasi', 'orangtua'];
  int r(PocketResult x) {
    final i = rank.indexOf(x.pocket.key);
    return i < 0 ? 99 : i;
  }

  out.sort((a, b) => r(a) - r(b));
  return BijakResult(income, spentAll, unmapped, ongoing, out);
}
