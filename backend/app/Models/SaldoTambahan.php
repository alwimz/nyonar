<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SaldoTambahan extends Model
{
    protected $table = 'saldo_tambahan';

    protected $fillable = ['keterangan', 'nominal', 'status'];

    protected $casts = ['nominal' => 'integer'];
}
