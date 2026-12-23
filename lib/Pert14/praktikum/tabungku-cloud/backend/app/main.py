import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from .config import settings
from .routers import auth, health, kategori, kegiatan, laporan, pengumuman

app = FastAPI(
    title="TabungKu API",
    version="1.0.0",
    docs_url=None if settings.produksi else "/docs",
    redoc_url=None,
    openapi_url=None if settings.produksi else "/openapi.json",
)

if settings.cors_origins:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=[o.strip() for o in settings.cors_origins.split(",") if o.strip()],
        allow_methods=["*"],
        allow_headers=["Authorization", "Content-Type"],
    )


@app.get("/")
def beranda():
    return {"pesan": "Selamat datang di TabungKu API."}


@app.get("/info")
def info():
    return {
        "nama_aplikasi": app.title,
        "versi": app.version,
        "lingkungan": settings.app_env,
        "zona_waktu": os.environ.get("TZ", "UTC"),
    }


os.makedirs(settings.upload_dir, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=settings.upload_dir), name="uploads")

app.include_router(health.router)
app.include_router(auth.router)
app.include_router(kategori.router)
app.include_router(kegiatan.router)
app.include_router(laporan.router)
app.include_router(pengumuman.router)
