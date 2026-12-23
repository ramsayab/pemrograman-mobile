import pytest
from pydantic import ValidationError

from app.config import JWT_SECRET_BAWAAN, Settings


def test_produksi_menolak_jwt_secret_bawaan_dan_pendek():
    with pytest.raises(ValidationError, match="JWT_SECRET wajib diganti"):
        Settings(app_env="production", jwt_secret=JWT_SECRET_BAWAAN)

    with pytest.raises(ValidationError, match="JWT_SECRET wajib diganti"):
        Settings(app_env="production", jwt_secret="terlalu-pendek-123")


def test_produksi_menerima_jwt_secret_minimal_32_karakter():
    rahasia_kuat = "a" * 40
    cfg = Settings(app_env="production", jwt_secret=rahasia_kuat)
    assert cfg.produksi is True
    assert cfg.jwt_secret == rahasia_kuat
