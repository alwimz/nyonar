<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class JenisBeras extends Model
{
    protected $table = 'jenis_beras';

    protected $fillable = ['nama', 'stok', 'harga'];

    protected $casts = ['stok' => 'float', 'harga' => 'integer'];

    public function beras(): HasMany
    {
        return $this->hasMany(BerasBelumBayar::class);
    }
}
