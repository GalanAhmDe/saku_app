class Trx {
  final String trxId;
  final String type; // INCOME | EXPENSE
  final String paymentMethod; // BANK | CASH
  final String? categoryId;
  final String categoryName;
  final num amount;
  final String trxDate; // yyyy-MM-dd
  final String? trxTime; // HH:mm:ss
  final String note;

  const Trx({
    required this.trxId,
    required this.type,
    required this.paymentMethod,
    this.categoryId,
    required this.categoryName,
    required this.amount,
    required this.trxDate,
    this.trxTime,
    required this.note,
  });

  factory Trx.fromMap(Map<String, dynamic> m) {
    final d = '${m['trx_date']}';
    return Trx(
      trxId: '${m['trx_id']}',
      type: '${m['type']}',
      paymentMethod: '${m['payment_method']}',
      categoryId: m['category_id']?.toString(),
      categoryName: '${m['category_name'] ?? ''}',
      amount: num.tryParse('${m['amount']}') ?? 0,
      trxDate: d.length >= 10 ? d.substring(0, 10) : d,
      trxTime: m['trx_time']?.toString(),
      note: '${m['note'] ?? ''}',
    );
  }
}

class Cat {
  final String categoryId;
  final String name;
  final String type; // INCOME | EXPENSE

  const Cat({required this.categoryId, required this.name, required this.type});

  factory Cat.fromMap(Map<String, dynamic> m) => Cat(
        categoryId: '${m['category_id']}',
        name: '${m['name']}',
        type: '${m['type']}',
      );
}

class Note {
  final String noteId;
  final String noteDate;
  final String title;
  final String detail;
  final DateTime? remindAt;

  const Note({
    required this.noteId,
    required this.noteDate,
    required this.title,
    required this.detail,
    this.remindAt,
  });

  factory Note.fromMap(Map<String, dynamic> m) {
    final d = '${m['note_date']}';
    final r = m['remind_at'];
    return Note(
      noteId: '${m['note_id']}',
      noteDate: d.length >= 10 ? d.substring(0, 10) : d,
      title: '${m['title'] ?? ''}',
      detail: '${m['detail'] ?? ''}',
      remindAt: r == null ? null : DateTime.tryParse('$r')?.toLocal(),
    );
  }
}

class Pocket {
  final String key;
  final String name;
  final String kind; // limit | target
  final int pct;

  const Pocket({required this.key, required this.name, required this.kind, required this.pct});

  factory Pocket.fromJson(Map<String, dynamic> j) => Pocket(
        key: '${j['key']}',
        name: '${j['name']}',
        kind: '${j['kind']}',
        pct: (j['pct'] as num).toInt(),
      );

  Map<String, dynamic> toJson() => {'key': key, 'name': name, 'kind': kind, 'pct': pct};
}

class BijakConfig {
  final List<Pocket> pockets;
  final Map<String, String> map; // category_id -> pocket key

  const BijakConfig({required this.pockets, required this.map});

  factory BijakConfig.fromJson(Map<String, dynamic> j) => BijakConfig(
        pockets: (j['pockets'] as List).map((e) => Pocket.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        map: (j['map'] as Map).map((k, v) => MapEntry('$k', '$v')),
      );

  Map<String, dynamic> toJson() => {'pockets': pockets.map((p) => p.toJson()).toList(), 'map': map};
}
