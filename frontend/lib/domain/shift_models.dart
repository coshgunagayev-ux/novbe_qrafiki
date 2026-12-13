class DaySchedule {
  final DateTime date;
  final String nobetci;
  final String komekci;
  final bool isWeekend;
  final bool isHoliday;
  final bool isManualNobetci;
  final bool isManualKomekci;

  const DaySchedule({
    required this.date,
    required this.nobetci,
    required this.komekci,
    required this.isWeekend,
    required this.isHoliday,
    required this.isManualNobetci,
    required this.isManualKomekci,
  });

  bool get isSpecialDay => isWeekend || isHoliday;
  bool get isManual => isManualNobetci || isManualKomekci;
}
