<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Saldo extends Model
{
    protected $table = 'saldo';

    protected $fillable = ['nama', 'nominal'];

    protected $casts = ['nominal' => 'integer'];
}
