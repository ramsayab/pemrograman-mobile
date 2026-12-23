<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use App\Models\Pengguna;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;
use Illuminate\Support\Carbon;

class StatsOverview extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    protected function getStats(): array
    {
        $hariIni = Carbon::today();
        $tujuhHariLalu = Carbon::today()->subDays(6);

        $penggunaAktif = Pengguna::where('aktif', true)->count();
        $pendaftarHariIni = Pengguna::whereDate('created_at', $hariIni)->count();

        $kegiatanHariIni = Kegiatan::whereDate('tanggal', $hariIni)->count();
        $selesaiHariIni = Kegiatan::whereDate('tanggal', $hariIni)
            ->where('selesai', true)
            ->count();

        $perHari = Kegiatan::query()
            ->selectRaw('DATE(tanggal) as tgl, COUNT(*) as jumlah')
            ->whereDate('tanggal', '>=', $tujuhHariLalu)
            ->whereDate('tanggal', '<=', $hariIni)
            ->groupBy('tgl')
            ->pluck('jumlah', 'tgl');

        $sparkline = [];
        for ($i = 6; $i >= 0; $i--) {
            $tgl = Carbon::today()->subDays($i)->toDateString();
            $sparkline[] = (int) ($perHari[$tgl] ?? 0);
        }

        $pemasukanHariIni = (int) Kegiatan::whereDate('tanggal', $hariIni)
            ->where('tipe', 'pemasukan')
            ->sum('nominal');

        $pengeluaranHariIni = (int) Kegiatan::whereDate('tanggal', $hariIni)
            ->where('tipe', 'pengeluaran')
            ->sum('nominal');

        return [
            Stat::make('Pengguna aktif', number_format($penggunaAktif, 0, ',', '.'))
                ->description("{$pendaftarHariIni} pendaftar hari ini")
                ->color('primary'),
            Stat::make('Kegiatan hari ini', number_format($kegiatanHariIni, 0, ',', '.'))
                ->description("{$selesaiHariIni} selesai")
                ->chart($sparkline)
                ->color('info'),
            Stat::make('Pemasukan hari ini', $this->formatRupiah($pemasukanHariIni))
                ->color('success'),
            Stat::make('Pengeluaran hari ini', $this->formatRupiah($pengeluaranHariIni))
                ->color('danger'),
        ];
    }

    private function formatRupiah(int $nominal): string
    {
        return 'Rp ' . number_format($nominal, 0, ',', '.');
    }
}
