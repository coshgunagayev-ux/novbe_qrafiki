import 'package:flutter/material.dart';
import '../domain/shift_models.dart';
import '../domain/shift_scheduler.dart';
import '../infrastructure/local_storage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _storage = LocalStorage();
  List<String> _nobetciler = [];
  List<String> _komekciler = [];
  Set<String> _holidays = {};
  Map<String, String> _ovN = {};
  Map<String, String> _ovK = {};
  DateTime _startDate = DateTime.now();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  int _tab = 0;
  int _roleView = 0;
  int _listRole = 0;
  String _search = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final n = await _storage.loadNobetciler();
    final k = await _storage.loadKomekciler();
    final h = await _storage.loadHolidays();
    final on = await _storage.loadNobetciOverrides();
    final ok = await _storage.loadKomekciOverrides();
    final sd = await _storage.loadStartDate();
    if (!mounted) return;
    setState(() {
      _nobetciler = n; _komekciler = k; _holidays = h;
      _ovN = on; _ovK = ok; _startDate = sd; _loading = false;
    });
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, "0")}.${d.month.toString().padLeft(2, "0")}.${d.year}';

  String _monthName(int m) => const [
        'Yanvar', 'Fevral', 'Mart', 'Aprel', 'May', 'İyun',
        'İyul', 'Avqust', 'Sentyabr', 'Oktyabr', 'Noyabr', 'Dekabr'
      ][m - 1];

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context, initialDate: _startDate,
      firstDate: DateTime(2020), lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() => _startDate = picked);
    await _storage.saveStartDate(picked);
  }

  Future<void> _openPersonDialog({required bool isNobetci, String? existing, int? index}) async {
    final ctrl = TextEditingController(text: existing ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null
            ? (isNobetci ? 'Növbətçi əlavə et' : 'Köməkçi əlavə et')
            : 'Adı dəyiş'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Ad Soyad')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ləğv et')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yadda saxla')),
        ],
      ),
    );
    final name = ctrl.text.trim();
    if (ok != true || name.isEmpty) return;
    setState(() {
      final list = isNobetci ? _nobetciler : _komekciler;
      if (index != null) { list[index] = name; } else { list.add(name); }
    });
    if (isNobetci) { await _storage.saveNobetciler(_nobetciler); }
    else { await _storage.saveKomekciler(_komekciler); }
  }

  Future<void> _deletePerson(bool isNobetci, int index) async {
    setState(() => (isNobetci ? _nobetciler : _komekciler).removeAt(index));
    if (isNobetci) { await _storage.saveNobetciler(_nobetciler); }
    else { await _storage.saveKomekciler(_komekciler); }
  }

  Future<void> _editDayRole(DateTime date, bool isNobetci, String current) async {
    final key = ShiftScheduler.dateKey(date);
    final ctrl = TextEditingController(text: current == '—' ? '' : current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${_fmtDate(date)} — ${isNobetci ? "Növbətçi" : "Köməkçi"}'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Ad Soyad')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ləğv et')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yadda saxla')),
        ],
      ),
    );
    final val = ctrl.text.trim();
    if (ok != true || val.isEmpty) return;
    setState(() => (isNobetci ? _ovN : _ovK)[key] = val);
    if (isNobetci) { await _storage.saveNobetciOverrides(_ovN); }
    else { await _storage.saveKomekciOverrides(_ovK); }
  }

  Future<void> _openDayActions(DaySchedule info) async {
    final key = ShiftScheduler.dateKey(info.date);
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: Icon(info.isHoliday ? Icons.event_available : Icons.celebration, color: Colors.red),
            title: Text(info.isHoliday ? 'Bayram statusunu sil' : 'Bayram günü kimi işarələ (Qırmızı)'),
            onTap: () async {
              Navigator.pop(ctx);
              setState(() => info.isHoliday ? _holidays.remove(key) : _holidays.add(key));
              await _storage.saveHolidays(_holidays);
            },
          ),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Bu günün Növbətçisini dəyiş'),
            onTap: () { Navigator.pop(ctx); _editDayRole(info.date, true, info.nobetci); },
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Bu günün Köməkçisini dəyiş'),
            onTap: () { Navigator.pop(ctx); _editDayRole(info.date, false, info.komekci); },
          ),
          if (info.isManual) ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Əl ilə düzəlişləri sıfırla'),
            onTap: () async {
              Navigator.pop(ctx);
              setState(() { _ovN.remove(key); _ovK.remove(key); });
              await _storage.saveNobetciOverrides(_ovN);
              await _storage.saveKomekciOverrides(_ovK);
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Növbə Qrafiki'),
        actions: [
          TextButton.icon(onPressed: _pickStartDate, icon: const Icon(Icons.date_range, size: 18), label: Text(_fmtDate(_startDate))),
        ],
      ),
      body: [_buildCalendarTab(), _buildListTab(), _buildHistoryTab()][_tab],
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(
              onPressed: () => _openPersonDialog(isNobetci: _listRole == 0),
              icon: const Icon(Icons.add),
              label: Text(_listRole == 0 ? 'Növbətçi əlavə et' : 'Köməkçi əlavə et'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Təqvim'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Siyahı'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Tarixçə'),
        ],
      ),
    );
  }

  Widget _roleFilterBar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Hamısı')),
            ButtonSegment(value: 1, label: Text('Növbətçi')),
            ButtonSegment(value: 2, label: Text('Köməkçi')),
          ],
          selected: {_roleView},
          onSelectionChanged: (s) => setState(() => _roleView = s.first),
        ),
      );

  Widget _buildCalendarTab() {
    final first = DateTime(_month.year, _month.month, 1);
    final last = DateTime(_month.year, _month.month + 1, 0);
    final days = ShiftScheduler.generateRange(
      startDate: _startDate, fromDate: first, toDate: last,
      nobetciler: _nobetciler, komekciler: _komekciler,
      holidays: _holidays, nobetciOverrides: _ovN, komekciOverrides: _ovK,
    );
    const wNames = ['B.e', 'Ç.a', 'Ç', 'C.a', 'C', 'Ş', 'B'];
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
        Text('${_monthName(_month.month)}${_month.year}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
      ]),
      _roleFilterBar(),
      Expanded(
        child: (_nobetciler.isEmpty && _komekciler.isEmpty)
            ? const Center(child: Text('Siyahı boşdur. Siyahı bölməsindən Növbətçi və Köməkçi əlavə et.', textAlign: TextAlign.center))
            : ListView.separated(
                itemCount: days.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final d = days[i];
                  final wd = wNames[d.date.weekday - 1];
                  return ListTile(
                    onTap: () => _openDayActions(d),
                    leading: CircleAvatar(
                      backgroundColor: d.isSpecialDay ? Colors.red.shade100 : Colors.blue.shade50,
                      child: Text('${d.date.day}\n$wd', textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: d.isSpecialDay ? Colors.red.shade800 : Colors.black87)),
                    ),
                    title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (_roleView != 2) Text('Növbətçi: ${d.nobetci}', style: TextStyle(fontWeight: FontWeight.w600, color: d.isSpecialDay ? Colors.red.shade700 : null)),
                      if (_roleView != 1) Text('Köməkçi: ${d.komekci}', style: TextStyle(fontSize: 14, color: d.isSpecialDay ? Colors.red.shade600 : Colors.black87)),
                    ]),
                    subtitle: (d.isHoliday || d.isManual)
                        ? Text('${d.isHoliday ? "Bayram" : ""}${d.isHoliday && d.isManual ? " • " : ""}${d.isManual ? "Əl ilə düzəliş" : ""}', style: const TextStyle(fontSize: 12))
                        : null,
                    trailing: const Icon(Icons.more_vert, size: 18),
                  );
                },
              ),
      ),
    ]);
  }

  Widget _buildListTab() {
    final isN = _listRole == 0;
    final items = isN ? _nobetciler : _komekciler;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text('Növbətçilər (${_nobetciler.length})')),
            ButtonSegment(value: 1, label: Text('Köməkçilər (${_komekciler.length})')),
          ],
          selected: {_listRole},
          onSelectionChanged: (s) => setState(() => _listRole = s.first),
        ),
      ),
      Expanded(
        child: items.isEmpty
            ? Center(child: Text(isN ? 'Növbətçi siyahısı boşdur. + ilə əlavə et.' : 'Köməkçi siyahısı boşdur. + ilə əlavə et.'))
            : ListView.builder(
                itemCount: items.length,
                itemBuilder: (_, i) => ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(items[i], style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.edit), onPressed: () => _openPersonDialog(isNobetci: isN, existing: items[i], index: i)),
                    IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deletePerson(isN, i)),
                  ]),
                ),
              ),
      ),
    ]);
  }

  Widget _buildHistoryTab() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final all = ShiftScheduler.generateRange(
      startDate: _startDate, fromDate: _startDate, toDate: today.add(const Duration(days: 60)),
      nobetciler: _nobetciler, komekciler: _komekciler,
      holidays: _holidays, nobetciOverrides: _ovN, komekciOverrides: _ovK,
    );
    final q = _search.trim().toLowerCase();
    final list = all.where((d) {
      if (q.isEmpty) return true;
      if (_roleView == 1) return d.nobetci.toLowerCase().contains(q);
      if (_roleView == 2) return d.komekci.toLowerCase().contains(q);
      return d.nobetci.toLowerCase().contains(q) || d.komekci.toLowerCase().contains(q);
    }).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Ad yazaraq axtar...', border: OutlineInputBorder()),
          onChanged: (v) => setState(() => _search = v),
        ),
      ),
      _roleFilterBar(),
      Expanded(
        child: list.isEmpty
            ? const Center(child: Text('Nəticə tapılmadı'))
            : ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final d = list[i];
                  final isPast = d.date.isBefore(today);
                  return ListTile(
                    leading: Icon(isPast ? Icons.history : Icons.event_available, color: d.isSpecialDay ? Colors.red : (isPast ? Colors.grey : Colors.green)),
                    title: Text('${_fmtDate(d.date)}', style: TextStyle(fontWeight: FontWeight.bold, color: d.isSpecialDay ? Colors.red.shade700 : null)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (_roleView != 2) Text('Növbətçi: ${d.nobetci}'),
                      if (_roleView != 1) Text('Köməkçi: ${d.komekci}'),
                    ]),
                    trailing: Text(isPast ? 'Keçmiş' : 'Gələcək', style: TextStyle(fontSize: 12, color: isPast ? Colors.grey : Colors.green)),
                  );
                },
              ),
      ),
    ]);
  }
}
