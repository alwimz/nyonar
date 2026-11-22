<?php

namespace Database\Seeders;

use App\Models\BerasBelumBayar;
use App\Models\JenisBeras;
use App\Models\Pengaturan;
use App\Models\Pinjaman;
use App\Models\Saldo;
use App\Models\SaldoBeras;
use App\Models\SaldoTambahan;
use App\Models\TransaksiKasir;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $now = now();

        // 1. Pengaturan (Kode Unik 1234)
        Pengaturan::simpan('kode_unik', Hash::make('1234'));
        Pengaturan::simpan('kode_unik_plain', '1234');
        Pengaturan::simpan('saldo_asli', 224461868);

        // 2. Master Jenis Beras (Semua stok positif, tidak ada minus)
        $berasData = [
            ['nama' => 'Anyar / Panimor', 'stok' => 12574, 'harga' => 13300],
            ['nama' => 'Koning', 'stok' => 184.5, 'harga' => 10000],
            ['nama' => 'Menir', 'stok' => 350, 'harga' => 10000],
            ['nama' => 'Palotan', 'stok' => 450, 'harga' => 16000],
            ['nama' => 'Panimberek', 'stok' => 1049.5, 'harga' => 12000],
        ];

        foreach ($berasData as $b) {
            JenisBeras::updateOrCreate(['nama' => $b['nama']], $b);
        }

        $anyar = JenisBeras::where('nama', 'Anyar / Panimor')->first();
        $koning = JenisBeras::where('nama', 'Koning')->first();
        $palotan = JenisBeras::where('nama', 'Palotan')->first();
        $panimberek = JenisBeras::where('nama', 'Panimberek')->first();

        // 3. Saldo Kas di Gudang (Sesuai foto asli klien)
        DB::table('saldo')->truncate();
        Saldo::create(['nama' => 'Sementara', 'nominal' => 100000000]);
        Saldo::create(['nama' => 'Kas Operasional Gudang', 'nominal' => 124461868]);

        // 4. Saldo Tambahan (Sesuai foto asli klien)
        DB::table('saldo_tambahan')->truncate();
        SaldoTambahan::create(['keterangan' => 'Ari Tg 3', 'nominal' => 30, 'status' => 'aktif']);
        SaldoTambahan::create(['keterangan' => 'H Hamide Tgl 5', 'nominal' => 50, 'status' => 'aktif']);
        SaldoTambahan::create(['keterangan' => 'Ari Tgl 15', 'nominal' => 40000, 'status' => 'aktif']);
        SaldoTambahan::create(['keterangan' => 'H Latep', 'nominal' => 13000, 'status' => 'aktif']);
        SaldoTambahan::create(['keterangan' => 'H Hamide', 'nominal' => 25000, 'status' => 'aktif']);
        SaldoTambahan::create(['keterangan' => 'Saldo Tambahan Bos', 'nominal' => 30230000, 'status' => 'aktif']);

        // 5. Pinjaman (Aktif dan Lunas, pinjaman lama diletakkan di waktu lampau agar berada paling bawah)
        DB::table('pinjaman')->truncate();
        // Pinjaman Aktif Terbaru
        $pinjHrus = Pinjaman::create(['nama' => 'H Rus', 'jumlah' => 300000, 'status' => 'aktif', 'created_at' => now()->subHours(2)]);
        $pinjMunawar = Pinjaman::create(['nama' => 'H Munawar', 'jumlah' => 2000000, 'status' => 'aktif', 'created_at' => now()->subHours(5)]);
        $pinjMisnawar = Pinjaman::create(['nama' => 'Misnawar', 'jumlah' => 50000, 'status' => 'aktif', 'created_at' => now()->subDays(1)]);
        $pinjAlekna = Pinjaman::create(['nama' => 'Alekna Ida Kolor', 'jumlah' => 1000000, 'status' => 'aktif', 'created_at' => now()->subDays(2)]);
        $pinjHasan = Pinjaman::create(['nama' => 'Hasan', 'jumlah' => 300000, 'status' => 'aktif', 'created_at' => now()->subDays(3)]);
        $pinjMar = Pinjaman::create(['nama' => 'Mar Braji', 'jumlah' => 300000, 'status' => 'aktif', 'created_at' => now()->subDays(4)]);
        $pinjSale = Pinjaman::create(['nama' => 'Sale Ra', 'jumlah' => 350000, 'status' => 'aktif', 'created_at' => now()->subDays(5)]);

        // Pinjaman yang sudah lama belum bayar (tetap aktif, tetapi tanggal lama sehingga posisinya paling bawah di daftar)
        $pinjWiwi = Pinjaman::create(['nama' => 'Wiwi Sandar', 'jumlah' => 500000, 'status' => 'aktif', 'created_at' => now()->subMonths(3)]);
        $pinjDani = Pinjaman::create(['nama' => 'Dani', 'jumlah' => 500000, 'status' => 'aktif', 'created_at' => now()->subMonths(4)]);
        $pinjImama = Pinjaman::create(['nama' => 'Imama', 'jumlah' => 300000, 'status' => 'aktif', 'created_at' => now()->subMonths(5)]);

        // Pinjaman yang sudah Lunas
        Pinjaman::create(['nama' => 'Pak Usman', 'jumlah' => 500000, 'status' => 'lunas', 'created_at' => now()->subDays(10)]);
        Pinjaman::create(['nama' => 'Bu Fatimah', 'jumlah' => 1500000, 'status' => 'lunas', 'created_at' => now()->subDays(11)]);
        Pinjaman::create(['nama' => 'Samsul Arifin', 'jumlah' => 350000, 'status' => 'lunas', 'created_at' => now()->subDays(12)]);

        // 6. Saldo Beras di Gudang (Sesuai foto asli klien - TANPA status)
        DB::table('saldo_beras')->truncate();
        SaldoBeras::create([
            'jenis_beras_id' => $panimberek->id,
            'pemilik' => 'H Sadin',
            'berat' => 500,
            'harga_satuan' => 12000,
            'total' => 6000000,
        ]);
        SaldoBeras::create([
            'jenis_beras_id' => $panimberek->id,
            'pemilik' => 'Hana',
            'berat' => 1165.5,
            'harga_satuan' => 12000,
            'total' => 13986000,
        ]);

        // 7. Beras Belum Terbayar (Sesuai foto dashboard asli klien)
        DB::table('beras_pinjaman')->truncate();
        DB::table('beras_belum_bayar')->truncate();

        // Data 1: Fulan (PUNYA PINJAMAN -> BLOK MERAH!)
        $b1 = BerasBelumBayar::create([
            'jenis_beras_id' => $panimberek->id,
            'pemilik' => 'Fulan',
            'berat' => 36,
            'harga_per_kg' => 12000,
            'total' => 432000,
            'potong_pinjaman' => true,
        ]);
        $b1->pinjaman()->sync([$pinjImama->id]);

        // Data 2: Andi (Biasa / Normal)
        BerasBelumBayar::create([
            'jenis_beras_id' => $koning->id,
            'pemilik' => 'Andi',
            'berat' => 300,
            'harga_per_kg' => 10000,
            'total' => 3000000,
            'potong_pinjaman' => false,
        ]);

        // Data 3: Nabila (Biasa / Normal)
        BerasBelumBayar::create([
            'jenis_beras_id' => $anyar->id,
            'pemilik' => 'Nabila',
            'berat' => 122.5,
            'harga_per_kg' => 13300,
            'total' => 1629250,
            'potong_pinjaman' => false,
        ]);

        // Data 4 & 5: Riwayat Lunas (History)
        BerasBelumBayar::create([
            'jenis_beras_id' => $anyar->id,
            'pemilik' => 'Rudi',
            'berat' => 66,
            'harga_per_kg' => 13400,
            'total' => 884400,
            'potong_pinjaman' => false,
            'dibayar_at' => $now->copy()->subDays(1),
        ]);
        BerasBelumBayar::create([
            'jenis_beras_id' => $anyar->id,
            'pemilik' => 'Agus',
            'berat' => 70,
            'harga_per_kg' => 13400,
            'total' => 938000,
            'potong_pinjaman' => false,
            'dibayar_at' => $now->copy()->subDays(2),
        ]);

        // 8. Kasir (Jual & Beli Beras)
        DB::table('transaksi_kasir')->truncate();
        TransaksiKasir::create([
            'tipe' => 'jual',
            'jenis_beras_id' => $anyar->id,
            'nama_pihak' => 'Toko Barokah Beras',
            'berat' => 150,
            'harga_per_kg' => 13500,
            'total' => 2025000,
            'catatan' => 'Penjualan tunai',
        ]);
        TransaksiKasir::create([
            'tipe' => 'beli',
            'jenis_beras_id' => $panimberek->id,
            'nama_pihak' => 'Pak Haji Sanusi',
            'berat' => 200,
            'harga_per_kg' => 12000,
            'total' => 2400000,
            'catatan' => 'Beli beras panen baru',
        ]);
    }
}
