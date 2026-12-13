import calendar
from datetime import date
from fastapi import APIRouter, Query
from pydantic import BaseModel, Field
from app.domain.shift_scheduler import ShiftScheduler
from app.infrastructure.sqlite_repo import SqliteShiftRepository

router = APIRouter(prefix="/api/v1", tags=["Növbə Qrafiki"])
repo = SqliteShiftRepository("novbe_qrafiki.db")


class PairIn(BaseModel):
    nobetci: str = Field(..., min_length=1)
    komekci: str = Field(..., min_length=1)


class HolidayIn(BaseModel):
    date_str: str
    title: str = "Bayram"


class OverrideIn(BaseModel):
    date_str: str
    nobetci: str = Field(..., min_length=1)
    komekci: str = Field(..., min_length=1)


class StartDateIn(BaseModel):
    start_date: str


@router.get("/pairs")
def list_pairs():
    pairs = repo.list_pairs()
    return {
        "total_pairs": len(pairs),
        "total_people": len(pairs) * 2,
        "items": [{"id": p.id, "nobetci": p.nobetci, "komekci": p.komekci} for p in pairs],
    }


@router.post("/pairs")
def add_pair(body: PairIn):
    p = repo.add_pair(body.nobetci, body.komekci)
    return {"id": p.id, "nobetci": p.nobetci, "komekci": p.komekci}


@router.put("/pairs/{pair_id}")
def update_pair(pair_id: int, body: PairIn):
    repo.update_pair(pair_id, body.nobetci, body.komekci)
    return {"updated": True}


@router.delete("/pairs/{pair_id}")
def delete_pair(pair_id: int):
    repo.delete_pair(pair_id)
    return {"deleted": True}


@router.get("/holidays")
def list_holidays():
    return {"items": sorted(repo.list_holidays())}


@router.post("/holidays/toggle")
def toggle_holiday(body: HolidayIn):
    added = repo.toggle_holiday(body.date_str, body.title)
    return {"date_str": body.date_str, "is_holiday": added}


@router.post("/overrides")
def set_override(body: OverrideIn):
    repo.set_override(body.date_str, body.nobetci, body.komekci)
    return {"saved": True}


@router.delete("/overrides/{date_str}")
def clear_override(date_str: str):
    repo.clear_override(date_str)
    return {"deleted": True}


@router.get("/settings/start-date")
def get_start_date():
    today = date.today().isoformat()
    return {"start_date": repo.get_start_date(today)}


@router.put("/settings/start-date")
def set_start_date(body: StartDateIn):
    repo.set_start_date(body.start_date)
    return {"start_date": body.start_date}


@router.get("/schedule")
def get_schedule(
    year: int = Query(default=2026),
    month: int = Query(default=12, ge=1, le=12),
    search: str = Query(default=""),
):
    pairs = repo.list_pairs()
    start_str = repo.get_start_date(date(year, month, 1).isoformat())
    start_dt = date.fromisoformat(start_str)
    last_day = calendar.monthrange(year, month)[1]
    month_end = date(year, month, last_day)
    end_dt = month_end if month_end >= start_dt else start_dt

    all_days = ShiftScheduler.generate(
        pairs=pairs,
        start_date=start_dt,
        end_date=end_dt,
        holidays=repo.list_holidays(),
        overrides=repo.list_overrides(),
    )
    prefix = f"{year:04d}-{month:02d}-"
    month_days = [d for d in all_days if d.date_str.startswith(prefix)]
    matches = ShiftScheduler.filter_by_person(all_days, search) if search.strip() else []

    def ser(d):
        return {
            "date": d.date_str,
            "nobetci": d.pair.nobetci,
            "komekci": d.pair.komekci,
            "is_weekend": d.is_weekend,
            "is_holiday": d.is_holiday,
            "is_manual": d.is_manual,
        }

    return {
        "year": year,
        "month": month,
        "start_date": start_str,
        "days": [ser(d) for d in month_days],
        "history_matches": [ser(d) for d in matches],
    }
