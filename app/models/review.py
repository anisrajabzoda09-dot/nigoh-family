"""Файл: model-и SQLAlchemy барои маълумоти `review` ва табдили он ба ҷавоби API."""

from sqlalchemy import Column, DateTime, Integer, String, func
from app.db.base import Base

class Review(Base):
    """Сабти `Review`-ро дар model-и SQLAlchemy муаррифӣ мекунад."""

    __tablename__ = "reviews"

    id = Column(Integer, primary_key=True, autoincrement=True, index=True)
    author_name = Column(String, nullable=False)
    role_title = Column(String, nullable=False)
    rating = Column(Integer, default=5)
    comment = Column(String, nullable=False)
    date = Column(String, nullable=False)
    # Отзивҳои барнома то тасдиқи админ дар сайт нашр намешаванд.
    is_published = Column(Integer, nullable=False, default=1)
    source = Column(String, nullable=False, default="site")  # site | app
    user_id = Column(Integer, nullable=True, index=True)
    liked = Column(String, nullable=True)  # он чизе, ки ба корбар маъқул аст (вергулдор)
    created_at = Column(DateTime, server_default=func.now())

    def to_dict(self):
        """Сабти model-ро ба dict-и муносиб барои ҷавоби API табдил медиҳад."""

        return {
            "id": self.id,
            "author_name": self.author_name,
            "role_title": self.role_title,
            "rating": self.rating,
            "comment": self.comment,
            "date": self.date,
            "source": self.source or "site",
            "is_published": bool(self.is_published),
            "liked": [x for x in (self.liked or "").split(",") if x],
        }
