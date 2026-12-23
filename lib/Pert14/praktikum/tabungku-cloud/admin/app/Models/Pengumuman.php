<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Table;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Pengumuman sistem dari admin untuk aplikasi mobile.
 * Tabel `pengumuman` dibuat dan dimigrasi oleh Alembic (revisi 0005).
 */
#[Table('pengumuman')]
#[Fillable(['judul', 'isi', 'penting', 'mulai_tayang', 'selesai_tayang', 'aktif'])]
class Pengumuman extends Model
{
    public const UPDATED_AT = null;

    protected function casts(): array
    {
        return [
            'penting' => 'boolean',
            'aktif' => 'boolean',
            'mulai_tayang' => 'date',
            'selesai_tayang' => 'date',
        ];
    }

    public function statusTayang(): string
    {
        if (! $this->aktif) {
            return 'Nonaktif';
        }
        $hariIni = Carbon::today();
        if ($this->mulai_tayang && $hariIni->lt($this->mulai_tayang->startOfDay())) {
            return 'Terjadwal';
        }
        if ($this->selesai_tayang && $hariIni->gt($this->selesai_tayang->endOfDay())) {
            return 'Berakhir';
        }

        return 'Tayang';
    }
}
