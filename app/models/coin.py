"""Файл: coin-ҳои фарзанд — мукофоти ҳафтаинаи волид (1 coin = 5 сомонӣ) ва пардохтҳо."""

from sqlalchemy import Column, DateTime, ForeignKey, Integer, String, func

from app.db.base import Base

# Арзиши як coin бо сомонӣ.
COIN_SOMONI = 5
MAX_COINS_PER_WEEK = 5


class CoinEntry(Base):
    """Як сабти ҳисоби coin: мукофот (+1…+5) ё пардохт (манфӣ, вақте волид пулро дод)."""

    __tablename__ = "coin_entries"

    id = Column(Integer, primary_key=True, autoincrement=True, index=True)
    child_id = Column(Integer, ForeignKey("children.id"), nullable=False, index=True)
    amount = Column(Integer, nullable=False)
    kind = Column(String, nullable=False, default="grant")  # grant | payout
    note = Column(String, nullable=True)
    week_start = Column(String, nullable=True)  # Душанбеи ҳафта (YYYY-MM-DD) барои мукофот
    created_by = Column(Integer, ForeignKey("users.id"), nullable=True)
    created_at = Column(DateTime, server_default=func.now())

    def to_dict(self) -> dict:
        return {
            "id": self.id,
            "amount": self.amount,
            "somoni": self.amount * COIN_SOMONI,
            "kind": self.kind,
            "note": self.note,
            "week_start": self.week_start,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }
