<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Kategori pengeluaran. Tabel `kategori` dibuat dan dimigrasi oleh
 * Alembic (FastAPI), jadi TIDAK ada migrasi Laravel untuk tabel ini.
 */
#[Table('kategori')]
#[Fillable(['nama', 'urutan', 'aktif'])]
class Kategori extends Model
{
    protected function casts(): array
    {
        return [
            'urutan' => 'integer',
            'aktif' => 'boolean',
        ];
    }

    public function kegiatan(): HasMany
    {
        return $this->hasMany(Kegiatan::class, 'kategori_id');
    }
}
