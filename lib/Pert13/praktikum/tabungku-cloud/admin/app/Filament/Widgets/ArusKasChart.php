<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Filament\Widgets\ChartWidget;
use Illuminate\Support\Carbon;

class ArusKasChart extends ChartWidget
{
    protected ?string $heading = 'Arus Kas 14 Hari Terakhir';

    protected static ?int $sort = 3;

    protected int|string|array $columnSpan = 'full';

    protected function getData(): array
    {
        $mulai = Carbon::today()->subDays(13);
        $sampai = Carbon::today();

        $rows = Kegiatan::query()
            ->selectRaw(
                "DATE(tanggal) as tgl, " .
                "COALESCE(SUM(CASE WHEN tipe = 'pemasukan' THEN nominal ELSE 0 END), 0) as pemasukan, " .
                "COALESCE(SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal ELSE 0 END), 0) as pengeluaran"
            )
            ->whereDate('tanggal', '>=', $mulai)
            ->whereDate('tanggal', '<=', $sampai)
            ->groupBy('tgl')
            ->get()
            ->keyBy('tgl');

        $labels = [];
        $pemasukan = [];
        $pengeluaran = [];

        for ($i = 13; $i >= 0; $i--) {
            $tanggal = Carbon::today()->subDays($i);
            $kunci = $tanggal->toDateString();
            $baris = $rows->get($kunci);

            $labels[] = $tanggal->format('d M');
            $pemasukan[] = (int) ($baris->pemasukan ?? 0);
            $pengeluaran[] = (int) ($baris->pengeluaran ?? 0);
        }

        return [
            'datasets' => [
                [
                    'label' => 'Pemasukan',
                    'data' => $pemasukan,
                    'borderColor' => '#0d9488',
                    'backgroundColor' => 'rgba(13, 148, 136, 0.15)',
                    'tension' => 0.3,
                ],
                [
                    'label' => 'Pengeluaran',
                    'data' => $pengeluaran,
                    'borderColor' => '#ef4444',
                    'backgroundColor' => 'rgba(239, 68, 68, 0.15)',
                    'tension' => 0.3,
                ],
            ],
            'labels' => $labels,
        ];
    }

    protected function getType(): string
    {
        return 'line';
    }
}
