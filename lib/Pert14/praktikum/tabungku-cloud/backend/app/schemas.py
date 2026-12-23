from datetime import date, datetime
import re

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator, model_validator

from .models import Tipe


class KegiatanBase(BaseModel):
    judul: str = Field(min_length=1, max_length=100, examples=["Makan siang"])
    tanggal: date = Field(examples=["2026-10-06"])
    selesai: bool = False
    tipe: Tipe = Tipe.tanpa
    nominal: int = Field(default=0, ge=0, examples=[15000])
    kategori_id: int | None = Field(default=None, examples=[1])
    catatan: str | None = None


class KegiatanInput(KegiatanBase):
    """Data POST/PUT dengan aturan bisnis TabungKu."""

    @field_validator("judul")
    @classmethod
    def judul_tidak_kosong(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("judul wajib diisi")
        return value

    @model_validator(mode="after")
    def cek_aturan_bisnis(self):
        if self.tipe == Tipe.tanpa:
            self.nominal = 0
            self.kategori_id = None
        elif self.nominal <= 0:
            raise ValueError("nominal wajib lebih dari 0 untuk pemasukan/pengeluaran")
        elif self.tipe == Tipe.pemasukan:
            self.kategori_id = None
        elif self.kategori_id is None:
            raise ValueError("kategori wajib dipilih untuk pengeluaran")
        return self


class KegiatanPatch(BaseModel):
    """PATCH hanya mengubah field yang dikirim."""

    judul: str | None = None
    tanggal: date | None = None
    selesai: bool | None = None
    tipe: Tipe | None = None
    nominal: int | None = None
    kategori_id: int | None = None
    catatan: str | None = None


class KegiatanOut(KegiatanBase):
    model_config = ConfigDict(from_attributes=True)

    id: int
    # Nama kategori untuk ditampilkan; dibaca dari properti model nama_kategori.
    kategori: str = Field(default="-", validation_alias="nama_kategori")
    bukti: str | None = None
    created_at: datetime
    updated_at: datetime


class KategoriOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    nama: str


class PerKategoriOut(BaseModel):
    kategori: str
    total: int


class Ringkasan(BaseModel):
    tanggal: date
    jumlah_kegiatan: int
    selesai: int
    pemasukan: int
    pengeluaran: int
    tabungan: int


class LaporanHarianOut(Ringkasan):
    per_kategori: list[PerKategoriOut]


class LaporanRentangOut(BaseModel):
    mulai: date
    sampai: date
    harian: list[Ringkasan]


class LaporanBulananOut(BaseModel):
    tahun: int
    bulan: int
    jumlah_kegiatan: int
    selesai: int
    pemasukan: int
    pengeluaran: int
    tabungan: int
    per_kategori: list[PerKategoriOut]
    jumlah_hari: int
    hari_target_tercapai: int


class UserCreate(BaseModel):
    nama: str = Field(min_length=1, max_length=100, examples=["Budi"])
    email: EmailStr = Field(examples=["budi@contoh.id"])
    password: str = Field(min_length=8, max_length=72, examples=["rahasia123"])

    @field_validator("nama")
    @classmethod
    def nama_tidak_kosong(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("nama wajib diisi")
        return value

    @field_validator("password")
    @classmethod
    def password_kuat(cls, value: str) -> str:
        if not re.search(r"[A-Za-z]", value) or not re.search(r"[0-9]", value):
            raise ValueError("password harus mengandung minimal satu huruf dan satu angka")
        return value


class PasswordGanti(BaseModel):
    password_lama: str = Field(min_length=1, max_length=72)
    password_baru: str = Field(min_length=8, max_length=72)

    @field_validator("password_baru")
    @classmethod
    def password_baru_kuat(cls, value: str) -> str:
        if not re.search(r"[A-Za-z]", value) or not re.search(r"[0-9]", value):
            raise ValueError("password harus mengandung minimal satu huruf dan satu angka")
        return value


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    nama: str
    email: str
    target_harian: int


class UserUpdate(BaseModel):
    nama: str | None = Field(default=None, min_length=1, max_length=100)
    target_harian: int | None = Field(default=None, ge=0, le=10_000_000)

    @field_validator("nama")
    @classmethod
    def nama_tidak_kosong_opsional(cls, value: str | None) -> str | None:
        if value is None:
            return None
        value = value.strip()
        if not value:
            raise ValueError("nama wajib diisi")
        return value


class Token(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class RefreshRequest(BaseModel):
    refresh_token: str


class PengumumanOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    judul: str
    isi: str
    penting: bool
    mulai_tayang: date
    selesai_tayang: date
