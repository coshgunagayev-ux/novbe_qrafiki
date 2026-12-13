from datetime import date, timedelta
from app.domain.shift_models import ShiftDay, ShiftPair


class ShiftScheduler:
    @staticmethod
    def generate(
        pairs: list[ShiftPair],
        start_date: date,
        end_date: date,
        holidays: set[str] | None = None,
        overrides: dict[str, ShiftPair] | None = None,
    ) -> list[ShiftDay]:
        if not pairs or end_date < start_date:
            return []

        holiday_set = holidays or set()
        override_map = overrides or {}
        queue = list(pairs)
        last_was_special: dict[str, bool] = {}
        result: list[ShiftDay] = []

        current = start_date
        while current <= end_date:
            key = current.isoformat()
            is_weekend = current.weekday() in (5, 6)
            is_holiday = key in holiday_set
            is_special = is_weekend or is_holiday

            if key in override_map:
                chosen = override_map[key]
                is_manual = True
                queue = [p for p in queue if p.id != chosen.id] + [chosen]
            else:
                is_manual = False
                pick_idx = 0
                if is_special:
                    for i, candidate in enumerate(queue):
                        if not last_was_special.get(candidate.id, False):
                            pick_idx = i
                            break
                chosen = queue.pop(pick_idx)
                queue.append(chosen)

            last_was_special[chosen.id] = is_special
            result.append(
                ShiftDay(
                    date_str=key,
                    pair=chosen,
                    is_weekend=is_weekend,
                    is_holiday=is_holiday,
                    is_manual=is_manual,
                )
            )
            current += timedelta(days=1)

        return result

    @staticmethod
    def filter_by_person(days: list[ShiftDay], query: str) -> list[ShiftDay]:
        q = query.strip().lower()
        if not q:
            return []
        return [
            d
            for d in days
            if q in d.pair.nobetci.lower() or q in d.pair.komekci.lower()
        ]
