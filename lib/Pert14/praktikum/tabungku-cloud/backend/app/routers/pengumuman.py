from datetime import date

from fastapi import APIRouter
from sqlalchemy import select

from ..deps import DbSession, UserAktif
from ..models import Pengumuman
from ..schemas import PengumumanOut

router = APIRouter(prefix="/pengumuman", tags=["pengumuman"])


@router.get("", response_model=list[PengumumanOut])
def daftar_pengumuman(db: DbSession, _: UserAktif):
    """Pengumuman aktif yang berada dalam rentang tanggal tayang hari ini."""
    hari_ini = date.today()
    stmt = (
        select(Pengumuman)
        .where(
            Pengumuman.aktif.is_(True),
            Pengumuman.mulai_tayang <= hari_ini,
            Pengumuman.selesai_tayang >= hari_ini,
        )
        .order_by(Pengumuman.penting.desc(), Pengumuman.id.desc())
    )
    return db.scalars(stmt).all()
