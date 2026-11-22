<?php

use App\Models\Pengaturan;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Hash;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('nyonar:setup {kode_unik} {saldo_asli=0}', function (string $kode_unik, int $saldo_asli) {
    Pengaturan::simpan('kode_unik', Hash::make($kode_unik));
    Pengaturan::simpan('kode_unik_plain', $kode_unik);
    Pengaturan::simpan('saldo_asli', $saldo_asli);
    $this->info('Kode unik & saldo asli disimpan.');
})->purpose('Atur kode unik dan saldo asli NYONAR');
