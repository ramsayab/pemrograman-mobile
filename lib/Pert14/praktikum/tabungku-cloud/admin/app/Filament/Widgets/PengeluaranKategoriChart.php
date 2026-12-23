<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Filament\Widgets\ChartWidget;
use Illuminate\Support\Carbon;

class PengeluaranKategoriChart extends ChartWidget
{
    protected ?string $heading = 'Pengeluaran per Kategori';

    protected static ?int $sort = 2;

    public ?string $filter = '30';

    protected function getFilters(): ?array
    {
        return [
            '7' => '7 hari terakhir',
            '30' => '30 hari terakhir',
            '365' => '1 tahun terakhir',
        ];
    }

    protected function getData(): array
    {
        $jumlahHari = match ($this->filter) {
            '7' => 7,
            '365' => 365,
            default => 30,
        };
        $mulai = Carbon::today()->subDays($jumlahHari - 1);

        $rows = Kegiatan::query()
            ->join('kategori', 'kategori.id', '=', 'kegiatan.kategori_id')
            ->selectRaw('kategori.nama as nama, COALESCE(SUM(kegiatan.nominal), 0) as total')
            ->where('kegiatan.tipe', 'pengeluaran')
            ->whereDate('kegiatan.tanggal', '>=', $mulai)
            ->groupBy('kategori.nama')
            ->orderByDesc('total')
            ->get();

        $palet = ['#0d9488', '#f59e0b', '#3b82f6', '#ec4899', '#8b5cf6', '#ef4444', '#10b981'];
        $warna = [];
        foreach ($rows as $index => $_) {
            $warna[] = $palet[$index % count($palet)];
        }

        return [
            'datasets' => [
                [
                    'label' => 'Pengeluaran',
                    'data' => $rows->pluck('total')->map(fn ($v) => (int) $v)->all(),
                    'backgroundColor' => $warna,
                ],
            ],
            'labels' => $rows->pluck('nama')->all(),
        ];
    }

    protected function getType(): string
    {
        return 'doughnut';
    }
}
