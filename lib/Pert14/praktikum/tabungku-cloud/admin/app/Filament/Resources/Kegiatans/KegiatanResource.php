<?php

namespace App\Filament\Resources\Kegiatans;

use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use App\Models\Kegiatan;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\DatePicker;
use Filament\Infolists\Components\IconEntry;
use Filament\Infolists\Components\ImageEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\Indicator;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;

class KegiatanResource extends Resource
{
    protected static ?string $model = Kegiatan::class;

    protected static ?string $modelLabel = 'Kegiatan';

    protected static ?string $pluralModelLabel = 'Kegiatan';

    protected static ?string $recordTitleAttribute = 'judul';

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedClipboardDocumentList;

    public const TIPE = [
        'tanpa' => 'Tanpa transaksi',
        'pemasukan' => 'Pemasukan',
        'pengeluaran' => 'Pengeluaran',
    ];

    public static function canCreate(): bool
    {
        return false;
    }

    public static function infolist(Schema $schema): Schema
    {
        return $schema->components([
            TextEntry::make('judul'),
            TextEntry::make('pengguna.nama')->label('Pengguna'),
            TextEntry::make('tanggal')->date('d M Y'),
            TextEntry::make('tipe')
                ->badge()
                ->formatStateUsing(fn (string $state): string => self::TIPE[$state] ?? $state)
                ->color(fn (string $state): string => match ($state) {
                    'pemasukan' => 'success',
                    'pengeluaran' => 'danger',
                    default => 'gray',
                }),
            TextEntry::make('nominal')->money('IDR', locale: 'id', decimalPlaces: 0),
            TextEntry::make('kategori.nama')
                ->label('Kategori')
                ->placeholder('-'),
            IconEntry::make('selesai')->boolean(),
            TextEntry::make('catatan')->placeholder('-')->columnSpanFull(),
            ImageEntry::make('bukti')
                ->label('Bukti struk')
                ->state(fn (Kegiatan $record): ?string => $record->buktiUrl())
                ->imageHeight(320)
                ->visible(fn (Kegiatan $record): bool => filled($record->bukti))
                ->columnSpanFull(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('tanggal', 'desc')
            ->columns([
                TextColumn::make('tanggal')->date('d M Y')->sortable(),
                TextColumn::make('judul')->searchable(),
                TextColumn::make('pengguna.nama')->label('Pengguna')->searchable(),
                TextColumn::make('tipe')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => self::TIPE[$state] ?? $state)
                    ->color(fn (string $state): string => match ($state) {
                        'pemasukan' => 'success',
                        'pengeluaran' => 'danger',
                        default => 'gray',
                    }),
                TextColumn::make('nominal')
                    ->money('IDR', locale: 'id', decimalPlaces: 0)
                    ->sortable(),
                TextColumn::make('kategori.nama')
                    ->label('Kategori')
                    ->placeholder('-'),
                ImageColumn::make('bukti')
                    ->label('Bukti')
                    ->state(fn (Kegiatan $record): ?string => $record->buktiUrl())
                    ->imageHeight(40),
                IconColumn::make('selesai')->boolean(),
            ])
            ->filters([
                SelectFilter::make('tipe')->options(self::TIPE),
                SelectFilter::make('kategori_id')
                    ->label('Kategori')
                    ->relationship('kategori', 'nama')
                    ->searchable()
                    ->preload(),
                SelectFilter::make('user_id')
                    ->label('Pengguna')
                    ->relationship('pengguna', 'nama')
                    ->searchable()
                    ->preload(),
                Filter::make('rentang_tanggal')
                    ->label('Rentang tanggal')
                    ->schema([
                        DatePicker::make('dari')->label('Dari tanggal'),
                        DatePicker::make('sampai')->label('Sampai tanggal'),
                    ])
                    ->query(function (Builder $query, array $data): Builder {
                        return $query
                            ->when(
                                $data['dari'] ?? null,
                                fn (Builder $query, $date): Builder => $query->whereDate('tanggal', '>=', $date),
                            )
                            ->when(
                                $data['sampai'] ?? null,
                                fn (Builder $query, $date): Builder => $query->whereDate('tanggal', '<=', $date),
                            );
                    })
                    ->indicateUsing(function (array $data): array {
                        $indicators = [];
                        if ($data['dari'] ?? null) {
                            $indicators[] = Indicator::make('Dari ' . Carbon::parse($data['dari'])->format('d M Y'))
                                ->removeField('dari');
                        }
                        if ($data['sampai'] ?? null) {
                            $indicators[] = Indicator::make('Sampai ' . Carbon::parse($data['sampai'])->format('d M Y'))
                                ->removeField('sampai');
                        }

                        return $indicators;
                    }),
            ])
            ->recordActions([
                ViewAction::make(),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageKegiatans::route('/'),
        ];
    }
}
