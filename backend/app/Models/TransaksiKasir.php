<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TransaksiKasir extends Model
{
    protected $table = 'transaksi_kasir';

    protected $fillable = [
        'tipe',
        'jenis_beras_id',
        'nama_pihak',
        'berat',
        'harga_per_kg',
        'total',
        'catatan',
    ];

    protected $casts = [
        'berat' => 'float',
        'harga_per_kg' => 'integer',
        'total' => 'integer',
    ];

    public function jenisBeras(): BelongsTo
    {
        return $this->belongsTo(JenisBeras::class);
    }
}

