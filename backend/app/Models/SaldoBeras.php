<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SaldoBeras extends Model
{
    protected $table = 'saldo_beras';

    protected $fillable = [
        'jenis_beras_id',
        'pemilik',
        'berat',
        'harga_satuan',
        'total',
    ];

    protected $casts = [
        'berat' => 'float',
        'harga_satuan' => 'integer',
        'total' => 'integer',
    ];

    public function jenisBeras(): BelongsTo
    {
        return $this->belongsTo(JenisBeras::class);
    }
}
