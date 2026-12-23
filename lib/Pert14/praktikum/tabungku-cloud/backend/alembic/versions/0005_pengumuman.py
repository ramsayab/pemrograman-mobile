"""Tabel pengumuman dari admin untuk pengguna aplikasi.

Revision ID: 0005
Revises: 0004
"""
from alembic import op
import sqlalchemy as sa

revision = "0005"
down_revision = "0004"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "pengumuman",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("judul", sa.String(120), nullable=False),
        sa.Column("isi", sa.Text(), nullable=False),
        sa.Column("penting", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("mulai_tayang", sa.Date(), nullable=False),
        sa.Column("selesai_tayang", sa.Date(), nullable=False),
        sa.Column("aktif", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("created_at", sa.DateTime(), nullable=False, server_default=sa.func.now()),
    )
    op.create_index("ix_pengumuman_mulai_tayang", "pengumuman", ["mulai_tayang"])
    op.create_index("ix_pengumuman_selesai_tayang", "pengumuman", ["selesai_tayang"])


def downgrade() -> None:
    op.drop_index("ix_pengumuman_selesai_tayang", table_name="pengumuman")
    op.drop_index("ix_pengumuman_mulai_tayang", table_name="pengumuman")
    op.drop_table("pengumuman")
