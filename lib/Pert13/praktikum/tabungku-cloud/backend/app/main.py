import os

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles

from .config import settings
from .routers import auth, health, kategori, kegiatan, laporan

app = FastAPI(title="TabungKu API", version="0.3.0")


@app.get("/")
def beranda():
    return {"pesan": "Selamat datang di TabungKu API. Dokumentasi: /docs"}


@app.get("/info")
def info():
    return {
        "nama_aplikasi": app.title,
        "versi": app.version,
        "zona_waktu": os.environ.get("TZ", "UTC"),
    }


# Foto bukti dapat dibuka langsung: GET /uploads/<nama-berkas>.
# Nama berkas acak (UUID) sehingga tidak dapat ditebak.
os.makedirs(settings.upload_dir, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=settings.upload_dir), name="uploads")

app.include_router(health.router)
app.include_router(auth.router)
app.include_router(kategori.router)
app.include_router(kegiatan.router)
app.include_router(laporan.router)
