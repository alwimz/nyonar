<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BerasBelumBayar;
use App\Models\JenisBeras;
use App\Models\Pengaturan;
use App\Models\Pinjaman;
use App\Models\Saldo;
use App\Models\SaldoBeras;
use App\Models\SaldoTambahan;
use App\Models\TransaksiKasir;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class NyonarController extends Controller
{
    /** Saldo asli = Saldo Kas + Saldo Tambahan.
     * Saldo keseluruhan = Saldo Asli + Pinjaman (Piutang) - Beras Belum Terbayar (Utang).
     */
    public function ringkasan()
    {
        $belumBayar = (int) BerasBelumBayar::whereNull('dibayar_at')->sum('total');
        $pinjaman = (int) Pinjaman::whereIn('status', ['aktif', 'lama'])->sum('jumlah');
        
        $totalSaldoKas = (int) Saldo::sum('nominal');
        $totalSaldoTambahan = (int) SaldoTambahan::where('status', 'aktif')->sum('nominal');
        $totalSaldoBerasStok = (float) SaldoBeras::sum('berat');
        $totalSaldoBerasNominal = (int) SaldoBeras::sum('total');
        $nilaiStokBeras = (int) JenisBeras::all()->sum(function ($b) {
            if (!empty($b->is_kemasan) && $b->harga_kemasan > 0 && $b->stok_kemasan > 0) {
                return $b->stok_kemasan * $b->harga_kemasan;
            }
            return $b->stok * $b->harga;
        });

        // Rumus Saldo Asli :
        // (Total Pinjaman + Total Saldo + Total Stok Beras) - (Total Beras Belum Terbayar + Total Saldo Beras + Total Saldo Tambahan)
        $saldoAsli = ($pinjaman + $totalSaldoKas + $nilaiStokBeras) - 
            ($belumBayar + $totalSaldoBerasNominal + $totalSaldoTambahan);

        // Rumus Saldo Keseluruhan :
        // (Total Pinjaman + Total Saldo Beras + Total Saldo Tambahan + Total Saldo) - (Total Beras Belum Terbayar)
        $saldoKeseluruhan = ($pinjaman + $totalSaldoBerasNominal + $totalSaldoTambahan + $totalSaldoKas) - 
            $belumBayar;

        return [
            'saldo_asli' => $saldoAsli,
            'saldo_keseluruhan' => $saldoKeseluruhan,
            'total_belum_bayar' => $belumBayar,
            'total_pinjaman' => $pinjaman,
            'total_saldo' => $totalSaldoKas,
            'total_saldo_tambahan' => $totalSaldoTambahan,
            'total_saldo_beras_stok' => $totalSaldoBerasStok,
            'total_saldo_beras_nominal' => $totalSaldoBerasNominal,
            'total_nilai_stok_beras' => $nilaiStokBeras,
        ];
    }

    public function saldoAsli(Request $request)
    {
        $data = $request->validate(['kode_unik' => 'required|string']);
        $hash = Pengaturan::ambil('kode_unik');

        abort_unless($hash && Hash::check($data['kode_unik'], $hash), 422, 'Kode unik salah');

        $r = $this->ringkasan();
        return ['saldo_asli' => $r['saldo_asli']];
    }

    public function ambilKodeUnik()
    {
        return ['kode_saat_ini' => Pengaturan::ambil('kode_unik_plain', '1234')];
    }

    public function ubahKodeUnik(Request $request)
    {
        $data = $request->validate([
            'kode_lama' => 'required|string',
            'kode_baru' => 'required|string|min:4',
        ]);

        $hash = Pengaturan::ambil('kode_unik');
        abort_unless($hash && Hash::check($data['kode_lama'], $hash), 422, 'Kode unik lama salah');

        Pengaturan::simpan('kode_unik', Hash::make($data['kode_baru']));
        Pengaturan::simpan('kode_unik_plain', $data['kode_baru']);

        return response()->json(['message' => 'Kode unik berhasil diubah']);
    }

    // --- SALDO KAS GUDANG ---
    public function saldo(Request $request)
    {
        return Saldo::query()
            ->when($request->q, fn ($q, $s) => $q->where('nama', 'like', "%{$s}%"))
            ->latest()->get();
    }

    public function simpanSaldo(Request $request)
    {
        $data = $request->validate([
            'nama' => 'required|string|max:255',
            'nominal' => 'required|integer|min:0',
        ]);

        return response()->json(Saldo::create($data), 201);
    }

    public function ubahSaldoItem(Request $request, Saldo $saldo)
    {
        $data = $request->validate([
            'nama' => 'required|string|max:255',
            'nominal' => 'required|integer|min:0',
        ]);

        $saldo->update($data);
        return response()->json($saldo);
    }

    public function hapusSaldoItem(Saldo $saldo)
    {
        $saldo->delete();
        return response()->noContent();
    }

    // --- SALDO TAMBAHAN ---
    public function saldoTambahan(Request $request)
    {
        return SaldoTambahan::query()
            ->when($request->q, fn ($q, $s) => $q->where('keterangan', 'like', "%{$s}%"))
            ->when($request->status, fn ($q, $s) => $q->where('status', $s))
            ->latest()->get();
    }

    public function simpanSaldoTambahan(Request $request)
    {
        $data = $request->validate([
            'keterangan' => 'required|string|max:255',
            'nominal' => 'required|integer|min:0',
        ]);

        return response()->json(SaldoTambahan::create($data), 201);
    }

    public function ubahSaldoTambahan(Request $request, SaldoTambahan $saldoTambahan)
    {
        $data = $request->validate([
            'keterangan' => 'required|string|max:255',
            'nominal' => 'required|integer|min:0',
        ]);

        $saldoTambahan->update($data);
        return response()->json($saldoTambahan);
    }

    public function hapusSaldoTambahan(SaldoTambahan $saldoTambahan)
    {
        $saldoTambahan->delete();
        return response()->noContent();
    }

    // --- KASIR (JUAL & BELI BERAS DENGAN SINKRONISASI STOK DAN SALDO OTOMATIS) ---
    public function kasir(Request $request)
    {
        return TransaksiKasir::with('jenisBeras')
            ->when($request->tipe, fn ($q, $t) => $q->where('tipe', $t))
            ->when($request->q, function ($q, $s) {
                $q->where('nama_pihak', 'like', "%{$s}%")
                  ->orWhereHas('jenisBeras', fn ($jb) => $jb->where('nama', 'like', "%{$s}%"));
            })
            ->latest()->get();
    }

    public function simpanKasir(Request $request)
    {
        $data = $request->validate([
            'tipe' => 'required|in:beli,jual',
            'jenis_beras_id' => 'required|exists:jenis_beras,id',
            'nama_pihak' => 'required|string|max:255',
            'berat' => 'required|numeric|min:0.01',
            'harga_per_kg' => 'required|integer|min:0',
            'catatan' => 'nullable|string',
        ]);

        return DB::transaction(function () use ($data) {
            $total = (int) round($data['berat'] * $data['harga_per_kg']);
            $trx = TransaksiKasir::create($data + ['total' => $total]);

            // 1. Sinkronisasi Stok Beras
            $beras = JenisBeras::findOrFail($data['jenis_beras_id']);
            if ($data['tipe'] === 'beli') {
                // Klien beli dari orang -> Stok beras bertambah
                $beras->increment('stok', $data['berat']);
            } else {
                // Klien jual ke orang lain -> Stok beras berkurang
                $beras->decrement('stok', $data['berat']);
            }

            // 2. Sinkronisasi Saldo Kas Gudang Otomatis
            $saldoUtama = Saldo::first();
            if ($data['tipe'] === 'beli') {
                // Beli -> Kas keluar (- total)
                if ($saldoUtama) {
                    $saldoUtama->decrement('nominal', min($saldoUtama->nominal, $total));
                } else {
                    $cur = (int) Pengaturan::ambil('saldo_asli', 0);
                    Pengaturan::simpan('saldo_asli', max(0, $cur - $total));
                }
            } else {
                // Jual -> Kas masuk (+ total)
                if ($saldoUtama) {
                    $saldoUtama->increment('nominal', $total);
                } else {
                    $cur = (int) Pengaturan::ambil('saldo_asli', 0);
                    Pengaturan::simpan('saldo_asli', $cur + $total);
                }
            }

            return response()->json($trx->load('jenisBeras'), 201);
        });
    }

    public function hapusKasir(TransaksiKasir $transaksiKasir)
    {
        DB::transaction(function () use ($transaksiKasir) {
            // Revert stok
            $beras = JenisBeras::find($transaksiKasir->jenis_beras_id);
            if ($beras) {
                if ($transaksiKasir->tipe === 'beli') {
                    $beras->decrement('stok', $transaksiKasir->berat);
                } else {
                    $beras->increment('stok', $transaksiKasir->berat);
                }
            }

            // Revert saldo
            $saldoUtama = Saldo::first();
            if ($transaksiKasir->tipe === 'beli') {
                if ($saldoUtama) $saldoUtama->increment('nominal', $transaksiKasir->total);
            } else {
                if ($saldoUtama) $saldoUtama->decrement('nominal', $transaksiKasir->total);
            }

            $transaksiKasir->delete();
        });

        return response()->noContent();
    }

    // --- SALDO BERAS GUDANG (TANPA STATUS SESUAI REQUEST) ---
    public function saldoBeras(Request $request)
    {
        return SaldoBeras::with('jenisBeras')
            ->when($request->q, function ($q, $s) {
                $q->where('pemilik', 'like', "%{$s}%")
                  ->orWhereHas('jenisBeras', fn ($jb) => $jb->where('nama', 'like', "%{$s}%"));
            })
            ->latest()->get();
    }

    public function simpanSaldoBeras(Request $request)
    {
        $data = $request->validate([
            'jenis_beras_id' => 'required|exists:jenis_beras,id',
            'pemilik' => 'required|string|max:255',
            'berat' => 'required|numeric|min:0.01',
            'harga_satuan' => 'required|integer|min:0',
        ]);

        $total = (int) round($data['berat'] * $data['harga_satuan']);
        $item = SaldoBeras::create($data + ['total' => $total]);

        return response()->json($item->load('jenisBeras'), 201);
    }

    public function ubahSaldoBeras(Request $request, SaldoBeras $saldoBeras)
    {
        $data = $request->validate([
            'jenis_beras_id' => 'required|exists:jenis_beras,id',
            'pemilik' => 'required|string|max:255',
            'berat' => 'required|numeric|min:0.01',
            'harga_satuan' => 'required|integer|min:0',
        ]);

        $total = (int) round($data['berat'] * $data['harga_satuan']);
        $saldoBeras->update($data + ['total' => $total]);

        return response()->json($saldoBeras->load('jenisBeras'));
    }

    public function hapusSaldoBeras(SaldoBeras $saldoBeras)
    {
        $saldoBeras->delete();
        return response()->noContent();
    }

    // --- DATA MASTER BERAS ---
    public function jenisBeras()
    {
        return JenisBeras::withCount(['beras' => fn ($q) => $q->whereNull('dibayar_at')])->orderBy('nama')->get();
    }

    public function simpanJenisBeras(Request $request)
    {
        $data = $request->validate([
            'nama' => 'required|string|max:100|unique:jenis_beras,nama',
            'stok' => 'numeric|min:0',
            'harga' => 'integer|min:0',
        ]);

        return response()->json(JenisBeras::create($data), 201);
    }

    public function ubahJenisBeras(Request $request, JenisBeras $jenisBeras)
    {
        $data = $request->validate([
            'nama' => 'required|string|max:100|unique:jenis_beras,nama,'.$jenisBeras->id,
            'stok' => 'numeric|min:0',
            'harga' => 'integer|min:0',
        ]);

        $jenisBeras->update($data);
        return $jenisBeras;
    }

    public function hapusJenisBeras(JenisBeras $jenisBeras)
    {
        abort_if($jenisBeras->beras()->whereNull('dibayar_at')->exists(), 422, 'Jenis beras masih dipakai di data beras belum dibayar');
        $jenisBeras->delete();

        return response()->noContent();
    }

    // --- PINJAMAN ---
    public function pinjaman(Request $request)
    {
        return Pinjaman::query()
            ->when($request->q, fn ($q, $s) => $q->where('nama', 'like', "%{$s}%"))
            ->when($request->status, function ($q, $s) {
                if ($s === 'belum_lunas') {
                    $q->whereIn('status', ['aktif', 'lama']);
                } else {
                    $q->where('status', $s);
                }
            })
            ->latest()->get();
    }

    public function simpanPinjaman(Request $request)
    {
        $data = $request->validate([
            'nama' => 'required|string|max:255',
            'jumlah' => 'required|integer|min:1',
            'status' => 'nullable|string|in:aktif,lama,lunas',
        ]);

        $p = Pinjaman::create($data);
        return response()->json($p, 201);
    }

    public function ubahPinjaman(Request $request, Pinjaman $pinjaman)
    {
        $data = $request->validate([
            'nama' => 'sometimes|required|string|max:255',
            'jumlah' => 'sometimes|required|integer|min:1',
            'status' => 'sometimes|required|string|in:aktif,lama,lunas',
        ]);

        $pinjaman->update($data);
        return response()->json($pinjaman);
    }

    public function hapusPinjaman(Pinjaman $pinjaman)
    {
        $pinjaman->delete();
        return response()->noContent();
    }

    // --- BERAS BELUM BAYAR & RIWAYAT ---
    public function beras(Request $request)
    {
        return BerasBelumBayar::with(['jenisBeras', 'pinjaman'])
            ->whereNull('dibayar_at')
            ->when($request->q, fn ($q, $s) => $q->where('pemilik', 'like', "%{$s}%"))
            ->latest()->get();
    }

    public function history(Request $request)
    {
        return BerasBelumBayar::with(['jenisBeras', 'pinjaman'])
            ->whereNotNull('dibayar_at')
            ->when($request->q, fn ($q, $s) => $q->where('pemilik', 'like', "%{$s}%"))
            ->latest('dibayar_at')->get();
    }

    public function simpanBeras(Request $request)
    {
        $data = $request->validate([
            'jenis_beras_id' => 'required|exists:jenis_beras,id',
            'pemilik' => 'required|string|max:255',
            'berat' => 'required|numeric|min:0.01',
            'harga_per_kg' => 'required|integer|min:1',
            'potong_pinjaman' => 'boolean',
            'pinjaman_ids' => 'array',
            'pinjaman_ids.*' => 'exists:pinjaman,id',
        ]);

        $beras = DB::transaction(function () use ($data) {
            $total = (int) round($data['berat'] * $data['harga_per_kg']);
            $b = BerasBelumBayar::create($data + ['total' => $total]);
            $b->pinjaman()->sync($data['pinjaman_ids'] ?? []);

            // Realtime update stok beras di gudang (bertambah saat beras masuk)
            JenisBeras::where('id', $data['jenis_beras_id'])->increment('stok', $data['berat']);

            return $b;
        });

        return response()->json($beras->load(['jenisBeras', 'pinjaman']), 201);
    }

    public function editBerasDetail(Request $request, BerasBelumBayar $beras)
    {
        $data = $request->validate([
            'jenis_beras_id' => 'required|exists:jenis_beras,id',
            'pemilik' => 'required|string|max:255',
            'berat' => 'required|numeric|min:0.01',
            'harga_per_kg' => 'required|integer|min:1',
        ]);

        DB::transaction(function () use ($beras, $data) {
            // Revert stok lama
            JenisBeras::where('id', $beras->jenis_beras_id)->decrement('stok', $beras->berat);
            // Tambahkan stok baru
            JenisBeras::where('id', $data['jenis_beras_id'])->increment('stok', $data['berat']);

            $total = (int) round($data['berat'] * $data['harga_per_kg']);
            $beras->update($data + ['total' => $total]);
        });

        return response()->json($beras->load(['jenisBeras', 'pinjaman']));
    }

    public function ubahBeras(Request $request, BerasBelumBayar $beras)
    {
        $data = $request->validate([
            'potong_pinjaman' => 'required|boolean',
            'pinjaman_ids' => 'sometimes|array',
            'pinjaman_ids.*' => 'exists:pinjaman,id',
        ]);

        DB::transaction(function () use ($beras, $data) {
            $beras->update(['potong_pinjaman' => $data['potong_pinjaman']]);
            if (array_key_exists('pinjaman_ids', $data)) {
                $beras->pinjaman()->sync($data['pinjaman_ids']);
            }
        });

        return $beras->load(['jenisBeras', 'pinjaman']);
    }

    public function bayarBeras(BerasBelumBayar $beras)
    {
        abort_if($beras->dibayar_at, 422, 'Sudah dibayar');

        DB::transaction(function () use ($beras) {
            $beras->load('pinjaman');
            if ($beras->potong_pinjaman) {
                $beras->pinjaman()->whereIn('status', ['aktif', 'lama'])->update(['status' => 'lunas']);
            }
            $beras->update(['dibayar_at' => now()]);
        });

        return response()->noContent();
    }

    public function hapusBeras(BerasBelumBayar $beras)
    {
        DB::transaction(function () use ($beras) {
            // Revert stok beras di gudang saat data dihapus
            JenisBeras::where('id', $beras->jenis_beras_id)->decrement('stok', $beras->berat);
            $beras->delete();
        });

        return response()->noContent();
    }
}
