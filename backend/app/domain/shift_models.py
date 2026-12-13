from dataclasses import dataclass


@dataclass(frozen=True)
class ShiftPair:
    id: str
    nobetci: str
    komekci: str


@dataclass(frozen=True)
class ShiftDay:
    date_str: str
    pair: ShiftPair
    is_weekend: bool
    is_holiday: bool
    is_manual: bool = False

    @property
    def is_special(self) -> bool:
        return self.is_weekend or self.is_holiday
