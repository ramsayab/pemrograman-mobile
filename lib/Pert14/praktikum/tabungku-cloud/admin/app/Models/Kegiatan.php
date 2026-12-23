<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Kegiatan pengguna mobile. Tabel `kegiatan` dibuat dan dimigrasi oleh
 * Alembic (FastAPI), jadi TIDAK ada migrasi Laravel untuk tabel ini.
 */
#[Table('kegiatan')]
#[Fillable(['judul', 'tanggal', 'selesai', 'tipe', 'nominal', 'kategori_id', 'catatan', 'bukti', 'user_id'])]
class Kegiatan extends Model
{
    protected function casts(): array
    {
        return [
            'tanggal' => 'date',
            'selesai' => 'boolean',
            'nominal' => 'integer',
        ];
    }

    /** URL lengkap foto bukti, disajikan oleh FastAPI di /uploads. */
    public function buktiUrl(): ?string
    {
        return $this->bukti
            ? rtrim((string) config('services.tabungku_api.url'), '/') . '/' . ltrim($this->bukti, '/')
            : null;
    }

    public function pengguna(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'user_id');
    }

    public function kategori(): BelongsTo
    {
        return $this->belongsTo(Kategori::class, 'kategori_id');
    }
}
