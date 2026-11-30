from datetime import datetime

from sqlalchemy import DateTime, String, func
from sqlalchemy.orm import Mapped, mapped_column

from .database import Base


class Catatan(Base):
    __tablename__ = "catatan"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    isi: Mapped[str] = mapped_column(String(255), nullable=False)
    dibuat_pada: Mapped[datetime] = mapped_column(
        DateTime, nullable=False, server_default=func.now()
    )
