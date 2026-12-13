import sqlite3
from pathlib import Path
from app.domain.shift_models import ShiftPair


class SqliteShiftRepository:
    def __init__(self, db_path: str = "novbe_qrafiki.db") -> None:
        self.db_path = Path(db_path)
        self._init_db()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        return conn

    def _init_db(self) -> None:
        with self._connect() as conn:
            conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS pairs (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    order_index INTEGER NOT NULL,
                    nobetci TEXT NOT NULL,
                    komekci TEXT NOT NULL
                );
                CREATE TABLE IF NOT EXISTS holidays (
                    date_str TEXT PRIMARY KEY,
                    title TEXT NOT NULL DEFAULT 'Bayram'
                );
                CREATE TABLE IF NOT EXISTS overrides (
                    date_str TEXT PRIMARY KEY,
                    nobetci TEXT NOT NULL,
                    komekci TEXT NOT NULL
                );
                CREATE TABLE IF NOT EXISTS settings (
                    key TEXT PRIMARY KEY,
                    value TEXT NOT NULL
                );
                """
            )

    def list_pairs(self) -> list[ShiftPair]:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT id, nobetci, komekci FROM pairs ORDER BY order_index, id"
            ).fetchall()
        return [ShiftPair(str(r["id"]), r["nobetci"], r["komekci"]) for r in rows]

    def add_pair(self, nobetci: str, komekci: str) -> ShiftPair:
        with self._connect() as conn:
            row = conn.execute("SELECT COALESCE(MAX(order_index), 0) + 1 AS nxt FROM pairs").fetchone()
            nxt = int(row["nxt"])
            cur = conn.execute(
                "INSERT INTO pairs (order_index, nobetci, komekci) VALUES (?, ?, ?)",
                (nxt, nobetci.strip(), komekci.strip()),
            )
            return ShiftPair(str(cur.lastrowid), nobetci.strip(), komekci.strip())

    def update_pair(self, pair_id: int, nobetci: str, komekci: str) -> None:
        with self._connect() as conn:
            conn.execute(
                "UPDATE pairs SET nobetci = ?, komekci = ? WHERE id = ?",
                (nobetci.strip(), komekci.strip(), pair_id),
            )

    def delete_pair(self, pair_id: int) -> None:
        with self._connect() as conn:
            conn.execute("DELETE FROM pairs WHERE id = ?", (pair_id,))

    def list_holidays(self) -> set[str]:
        with self._connect() as conn:
            rows = conn.execute("SELECT date_str FROM holidays").fetchall()
        return {r["date_str"] for r in rows}

    def toggle_holiday(self, date_str: str, title: str = "Bayram") -> bool:
        with self._connect() as conn:
            exists = conn.execute("SELECT 1 FROM holidays WHERE date_str = ?", (date_str,)).fetchone()
            if exists:
                conn.execute("DELETE FROM holidays WHERE date_str = ?", (date_str,))
                return False
            conn.execute("INSERT INTO holidays (date_str, title) VALUES (?, ?)", (date_str, title))
            return True

    def list_overrides(self) -> dict[str, ShiftPair]:
        with self._connect() as conn:
            rows = conn.execute("SELECT date_str, nobetci, komekci FROM overrides").fetchall()
        return {
            r["date_str"]: ShiftPair(f"manual-{r['date_str']}", r["nobetci"], r["komekci"])
            for r in rows
        }

    def set_override(self, date_str: str, nobetci: str, komekci: str) -> None:
        with self._connect() as conn:
            conn.execute(
                "INSERT OR REPLACE INTO overrides (date_str, nobetci, komekci) VALUES (?, ?, ?)",
                (date_str, nobetci.strip(), komekci.strip()),
            )

    def clear_override(self, date_str: str) -> None:
        with self._connect() as conn:
            conn.execute("DELETE FROM overrides WHERE date_str = ?", (date_str,))

    def get_start_date(self, default_date: str) -> str:
        with self._connect() as conn:
            row = conn.execute("SELECT value FROM settings WHERE key = 'start_date'").fetchone()
        return row["value"] if row else default_date

    def set_start_date(self, date_str: str) -> None:
        with self._connect() as conn:
            conn.execute(
                "INSERT OR REPLACE INTO settings (key, value) VALUES ('start_date', ?)",
                (date_str,),
            )
