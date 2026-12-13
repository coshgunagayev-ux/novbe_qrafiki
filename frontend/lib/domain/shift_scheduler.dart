import 'shift_models.dart';

class _RoleQueue {
  final List<String> _queue;
  final Set<String> _avoidSpecial = <String>{};
  _RoleQueue(List<String> names) : _queue = List<String>.from(names);

  String next(bool isSpecial, String? manual) {
    if (manual != null && manual.isNotEmpty) {
      if (isSpecial) _avoidSpecial.add(manual);
      return manual;
    }
    if (_queue.isEmpty) return '—';
    int pick = 0;
    if (isSpecial && _queue.length > 1) {
      final idx = _queue.indexWhere((n) => !_avoidSpecial.contains(n));
      if (idx == -1) {
        _avoidSpecial.clear();
        pick = 0;
      } else {
        pick = idx;
      }
    }
    final person = _queue.removeAt(pick);
    _queue.add(person);
    if (isSpecial) {
      _avoidSpecial.add(person);
    } else {
      _avoidSpecial.remove(person);
    }
    return person;
  }
}

class ShiftScheduler {
  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, "0")}-${d.day.toString().padLeft(2, "0")}';

  static bool isWeekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

  static List<DaySchedule> generateRange({
    required DateTime startDate,
    required DateTime fromDate,
    required DateTime toDate,
    required List<String> nobetciler,
    required List<String> komekciler,
    required Set<String> holidays,
    required Map<String, String> nobetciOverrides,
    required Map<String, String> komekciOverrides,
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final from = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final to = DateTime(toDate.year, toDate.month, toDate.day);
    final nQueue = _RoleQueue(nobetciler);
    final kQueue = _RoleQueue(komekciler);
    final result = <DaySchedule>[];
    var cur = start.isBefore(from) ? start : from;
    while (!cur.isAfter(to)) {
      final k = dateKey(cur);
      final wk = isWeekend(cur);
      final hol = holidays.contains(k);
      final sp = wk || hol;
      final mN = nobetciOverrides[k];
      final mK = komekciOverrides[k];
      final nName = cur.isBefore(start) ? '—' : nQueue.next(sp, mN);
      final kName = cur.isBefore(start) ? '—' : kQueue.next(sp, mK);
      if (!cur.isBefore(from)) {
        result.add(DaySchedule(
          date: cur,
          nobetci: nName,
          komekci: kName,
          isWeekend: wk,
          isHoliday: hol,
          isManualNobetci: mN != null,
          isManualKomekci: mK != null,
        ));
      }
      cur = cur.add(const Duration(days: 1));
    }
    return result;
  }
}
