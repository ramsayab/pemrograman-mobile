<?php

namespace App\Filament\Resources\Kegiatans\Pages;

use App\Filament\Resources\Kegiatans\KegiatanResource;
use App\Models\Kegiatan;
use Filament\Actions\Action;
use Filament\Resources\Pages\ManageRecords;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ManageKegiatans extends ManageRecords
{
    protected static string $resource = KegiatanResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Action::make('ekspor_csv')
                ->label('Ekspor CSV')
                ->icon('heroicon-o-arrow-down-tray')
                ->color('gray')
                ->action(function (): StreamedResponse {
                    $records = $this->getFilteredSortedTableQuery()
                        ->with(['pengguna', 'kategori'])
                        ->get();

                    $filename = 'kegiatan_' . now()->format('Ymd_His') . '.csv';

                    return response()->streamDownload(function () use ($records): void {
                        $out = fopen('php://output', 'w');
                        fputcsv($out, ['tanggal', 'pengguna', 'judul', 'tipe', 'kategori', 'nominal', 'selesai']);
                        /** @var Kegiatan $item */
                        foreach ($records as $item) {
                            fputcsv($out, [
                                $item->tanggal?->format('Y-m-d'),
                                $item->pengguna?->nama ?? '-',
                                $item->judul,
                                $item->tipe,
                                $item->kategori?->nama ?? '-',
                                $item->nominal,
                                $item->selesai ? 'ya' : 'tidak',
                            ]);
                        }
                        fclose($out);
                    }, $filename, [
                        'Content-Type' => 'text/csv; charset=UTF-8',
                    ]);
                }),
        ];
    }
}
