<?php

namespace App\Filament\Resources\Pengumumans;

use App\Filament\Resources\Pengumumans\Pages\ManagePengumumans;
use App\Models\Pengumuman;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Table;

class PengumumanResource extends Resource
{
    protected static ?string $model = Pengumuman::class;

    protected static ?string $modelLabel = 'Pengumuman';

    protected static ?string $pluralModelLabel = 'Pengumuman';

    protected static ?string $recordTitleAttribute = 'judul';

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedMegaphone;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('judul')
                ->required()
                ->maxLength(120)
                ->columnSpanFull(),
            Textarea::make('isi')
                ->required()
                ->rows(3)
                ->columnSpanFull(),
            DatePicker::make('mulai_tayang')
                ->label('Mulai tayang')
                ->required(),
            DatePicker::make('selesai_tayang')
                ->label('Selesai tayang')
                ->required()
                ->afterOrEqual('mulai_tayang'),
            Toggle::make('penting')
                ->label('Tandai penting')
                ->default(false),
            Toggle::make('aktif')
                ->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('id', 'desc')
            ->columns([
                TextColumn::make('judul')->searchable(),
                IconColumn::make('penting')->boolean()->label('Penting'),
                TextColumn::make('mulai_tayang')->label('Mulai')->date('d M Y')->sortable(),
                TextColumn::make('selesai_tayang')->label('Selesai')->date('d M Y')->sortable(),
                TextColumn::make('status_tayang')
                    ->label('Status')
                    ->state(fn (Pengumuman $record): string => $record->statusTayang())
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        'Tayang' => 'success',
                        'Terjadwal' => 'info',
                        'Nonaktif' => 'danger',
                        default => 'gray',
                    }),
                ToggleColumn::make('aktif'),
            ])
            ->recordActions([
                EditAction::make(),
                DeleteAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManagePengumumans::route('/'),
        ];
    }
}
