"""Файл: model-и SQLAlchemy барои сайтҳое, ки фарзанд дар браузер кушодааст."""

from sqlalchemy import Column, Date, DateTime, ForeignKey, Integer, String, UniqueConstraint, func
from app.db.base import Base


class WebVisitDaily(Base):
    """Шумораи кушодани як домен дар як браузер дар як рӯз."""

    __tablename__ = "web_visits_daily"

    id = Column(Integer, primary_key=True, autoincrement=True, index=True)
    child_id = Column(Integer, ForeignKey("children.id"), nullable=False, index=True)
    package_name = Column(String, nullable=False, index=True)
    domain = Column(String, nullable=False)
    visit_date = Column(Date, nullable=False, index=True)
    visits = Column(Integer, nullable=False, default=0)
    last_visit_at = Column(DateTime, nullable=True)
    updated_at = Column(DateTime, server_default=func.now(), onupdate=func.now())

    __table_args__ = (
        UniqueConstraint("child_id", "package_name", "domain", "visit_date", name="uix_web_visit_day"),
    )

    def to_dict(self):
        """Сабтро ба dict-и ҷавоби API табдил медиҳад."""

        return {
            "package_name": self.package_name,
            "domain": self.domain,
            "date": self.visit_date.isoformat(),
            "visits": self.visits or 0,
            "last_visit_at": self.last_visit_at.isoformat() if self.last_visit_at else None,
        }


class MediaView(Base):
    """Видео ё рилсе, ки фарзанд тамошо кардааст (танҳо сарлавҳа)."""

    __tablename__ = "media_views"

    id = Column(Integer, primary_key=True, autoincrement=True, index=True)
    child_id = Column(Integer, ForeignKey("children.id"), nullable=False, index=True)
    package_name = Column(String, nullable=False, index=True)
    title = Column(String, nullable=False)
    kind = Column(String, nullable=False, default="video")  # video | short
    viewed_at = Column(DateTime, nullable=False, index=True)

    __table_args__ = (
        UniqueConstraint("child_id", "package_name", "title", "viewed_at", name="uix_media_view"),
    )

    def to_dict(self):
        """Сабтро ба dict-и ҷавоби API табдил медиҳад."""

        return {
            "package_name": self.package_name,
            "title": self.title,
            "kind": self.kind,
            "viewed_at": self.viewed_at.isoformat() if self.viewed_at else None,
        }
