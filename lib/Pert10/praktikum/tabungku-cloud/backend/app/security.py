from datetime import datetime, timedelta, timezone

import jwt
from pwdlib import PasswordHash

from .config import settings

_hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def cek_password(password: str, hash_tersimpan: str) -> bool:
    return _hasher.verify(password, hash_tersimpan)


def _buat_token(user_id: int, jenis: str, *, menit: int = 0, hari: int = 0) -> str:
    sekarang = datetime.now(timezone.utc)
    payload = {
        "sub": str(user_id),
        "jenis": jenis,
        "iat": sekarang,
        "exp": sekarang + timedelta(minutes=menit, days=hari),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algoritma)


def buat_access_token(user_id: int) -> str:
    return _buat_token(
        user_id,
        "access",
        menit=settings.access_token_menit,
    )


def buat_refresh_token(user_id: int) -> str:
    return _buat_token(
        user_id,
        "refresh",
        hari=settings.refresh_token_hari,
    )


def baca_token(token: str) -> dict:
    """Decode token; PyJWT menolak token rusak dan kedaluwarsa."""
    return jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algoritma])
