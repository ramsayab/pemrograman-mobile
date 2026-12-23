<?php

namespace App\Filament\Resources\Penggunas;

use App\Filament\Resources\Penggunas\Pages\ManagePenggunas;
use App\Models\Pengguna;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class PenggunaResource extends Resource
{
    protected static ?string $model = Pengguna::class;

    protected static ?string $modelLabel = 'Pengguna';

    protected static ?string $pluralModelLabel = 'Pengguna';

    protected static ?string $recordTitleAttribute = 'nama';

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedUsers;

    public static function canCreate(): bool
    {
        return false;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('nama')
                ->required()
                ->maxLength(100),
            TextInput::make('email')
                ->disabled()
                ->dehydrated(false),
            TextInput::make('target_harian')
                ->label('Target harian')
                ->numeric()
                ->minValue(0)
                ->maxValue(10_000_000)
                ->required(),
            Toggle::make('aktif')
                ->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('nama')->searchable(),
                TextColumn::make('email')->searchable(),
                TextColumn::make('target_harian')
                    ->label('Target harian')
                    ->money('IDR', locale: 'id', decimalPlaces: 0),
                TextColumn::make('kegiatan_count')
                    ->counts('kegiatan')
                    ->label('Kegiatan'),
                TextColumn::make('kegiatan_sum_nominal')
                    ->sum([
                        'kegiatan' => fn (Builder $query): Builder => $query->where('tipe', 'pengeluaran'),
                    ], 'nominal')
                    ->label('Total pengeluaran')
                    ->money('IDR', locale: 'id', decimalPlaces: 0)
                    ->placeholder('Rp 0'),
                ToggleColumn::make('aktif'),
                TextColumn::make('created_at')
                    ->label('Tanggal daftar')
                    ->date('d M Y')
                    ->sortable(),
            ])
            ->filters([
                TernaryFilter::make('aktif'),
            ])
            ->recordActions([
                EditAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManagePenggunas::route('/'),
        ];
    }
}
