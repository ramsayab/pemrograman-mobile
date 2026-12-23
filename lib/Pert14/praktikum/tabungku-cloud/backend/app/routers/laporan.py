import calendar
import csv
from datetime import date, timedelta
import io

from fastapi import APIRouter, HTTPException, Query, Response
from sqlalchemy import case, func, select
from sqlalchemy.orm import joinedload

from ..deps import DbSession, UserAktif
from ..models import Kategori, Kegiatan, Tipe
from ..schemas import LaporanBulananOut, LaporanHarianOut, LaporanRentangOut

router = APIRouter(prefix="/laporan", tags=["laporan"])


def _ringkasan_select():
    pemasukan = func.coalesce(
        func.sum(case((Kegiatan.tipe == Tipe.pemasukan, Kegiatan.nominal), else_=0)), 0
    )
    pengeluaran = func.coalesce(
        func.sum(case((Kegiatan.tipe == Tipe.pengeluaran, Kegiatan.nominal), else_=0)), 0
    )
    selesai = func.coalesce(
        func.sum(case((Kegiatan.selesai.is_(True), 1), else_=0)), 0
    )
    return pemasukan.label("pemasukan"), pengeluaran.label("pengeluaran"), selesai.label("selesai")


def _per_kategori_rentang(db: DbSession, user_id: int, mulai: date, sampai: date) -> list[dict]:
    rows = db.execute(
        select(
            Kategori.nama.label("kategori"),
            func.coalesce(func.sum(Kegiatan.nominal), 0).label("total"),
        )
        .join(Kegiatan.kategori)
        .where(
            Kegiatan.tanggal.between(mulai, sampai),
            Kegiatan.tipe == Tipe.pengeluaran,
            Kegiatan.user_id == user_id,
        )
        .group_by(Kategori.nama)
        .order_by(func.sum(Kegiatan.nominal).desc(), Kategori.nama.asc())
    ).mappings().all()
    return [dict(item) for item in rows]


@router.get("/harian", response_model=LaporanHarianOut)
def laporan_harian(
    db: DbSession,
    user: UserAktif,
    tanggal: date = Query(..., description="Tanggal laporan, format YYYY-MM-DD"),
):
    pemasukan_expr, pengeluaran_expr, selesai_expr = _ringkasan_select()
    row = db.execute(
        select(
            func.count(Kegiatan.id).label("jumlah_kegiatan"),
            selesai_expr,
            pemasukan_expr,
            pengeluaran_expr,
        ).where(Kegiatan.tanggal == tanggal, Kegiatan.user_id == user.id)
    ).mappings().one()

    total_pemasukan = int(row["pemasukan"])
    total_pengeluaran = int(row["pengeluaran"])
    return {
        "tanggal": tanggal,
        "jumlah_kegiatan": int(row["jumlah_kegiatan"]),
        "selesai": int(row["selesai"]),
        "pemasukan": total_pemasukan,
        "pengeluaran": total_pengeluaran,
        "tabungan": total_pemasukan - total_pengeluaran,
        "per_kategori": _per_kategori_rentang(db, user.id, tanggal, tanggal),
    }


@router.get("/rentang", response_model=LaporanRentangOut)
def laporan_rentang(
    db: DbSession,
    user: UserAktif,
    mulai: date = Query(..., description="Tanggal awal, format YYYY-MM-DD"),
    sampai: date = Query(..., description="Tanggal akhir, format YYYY-MM-DD"),
):
    jumlah_hari = (sampai - mulai).days + 1
    if jumlah_hari <= 0:
        raise HTTPException(status_code=400, detail="Tanggal mulai harus sebelum atau sama dengan tanggal akhir")
    if jumlah_hari > 31:
        raise HTTPException(status_code=400, detail="Rentang laporan maksimal 31 hari")

    pemasukan_expr, pengeluaran_expr, selesai_expr = _ringkasan_select()
    rows = db.execute(
        select(
            Kegiatan.tanggal.label("tanggal"),
            func.count(Kegiatan.id).label("jumlah_kegiatan"),
            selesai_expr,
            pemasukan_expr,
            pengeluaran_expr,
        )
        .where(
            Kegiatan.tanggal.between(mulai, sampai),
            Kegiatan.user_id == user.id,
        )
        .group_by(Kegiatan.tanggal)
        .order_by(Kegiatan.tanggal)
    ).mappings().all()

    per_tanggal = {row["tanggal"]: row for row in rows}
    harian = []
    for indeks in range(jumlah_hari):
        tanggal = mulai + timedelta(days=indeks)
        row = per_tanggal.get(tanggal)
        pemasukan = int(row["pemasukan"]) if row else 0
        pengeluaran = int(row["pengeluaran"]) if row else 0
        harian.append({
            "tanggal": tanggal,
            "jumlah_kegiatan": int(row["jumlah_kegiatan"]) if row else 0,
            "selesai": int(row["selesai"]) if row else 0,
            "pemasukan": pemasukan,
            "pengeluaran": pengeluaran,
            "tabungan": pemasukan - pengeluaran,
        })

    return {"mulai": mulai, "sampai": sampai, "harian": harian}


@router.get("/bulanan", response_model=LaporanBulananOut)
def laporan_bulanan(
    db: DbSession,
    user: UserAktif,
    tahun: int = Query(..., ge=2000, le=2100),
    bulan: int = Query(..., ge=1, le=12),
):
    jumlah_hari = calendar.monthrange(tahun, bulan)[1]
    mulai = date(tahun, bulan, 1)
    sampai = date(tahun, bulan, jumlah_hari)

    pemasukan_expr, pengeluaran_expr, selesai_expr = _ringkasan_select()
    total_row = db.execute(
        select(
            func.count(Kegiatan.id).label("jumlah_kegiatan"),
            selesai_expr,
            pemasukan_expr,
            pengeluaran_expr,
        ).where(
            Kegiatan.tanggal.between(mulai, sampai),
            Kegiatan.user_id == user.id,
        )
    ).mappings().one()

    harian_rows = db.execute(
        select(
            Kegiatan.tanggal.label("tanggal"),
            pemasukan_expr,
            pengeluaran_expr,
        )
        .where(
            Kegiatan.tanggal.between(mulai, sampai),
            Kegiatan.user_id == user.id,
        )
        .group_by(Kegiatan.tanggal)
    ).mappings().all()
    tabungan_per_hari = {
        row["tanggal"]: int(row["pemasukan"]) - int(row["pengeluaran"])
        for row in harian_rows
    }

    hari_ini = date.today()
    hari_target_tercapai = 0
    for hari in range(1, jumlah_hari + 1):
        tgl = date(tahun, bulan, hari)
        if tgl <= hari_ini and tabungan_per_hari.get(tgl, 0) >= user.target_harian:
            hari_target_tercapai += 1

    total_pemasukan = int(total_row["pemasukan"])
    total_pengeluaran = int(total_row["pengeluaran"])
    return {
        "tahun": tahun,
        "bulan": bulan,
        "jumlah_kegiatan": int(total_row["jumlah_kegiatan"]),
        "selesai": int(total_row["selesai"]),
        "pemasukan": total_pemasukan,
        "pengeluaran": total_pengeluaran,
        "tabungan": total_pemasukan - total_pengeluaran,
        "per_kategori": _per_kategori_rentang(db, user.id, mulai, sampai),
        "jumlah_hari": jumlah_hari,
        "hari_target_tercapai": hari_target_tercapai,
    }


@router.get("/ekspor.csv")
def ekspor_csv(
    db: DbSession,
    user: UserAktif,
    mulai: date = Query(..., description="Tanggal awal, format YYYY-MM-DD"),
    sampai: date = Query(..., description="Tanggal akhir, format YYYY-MM-DD"),
) -> Response:
    jumlah_hari = (sampai - mulai).days + 1
    if jumlah_hari <= 0:
        raise HTTPException(
            status_code=400,
            detail="Tanggal mulai harus sebelum atau sama dengan tanggal akhir",
        )
    if jumlah_hari > 366:
        raise HTTPException(
            status_code=400,
            detail="Rentang ekspor maksimal 366 hari",
        )

    rows = db.scalars(
        select(Kegiatan)
        .options(joinedload(Kegiatan.kategori))
        .where(
            Kegiatan.tanggal.between(mulai, sampai),
            Kegiatan.user_id == user.id,
        )
        .order_by(Kegiatan.tanggal.asc(), Kegiatan.id.asc())
    ).all()

    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(["tanggal", "judul", "tipe", "kategori", "nominal", "selesai"])
    for item in rows:
        writer.writerow([
            item.tanggal.isoformat(),
            item.judul,
            item.tipe.value,
            item.nama_kategori,
            item.nominal,
            "ya" if item.selesai else "tidak",
        ])

    nama_berkas = f"kegiatan_{mulai.isoformat()}_{sampai.isoformat()}.csv"
    return Response(
        content=buf.getvalue(),
        media_type="text/csv; charset=utf-8",
        headers={"Content-Disposition": f'attachment; filename="{nama_berkas}"'},
    )
