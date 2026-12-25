import 'package:flutter/material.dart';
import 'logic.dart';
import 'models.dart';
import 'state.dart';
import 'ui.dart';

String _p(int n) => '$n'.padLeft(2, '0');
String _hm(DateTime? d) => d == null ? '' : '${_p(d.hour)}:${_p(d.minute)}';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  String selected = todayIso();
  bool showList = false;
  final open = <String>{};

  Future<void> _delete(String message, String column, String value) async {
    final ok = await confirmDialog(context, title: 'Hapus Notes', message: message, ok: 'Ya, Hapus', danger: true);
    if (!ok) return;
    try {
      await app.sb.from('calendar_notes').delete().eq(column, value).eq('user_id', app.uid);
      await app.load();
      if (mounted) toast(context, 'Catatan dihapus.');
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  void _edit(Note n) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: NoteForm(date: n.noteDate, edit: n),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final k = Tk.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final today = todayIso();
        final blanks = month.weekday % 7;
        final days = DateTime(month.year, month.month + 1, 0).day;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text('${monthNames[month.month - 1]} ${month.year}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                  RoundIconBtn(tooltip: 'Bulan sebelumnya', icon: Icons.chevron_left, onTap: () => setState(() => month = DateTime(month.year, month.month - 1))),
                  TextButton(
                    onPressed: () => setState(() {
                      month = DateTime(DateTime.now().year, DateTime.now().month);
                      selected = todayIso();
                    }),
                    child: const Text('Hari Ini'),
                  ),
                  RoundIconBtn(tooltip: 'Bulan berikutnya', icon: Icons.chevron_right, onTap: () => setState(() => month = DateTime(month.year, month.month + 1))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  for (final d in ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'])
                    Expanded(child: Text(d, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: k.muted))),
                ]),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 6),
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 0.75,
                  children: [
                    for (var i = 0; i < blanks; i++) const SizedBox(),
                    for (var d = 1; d <= days; d++) _day(k, '${month.year}-${_p(month.month)}-${_p(d)}', d, today),
                  ],
                ),
              ]),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Ruang Notes & Peringatan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text('Tanggal terpilih: $selected', style: TextStyle(fontWeight: FontWeight.w700, color: k.greenBright)),
                const SizedBox(height: 12),
                NoteForm(date: selected),
                if (showList) ..._list(k, today),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _day(Tk k, String iso, int d, String today) {
    final notes = app.notes.where((n) => n.noteDate == iso).toList();
    return InkWell(
      onTap: () => setState(() {
        showList = !(selected == iso && showList);
        selected = iso;
        if (showList) open.add(iso);
      }),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: iso == selected ? k.greenSoft : k.subtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: iso == today ? k.greenBright : k.border),
        ),
        child: Column(children: [
          Text('$d', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          if (notes.isNotEmpty)
            Text(
              '${notes.first.title.isEmpty ? notes.first.detail : notes.first.title}${notes.length > 1 ? ' (+${notes.length - 1})' : ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9, color: k.amber),
            ),
        ]),
      ),
    );
  }

  List<Widget> _list(Tk k, String today) {
    // Sama seperti di web: tanggal yang sudah lewat tidak ditampilkan.
    final list = app.notes.where((n) => n.noteDate.startsWith(selected.substring(0, 7)) && n.noteDate.compareTo(today) >= 0).toList()
      ..sort((a, b) => '${a.noteDate}${_hm(a.remindAt)}'.compareTo('${b.noteDate}${_hm(b.remindAt)}'));
    final dates = list.map((n) => n.noteDate).toSet();
    return [
      const Divider(height: 32),
      const Text('Daftar Notes Bulan Ini', style: TextStyle(fontWeight: FontWeight.w800)),
      if (list.isEmpty) Text('Tidak ada notes aktif pada bulan ini.', style: TextStyle(color: k.muted)),
      for (final date in dates) ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(open.contains(date) ? Icons.expand_more : Icons.chevron_right),
          title: Text(date, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('${list.where((n) => n.noteDate == date).length} catatan'),
          trailing: RoundIconBtn(tooltip: 'Hapus semua', icon: Icons.delete_sweep_outlined, color: k.red, onTap: () => _delete('Hapus semua catatan pada tanggal $date?', 'note_date', date)),
          onTap: () => setState(() => open.contains(date) ? open.remove(date) : open.add(date)),
        ),
        if (open.contains(date))
          for (final n in list.where((n) => n.noteDate == date))
            ListTile(
              contentPadding: const EdgeInsets.only(left: 12),
              title: Text(n.title.isEmpty ? 'Catatan' : n.title),
              subtitle: Text('${n.remindAt == null ? 'Tanpa jam' : _hm(n.remindAt)}${n.detail.isEmpty ? '' : ' • ${n.detail}'}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                RoundIconBtn(tooltip: 'Edit', icon: Icons.edit_outlined, color: k.amber, size: 32, onTap: () => _edit(n)),
                RoundIconBtn(tooltip: 'Hapus', icon: Icons.delete_outline, color: k.red, size: 32, onTap: () => _delete('Hapus catatan "${n.title}" pada $date?', 'note_id', n.noteId)),
              ]),
            ),
      ],
    ];
  }
}

class NoteForm extends StatefulWidget {
  final String date;
  final Note? edit;
  const NoteForm({super.key, required this.date, this.edit});
  @override
  State<NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<NoteForm> {
  late final title = TextEditingController(text: widget.edit?.title);
  late final detail = TextEditingController(text: widget.edit?.detail);
  late String hour = widget.edit?.remindAt == null ? '' : _p(widget.edit!.remindAt!.hour);
  late String minute = widget.edit?.remindAt == null ? '' : _p(widget.edit!.remindAt!.minute);
  DateTimeRange? range;
  bool saving = false;

  @override
  void dispose() {
    title.dispose();
    detail.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
        title.clear();
        detail.clear();
        hour = minute = '';
        range = null;
      });

  String? _remind(String date) => hour.isEmpty ? null : DateTime.parse('$date $hour:${minute.isEmpty ? '00' : minute}').toUtc().toIso8601String();

  // Pesan ditampilkan sebagai dialog supaya tetap terlihat di atas lembar edit.
  void _say(String m) => showDialog<void>(context: context, builder: (_) => AlertDialog(content: Text(m)));

  Future<void> _save() async {
    final t = title.text.trim(), d = detail.text.trim();
    if (t.isEmpty && d.isEmpty) return _say('Isi judul atau catatan terlebih dahulu.');
    if (hour.isEmpty && minute.isNotEmpty) return _say('Pilih jam pengingat terlebih dahulu.');
    var dates = [widget.date];
    final r = range;
    if (r != null) {
      dates = [for (var x = r.start; !x.isAfter(r.end); x = DateTime(x.year, x.month, x.day + 1)) isoDate(x)];
      if (dates.length > 62) return _say('Maksimal 62 tanggal sekali buat.');
    }
    final ok = await confirmDialog(context, title: 'Simpan Notes', message: widget.edit != null ? 'Simpan perubahan catatan?' : 'Buat ${dates.length} catatan mulai ${dates.first}?', ok: 'Simpan');
    if (!ok || !mounted) return;
    setState(() => saving = true);
    try {
      final table = app.sb.from('calendar_notes');
      final e = widget.edit;
      if (e != null) {
        final remind = _remind(e.noteDate);
        await table.update({
          'title': t,
          'detail': d,
          'remind_at': remind,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          if (remind != e.remindAt?.toUtc().toIso8601String()) 'wa_sent': false,
        }).eq('note_id', e.noteId).eq('user_id', app.uid);
      } else {
        await table.insert([
          for (var i = 0; i < dates.length; i++)
            {
              'note_id': '${genId('NOT')}-$i',
              'user_id': app.uid,
              'auth_user_id': app.uid,
              'note_date': dates[i],
              'title': t,
              'detail': d,
              'wa_sent': false,
              'remind_at': _remind(dates[i]),
            }
        ]);
      }
      await app.load();
      if (!mounted) return;
      if (e != null) {
        Navigator.pop(context);
      } else {
        _reset();
        toast(context, 'Catatan tersimpan.');
      }
    } catch (err) {
      if (mounted) _say('$err');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _time(String label, String value, int count, ValueChanged<String> set) => Expanded(
        child: Drop<String>(
          label: label,
          hint: label,
          value: value,
          items: [
            const DropdownMenuItem(value: '', child: Text('-')),
            for (var i = 0; i < count; i++) DropdownMenuItem(value: _p(i), child: Text(_p(i))),
          ],
          onChanged: (v) => setState(() => set(v ?? '')),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: title, decoration: fieldDeco(context, 'Judul Peringatan / Catatan')),
      const SizedBox(height: 12),
      TextField(controller: detail, maxLines: 3, decoration: fieldDeco(context, 'Isi Notes')),
      const SizedBox(height: 12),
      Row(children: [_time('Jam', hour, 24, (v) => hour = v), const SizedBox(width: 8), _time('Menit', minute, 60, (v) => minute = v)]),
      if (widget.edit == null)
        TextButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text(range == null ? 'Rentang tanggal (opsional)' : '${isoDate(range!.start)} s/d ${isoDate(range!.end)}'),
          onPressed: () async {
            final r = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDateRange: range);
            if (r != null && mounted) setState(() => range = r);
          },
        ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: GradientButton(label: widget.edit == null ? 'Simpan Notes' : 'Simpan Perubahan', loading: saving, onPressed: saving ? null : _save)),
        if (widget.edit == null) ...[
          const SizedBox(width: 10),
          Expanded(child: GradientButton(label: 'Reset', danger: true, onPressed: _reset)),
        ],
      ]),
    ]);
  }
}
