<?php

namespace Tests\Feature;

use App\Filament\Resources\Kategoris\KategoriResource;
use App\Filament\Resources\Kategoris\Pages\ManageKategoris;
use App\Filament\Resources\Kegiatans\KegiatanResource;
use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use App\Filament\Resources\Penggunas\Pages\ManagePenggunas;
use App\Filament\Resources\Penggunas\PenggunaResource;
use App\Filament\Resources\Pengumumans\Pages\ManagePengumumans;
use App\Filament\Resources\Pengumumans\PengumumanResource;
use App\Filament\Widgets\ArusKasChart;
use App\Filament\Widgets\PengeluaranKategoriChart;
use App\Filament\Widgets\StatsOverview;
use App\Models\Admin;
use App\Models\Kategori;
use App\Models\Kegiatan;
use App\Models\Pengguna;
use App\Models\Pengumuman;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Carbon;
use Livewire\Livewire;
use Tests\TestCase;

class DashboardTest extends TestCase
{
    use DatabaseTransactions;

    private Admin $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = Admin::firstOrCreate(
            ['email' => 'test-admin@tabungku.test'],
            ['name' => 'Admin Uji', 'password' => 'rahasia123'],
        );

        $this->actingAs($this->admin);
    }

    public function test_halaman_login_dan_dashboard_dapat_diakses(): void
    {
        auth()->logout();
        $this->get('/admin/login')->assertOk();

        $this->actingAs($this->admin)
            ->get('/admin')
            ->assertOk()
            ->assertSee('TabungKu Admin');
    }

    public function test_halaman_resource_dapat_diakses_dan_aturan_create_sesuai(): void
    {
        $this->get(KategoriResource::getUrl('index'))->assertOk();
        $this->get(PenggunaResource::getUrl('index'))->assertOk();
        $this->get(KegiatanResource::getUrl('index'))->assertOk();

        $this->assertFalse(PenggunaResource::canCreate());
        $this->assertFalse(KegiatanResource::canCreate());
    }

    public function test_widget_statistik_dan_grafik_terender(): void
    {
        $user = $this->buatPengguna('Widget User', 'widget@tabungku.test');
        $kat = Kategori::create(['nama' => 'UjiWidget', 'urutan' => 99, 'aktif' => true]);

        Kegiatan::create([
            'judul' => 'Gaji uji',
            'tanggal' => Carbon::today(),
            'selesai' => true,
            'tipe' => 'pemasukan',
            'nominal' => 500000,
            'kategori_id' => null,
            'user_id' => $user->id,
        ]);

        Kegiatan::create([
            'judul' => 'Makan uji',
            'tanggal' => Carbon::today(),
            'selesai' => false,
            'tipe' => 'pengeluaran',
            'nominal' => 35000,
            'kategori_id' => $kat->id,
            'user_id' => $user->id,
        ]);

        Livewire::test(StatsOverview::class)
            ->assertOk()
            ->assertSee('Pengguna aktif')
            ->assertSee('Kegiatan hari ini')
            ->assertSee('Pemasukan hari ini')
            ->assertSee('Pengeluaran hari ini');

        Livewire::test(PengeluaranKategoriChart::class)
            ->assertOk()
            ->set('filter', '7')
            ->assertOk()
            ->set('filter', '365')
            ->assertOk();

        Livewire::test(ArusKasChart::class)->assertOk();
    }

    public function test_filter_tabel_kegiatan_berfungsi(): void
    {
        $userA = $this->buatPengguna('Ani Filter', 'ani-filter@tabungku.test');
        $userB = $this->buatPengguna('Budi Filter', 'budi-filter@tabungku.test');
        $katA = Kategori::create(['nama' => 'KatUjiA', 'urutan' => 91, 'aktif' => true]);
        $katB = Kategori::create(['nama' => 'KatUjiB', 'urutan' => 92, 'aktif' => true]);

        $hariIni = Carbon::today();
        $bulanLalu = Carbon::today()->subDays(25);

        $kegPengeluaranA = Kegiatan::create([
            'judul' => 'Pengeluaran A Hari Ini',
            'tanggal' => $hariIni,
            'selesai' => false,
            'tipe' => 'pengeluaran',
            'nominal' => 25000,
            'kategori_id' => $katA->id,
            'user_id' => $userA->id,
        ]);

        $kegPemasukanA = Kegiatan::create([
            'judul' => 'Pemasukan A Hari Ini',
            'tanggal' => $hariIni,
            'selesai' => true,
            'tipe' => 'pemasukan',
            'nominal' => 100000,
            'kategori_id' => null,
            'user_id' => $userA->id,
        ]);

        $kegLamaB = Kegiatan::create([
            'judul' => 'Pengeluaran B Bulan Lalu',
            'tanggal' => $bulanLalu,
            'selesai' => true,
            'tipe' => 'pengeluaran',
            'nominal' => 40000,
            'kategori_id' => $katB->id,
            'user_id' => $userB->id,
        ]);

        Livewire::test(ManageKegiatans::class)
            ->set('tableRecordsPerPage', 'all')
            ->filterTable('tipe', 'pengeluaran')
            ->assertCanSeeTableRecords([$kegPengeluaranA, $kegLamaB])
            ->assertCanNotSeeTableRecords([$kegPemasukanA])
            ->resetTableFilters()
            ->filterTable('kategori_id', $katA->id)
            ->assertCanSeeTableRecords([$kegPengeluaranA])
            ->assertCanNotSeeTableRecords([$kegPemasukanA, $kegLamaB])
            ->resetTableFilters()
            ->filterTable('user_id', $userA->id)
            ->assertCanSeeTableRecords([$kegPengeluaranA, $kegPemasukanA])
            ->assertCanNotSeeTableRecords([$kegLamaB])
            ->resetTableFilters()
            ->filterTable('rentang_tanggal', [
                'dari' => $hariIni->copy()->subDay()->toDateString(),
                'sampai' => $hariIni->toDateString(),
            ])
            ->assertCanSeeTableRecords([$kegPengeluaranA, $kegPemasukanA])
            ->assertCanNotSeeTableRecords([$kegLamaB]);
    }

    public function test_bulk_nonaktifkan_kategori_dan_cari_email_pengguna(): void
    {
        $kat = Kategori::create(['nama' => 'SementaraUji', 'urutan' => 95, 'aktif' => true]);

        Livewire::test(ManageKategoris::class)
            ->callTableBulkAction('nonaktifkan', [$kat]);

        $this->assertFalse($kat->fresh()->aktif);

        $user = $this->buatPengguna('Cari Email', 'unik-email@tabungku.test');

        Livewire::test(ManagePenggunas::class)
            ->searchTable('unik-email@tabungku.test')
            ->assertCanSeeTableRecords([$user]);
    }

    public function test_bukti_url_dan_ekspor_csv_sesuai_filter_aktif(): void
    {
        config(['services.tabungku_api.url' => 'http://localhost:9000']);
        $user = $this->buatPengguna('Rina Ekspor', 'rina-ekspor@tabungku.test');
        $kat = Kategori::create(['nama' => 'KatEkspor', 'urutan' => 96, 'aktif' => true]);

        $kegCocok = Kegiatan::create([
            'judul' => 'Struk Kopi Ekspor Unik',
            'tanggal' => Carbon::today(),
            'selesai' => true,
            'tipe' => 'pengeluaran',
            'nominal' => 24000,
            'kategori_id' => $kat->id,
            'bukti' => 'uploads/contoh-struk.jpg',
            'user_id' => $user->id,
        ]);

        Kegiatan::create([
            'judul' => 'Pemasukan Tidak Ikut Ekspor',
            'tanggal' => Carbon::today(),
            'selesai' => false,
            'tipe' => 'pemasukan',
            'nominal' => 100000,
            'kategori_id' => null,
            'user_id' => $user->id,
        ]);

        $this->assertSame('http://localhost:9000/uploads/contoh-struk.jpg', $kegCocok->buktiUrl());

        Livewire::test(ManageKegiatans::class)
            ->filterTable('tipe', 'pengeluaran')
            ->searchTable('Struk Kopi Ekspor Unik')
            ->callAction('ekspor_csv')
            ->assertFileDownloaded();
    }

    public function test_pengumuman_resource_dan_status_tayang(): void
    {
        $this->get(PengumumanResource::getUrl('index'))->assertOk();

        $tayang = Pengumuman::create([
            'judul' => 'Pengumuman Tayang Uji',
            'isi' => 'Isi tayang hari ini',
            'penting' => true,
            'mulai_tayang' => Carbon::today()->subDay(),
            'selesai_tayang' => Carbon::today()->addDays(2),
            'aktif' => true,
        ]);
        $terjadwal = Pengumuman::create([
            'judul' => 'Pengumuman Terjadwal Uji',
            'isi' => 'Mulai minggu depan',
            'penting' => false,
            'mulai_tayang' => Carbon::today()->addDays(3),
            'selesai_tayang' => Carbon::today()->addDays(10),
            'aktif' => true,
        ]);
        $berakhir = Pengumuman::create([
            'judul' => 'Pengumuman Berakhir Uji',
            'isi' => 'Sudah lewat',
            'penting' => false,
            'mulai_tayang' => Carbon::today()->subDays(10),
            'selesai_tayang' => Carbon::today()->subDays(2),
            'aktif' => true,
        ]);

        $this->assertSame('Tayang', $tayang->statusTayang());
        $this->assertSame('Terjadwal', $terjadwal->statusTayang());
        $this->assertSame('Berakhir', $berakhir->statusTayang());

        Livewire::test(ManagePengumumans::class)
            ->set('tableRecordsPerPage', 'all')
            ->assertCanSeeTableRecords([$tayang, $terjadwal, $berakhir])
            ->assertSee('Tayang')
            ->assertSee('Terjadwal')
            ->assertSee('Berakhir');
    }

    private function buatPengguna(string $nama, string $email): Pengguna
    {
        $pengguna = new Pengguna();
        $pengguna->nama = $nama;
        $pengguna->email = $email;
        $pengguna->password_hash = 'hash-dummy';
        $pengguna->target_harian = 20000;
        $pengguna->aktif = true;
        $pengguna->save();

        return $pengguna;
    }
}
