import strawberry

from .database import SessionLocal
from .models import Catatan as CatatanModel


@strawberry.type
class Catatan:
    id: int
    isi: str
    dibuat_pada: str


@strawberry.type
class Query:
    @strawberry.field
    def pesan(self) -> str:
        return "GraphQL TabungKu siap"

    @strawberry.field
    def semua_catatan(self) -> list[Catatan]:
        with SessionLocal() as session:
            rows = session.query(CatatanModel).order_by(CatatanModel.id.desc()).all()
            return [
                Catatan(
                    id=row.id,
                    isi=row.isi,
                    dibuat_pada=row.dibuat_pada.isoformat(sep=" "),
                )
                for row in rows
            ]


@strawberry.type
class Mutation:
    @strawberry.mutation
    def tambah_catatan(self, isi: str) -> Catatan:
        isi_bersih = isi.strip()
        if not isi_bersih:
            raise ValueError("Isi catatan tidak boleh kosong")
        if len(isi_bersih) > 255:
            raise ValueError("Isi catatan maksimal 255 karakter")

        with SessionLocal() as session:
            row = CatatanModel(isi=isi_bersih)
            session.add(row)
            session.commit()
            session.refresh(row)
            return Catatan(
                id=row.id,
                isi=row.isi,
                dibuat_pada=row.dibuat_pada.isoformat(sep=" "),
            )


schema = strawberry.Schema(query=Query, mutation=Mutation)
