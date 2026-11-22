<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Pinjaman extends Model
{
    protected $table = 'pinjaman';

    protected $fillable = ['nama', 'jumlah', 'status'];

    protected $casts = ['jumlah' => 'integer'];
}

