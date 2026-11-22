<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class BerasBelumBayar extends Model
{
    protected $table = 'beras_belum_bayar';

    protected $fillable = ['jenis_beras_id', 'pemilik', 'berat', 'harga_per_kg', 'total', 'potong_pinjaman', 'dibayar_at'];

    protected $casts = [
        'berat' => 'float',
        'harga_per_kg' => 'integer',
        'total' => 'integer',
        'potong_pinjaman' => 'boolean',
        'dibayar_at' => 'datetime',
    ];

    public function jenisBeras(): BelongsTo
    {
        return $this->belongsTo(JenisBeras::class);
    }

    public function pinjaman(): BelongsToMany
    {
        return $this->belongsToMany(Pinjaman::class, 'beras_pinjaman');
    }

    public function totalPotongan(): int
    {
        return $this->potong_pinjaman ? (int) $this->pinjaman->where('status', 'aktif')->sum('jumlah') : 0;
    }
}

