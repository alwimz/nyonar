<?php

namespace Tests\Feature;

use App\Models\JenisBeras;
use App\Models\Pengaturan;
use App\Models\Pinjaman;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class NyonarApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        Pengaturan::simpan('kode_unik', Hash::make('1234'));
        Pengaturan::simpan('saldo_asli', 50000000);
    }

    public function test_ringkasan_dan_saldo_asli(): void
    {
        $res = $this->getJson('/api/ringkasan');
        $res->assertOk()->assertJsonStructure(['saldo_keseluruhan', 'total_belum_bayar', 'total_pinjaman']);

        // Kode unik salah
        $this->postJson('/api/saldo-asli', ['kode_unik' => 'salah'])->assertStatus(422);

        // Kode unik benar
        $this->postJson('/api/saldo-asli', ['kode_unik' => '1234'])
            ->assertOk()
            ->assertJson(['saldo_asli' => 50000000]);
    }

    public function test_crud_jenis_beras(): void
    {
        $res = $this->postJson('/api/jenis-beras', [
            'nama' => 'Panimberek Super',
            'stok' => 120.5,
            'harga' => 12000,
        ]);
        $res->assertCreated();

        $this->getJson('/api/jenis-beras')->assertOk()->assertJsonFragment(['nama' => 'Panimberek Super']);
    }

    public function test_crud_saldo_dan_saldo_beras(): void
    {
        // Saldo kas gudang
        $this->postJson('/api/saldo', ['nama' => 'Kas Meja 1', 'nominal' => 10000000])
            ->assertCreated();
        $this->getJson('/api/saldo')->assertOk()->assertJsonFragment(['nama' => 'Kas Meja 1']);

        // Saldo Beras (tanpa status)
        $jb = JenisBeras::where('nama', 'Koning')->first();
        $this->postJson('/api/saldo-beras', [
            'jenis_beras_id' => $jb->id,
            'pemilik' => 'H Sadin',
            'berat' => 500,
            'harga_satuan' => 12000,
        ])->assertCreated()->assertJsonFragment(['total' => 6000000]);
    }

    public function test_alur_beras_belum_bayar_dan_potong_pinjaman(): void
    {
        $jb = JenisBeras::where('nama', 'Palotan')->first();
        $pinj = Pinjaman::create(['nama' => 'Fulan', 'jumlah' => 300000, 'status' => 'aktif']);

        // Input beras belum bayar + potong pinjaman
        $res = $this->postJson('/api/beras', [
            'jenis_beras_id' => $jb->id,
            'pemilik' => 'Fulan',
            'berat' => 36,
            'harga_per_kg' => 12000,
            'potong_pinjaman' => true,
            'pinjaman_ids' => [$pinj->id],
        ]);
        $res->assertCreated();
        $id = $res->json('id');

        // Bayar beras
        $this->postJson("/api/beras/{$id}/bayar")->assertNoContent();

        // Pinjaman otomatis jadi lunas
        $this->assertEquals('lunas', $pinj->fresh()->status);
    }
}
