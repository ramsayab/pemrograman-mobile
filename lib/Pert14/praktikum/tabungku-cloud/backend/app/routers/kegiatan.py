from datetime import date
from typing import Literal

from fastapi import APIRouter, HTTPException, Query, Response, UploadFile, status
from fastapi.exceptions import RequestValidationError
from pydantic import ValidationError
from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from ..bukti import hapus_bukti, simpan_bukti
from ..deps import DbSession, UserAktif
from ..models import Kategori, Kegiatan, Tipe, User
from ..schemas import KegiatanInput, KegiatanOut, KegiatanPatch

router = APIRouter(prefix="/kegiatan", tags=["kegiatan"])


def _cek_kategori(db: Session, data: KegiatanInput, lama: Kegiatan | None = None) -> None:
    if data.kategori_id is None:
        return
    kat = db.get(Kategori, data.kategori_id)
    tetap_sama = lama is not None and lama.kategori_id == data.kategori_id
    if kat is None or (not kat.aktif and not tetap_sama):
        raise RequestValidationError([{
            "type": "value_error",
            "loc": ("body", "kategori_id"),
            "msg": "kategori tidak ditemukan atau sudah nonaktif",
            "input": data.kategori_id,
        }])


def _ambil_atau_404(db: DbSession, kegiatan_id: int, user: User) -> Kegiatan:
    kegiatan = db.get(Kegiatan, kegiatan_id)
    if kegiatan is None or kegiatan.user_id != user.id:
        raise HTTPException(status_code=404, detail="Kegiatan tidak ditemukan")
    return kegiatan


@router.get("", response_model=list[KegiatanOut])
def daftar_kegiatan(
    response: Response,
    db: DbSession,
    user: UserAktif,
    tanggal: date | None = None,
    tipe: Tipe | None = None,
    selesai: bool | None = None,
    urut: Literal["terbaru", "terlama"] = "terbaru",
    q: str | None = Query(None, description="Cari di judul"),
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
):
    stmt = select(Kegiatan).where(Kegiatan.user_id == user.id)
    if tanggal is not None:
        stmt = stmt.where(Kegiatan.tanggal == tanggal)
    if tipe is not None:
        stmt = stmt.where(Kegiatan.tipe == tipe)
    if selesai is not None:
        stmt = stmt.where(Kegiatan.selesai == selesai)
    if q:
        stmt = stmt.where(Kegiatan.judul.contains(q))

    total = db.scalar(select(func.count()).select_from(stmt.subquery())) or 0
    response.headers["X-Total-Count"] = str(total)
    arah_tanggal = Kegiatan.tanggal.desc() if urut == "terbaru" else Kegiatan.tanggal.asc()
    arah_id = Kegiatan.id.desc() if urut == "terbaru" else Kegiatan.id.asc()
    stmt = (
        stmt.options(joinedload(Kegiatan.kategori))
        .order_by(arah_tanggal, Kegiatan.selesai, arah_id)
        .limit(limit)
        .offset(offset)
    )
    return db.scalars(stmt).all()


@router.get("/{kegiatan_id}", response_model=KegiatanOut)
def detail_kegiatan(kegiatan_id: int, db: DbSession, user: UserAktif):
    return _ambil_atau_404(db, kegiatan_id, user)


@router.post("", response_model=KegiatanOut, status_code=status.HTTP_201_CREATED)
def tambah_kegiatan(data: KegiatanInput, db: DbSession, user: UserAktif):
    _cek_kategori(db, data)
    kegiatan = Kegiatan(**data.model_dump(), user_id=user.id)
    db.add(kegiatan)
    db.commit()
    db.refresh(kegiatan)
    return kegiatan


@router.put("/{kegiatan_id}", response_model=KegiatanOut)
def ubah_kegiatan(kegiatan_id: int, data: KegiatanInput, db: DbSession, user: UserAktif):
    kegiatan = _ambil_atau_404(db, kegiatan_id, user)
    _cek_kategori(db, data, kegiatan)
    bukti_lama = kegiatan.bukti if data.tipe == Tipe.tanpa else None
    for kolom, nilai in data.model_dump().items():
        setattr(kegiatan, kolom, nilai)
    if data.tipe == Tipe.tanpa:
        kegiatan.bukti = None
    db.commit()
    db.refresh(kegiatan)
    hapus_bukti(bukti_lama)
    return kegiatan


@router.patch("/{kegiatan_id}", response_model=KegiatanOut)
def ubah_sebagian(
    kegiatan_id: int,
    data: KegiatanPatch,
    db: DbSession,
    user: UserAktif,
):
    kegiatan = _ambil_atau_404(db, kegiatan_id, user)
    gabungan = KegiatanOut.model_validate(kegiatan).model_dump()
    gabungan.update(data.model_dump(exclude_unset=True))
    try:
        valid = KegiatanInput.model_validate(gabungan)
    except ValidationError as error:
        errors = error.errors(include_url=False, include_context=False)
        for item in errors:
            if not item["loc"] or item["loc"][0] != "body":
                item["loc"] = ("body", *item["loc"])
        raise RequestValidationError(errors, body=data.model_dump(exclude_unset=True)) from error
    _cek_kategori(db, valid, kegiatan)
    bukti_lama = kegiatan.bukti if valid.tipe == Tipe.tanpa else None
    for kolom, nilai in valid.model_dump().items():
        setattr(kegiatan, kolom, nilai)
    if valid.tipe == Tipe.tanpa:
        kegiatan.bukti = None
    db.commit()
    db.refresh(kegiatan)
    hapus_bukti(bukti_lama)
    return kegiatan


@router.post("/{kegiatan_id}/bukti", response_model=KegiatanOut)
async def unggah_bukti(
    kegiatan_id: int,
    berkas: UploadFile,
    db: DbSession,
    user: UserAktif,
):
    """Unggah foto struk (multipart/form-data, field `berkas`). Foto lama diganti."""
    kegiatan = _ambil_atau_404(db, kegiatan_id, user)
    if kegiatan.tipe == Tipe.tanpa:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "Bukti hanya untuk pemasukan/pengeluaran",
        )
    lama = kegiatan.bukti
    kegiatan.bukti = await simpan_bukti(berkas)
    db.commit()
    db.refresh(kegiatan)
    hapus_bukti(lama)
    return kegiatan


@router.delete("/{kegiatan_id}/bukti", response_model=KegiatanOut)
def hapus_bukti_kegiatan(kegiatan_id: int, db: DbSession, user: UserAktif):
    kegiatan = _ambil_atau_404(db, kegiatan_id, user)
    lama = kegiatan.bukti
    kegiatan.bukti = None
    db.commit()
    db.refresh(kegiatan)
    hapus_bukti(lama)
    return kegiatan


@router.delete("/{kegiatan_id}", status_code=status.HTTP_204_NO_CONTENT)
def hapus_kegiatan(kegiatan_id: int, db: DbSession, user: UserAktif) -> Response:
    kegiatan = _ambil_atau_404(db, kegiatan_id, user)
    bukti = kegiatan.bukti
    db.delete(kegiatan)
    db.commit()
    hapus_bukti(bukti)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
