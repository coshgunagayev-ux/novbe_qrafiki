from datetime import date
from app.domain.shift_models import ShiftPair
from app.domain.shift_scheduler import ShiftScheduler


def test_weekend_fairness_prevents_double_weekend():
    pairs = [
        ShiftPair("1", "Nurlan", "Əhməd"),
        ShiftPair("2", "Rəşad", "Tural"),
        ShiftPair("3", "Elvin", "Kamran"),
        ShiftPair("4", "Orxan", "Murad"),
    ]
    days = ShiftScheduler.generate(
        pairs=pairs,
        start_date=date(2026, 12, 12),
        end_date=date(2026, 12, 20),
    )
    special_counts = {p.id: 0 for p in pairs}
    for d in days:
        if d.is_special:
            special_counts[d.pair.id] += 1
    assert max(special_counts.values()) == 1


def test_manual_override_replaces_pair():
    pairs = [
        ShiftPair("1", "Nurlan", "Əhməd"),
        ShiftPair("2", "Rəşad", "Tural"),
    ]
    custom = ShiftPair("99", "Fariz", "Əhməd")
    days = ShiftScheduler.generate(
        pairs=pairs,
        start_date=date(2026, 12, 14),
        end_date=date(2026, 12, 15),
        overrides={"2026-12-14": custom},
    )
    assert days[0].is_manual is True
    assert days[0].pair.nobetci == "Fariz"
