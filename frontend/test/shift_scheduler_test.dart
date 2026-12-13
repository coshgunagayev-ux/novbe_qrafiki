import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/domain/shift_scheduler.dart';

void main() {
  test('Nobetci ve komekci musteqil dovr edir', () {
    final res = ShiftScheduler.generateRange(
      startDate: DateTime(2026, 10, 5),
      fromDate: DateTime(2026, 10, 5),
      toDate: DateTime(2026, 10, 7),
      nobetciler: ['N1', 'N2'],
      komekciler: ['K1', 'K2', 'K3'],
      holidays: <String>{},
      nobetciOverrides: {},
      komekciOverrides: {},
    );
    expect(res.length, 3);
    expect(res[0].nobetci, 'N1');
    expect(res[2].nobetci, 'N1');
    expect(res[2].komekci, 'K3');
  });

  test('Bayram ve hefte sonu edaleti isleyir', () {
    final res = ShiftScheduler.generateRange(
      startDate: DateTime(2026, 10, 10),
      fromDate: DateTime(2026, 10, 10),
      toDate: DateTime(2026, 10, 11),
      nobetciler: ['A', 'B'],
      komekciler: ['X'],
      holidays: <String>{},
      nobetciOverrides: {},
      komekciOverrides: {},
    );
    expect(res[0].isSpecialDay, true);
    expect(res[0].nobetci, 'A');
    expect(res[1].nobetci, 'B');
  });

  test('El ile duzelis yalniz secilen rolu deyisir', () {
    final res = ShiftScheduler.generateRange(
      startDate: DateTime(2026, 10, 5),
      fromDate: DateTime(2026, 10, 5),
      toDate: DateTime(2026, 10, 5),
      nobetciler: ['N1'],
      komekciler: ['K1'],
      holidays: <String>{},
      nobetciOverrides: {'2026-10-05': 'N_Xususi'},
      komekciOverrides: {},
    );
    expect(res[0].nobetci, 'N_Xususi');
    expect(res[0].isManualNobetci, true);
    expect(res[0].komekci, 'K1');
  });
}
