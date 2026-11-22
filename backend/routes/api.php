<?php

use App\Http\Controllers\Api\NyonarController as C;
use Illuminate\Support\Facades\Route;

// Ringkasan & Saldo Asli
Route::get('ringkasan', [C::class, 'ringkasan']);
Route::post('saldo-asli', [C::class, 'saldoAsli'])->middleware('throttle:5,1');
Route::get('kode-unik', [C::class, 'ambilKodeUnik']);
Route::post('ubah-kode-unik', [C::class, 'ubahKodeUnik']);

// Saldo (Kas / Uang di Gudang)
Route::get('saldo', [C::class, 'saldo']);
Route::post('saldo', [C::class, 'simpanSaldo']);
Route::put('saldo/{saldo}', [C::class, 'ubahSaldoItem']);
Route::delete('saldo/{saldo}', [C::class, 'hapusSaldoItem']);

// Saldo Tambahan
Route::get('saldo-tambahan', [C::class, 'saldoTambahan']);
Route::post('saldo-tambahan', [C::class, 'simpanSaldoTambahan']);
Route::put('saldo-tambahan/{saldoTambahan}', [C::class, 'ubahSaldoTambahan']);
Route::delete('saldo-tambahan/{saldoTambahan}', [C::class, 'hapusSaldoTambahan']);

// Kasir (Jual & Beli Beras Terhubung Otomatis)
Route::get('kasir', [C::class, 'kasir']);
Route::post('kasir', [C::class, 'simpanKasir']);
Route::delete('kasir/{transaksiKasir}', [C::class, 'hapusKasir']);

// Saldo Beras (Beras di Gudang)
Route::get('saldo-beras', [C::class, 'saldoBeras']);
Route::post('saldo-beras', [C::class, 'simpanSaldoBeras']);
Route::put('saldo-beras/{saldoBeras}', [C::class, 'ubahSaldoBeras']);
Route::delete('saldo-beras/{saldoBeras}', [C::class, 'hapusSaldoBeras']);

// Master Jenis Beras
Route::get('jenis-beras', [C::class, 'jenisBeras']);
Route::post('jenis-beras', [C::class, 'simpanJenisBeras']);
Route::put('jenis-beras/{jenisBeras}', [C::class, 'ubahJenisBeras']);
Route::delete('jenis-beras/{jenisBeras}', [C::class, 'hapusJenisBeras']);

// Pinjaman
Route::get('pinjaman', [C::class, 'pinjaman']);
Route::post('pinjaman', [C::class, 'simpanPinjaman']);
Route::put('pinjaman/{pinjaman}', [C::class, 'ubahPinjaman']);
Route::delete('pinjaman/{pinjaman}', [C::class, 'hapusPinjaman']);

// Beras Belum Bayar & Riwayat
Route::get('beras', [C::class, 'beras']);
Route::get('history', [C::class, 'history']);
Route::post('beras', [C::class, 'simpanBeras']);
Route::put('beras/{beras}', [C::class, 'editBerasDetail']);
Route::patch('beras/{beras}', [C::class, 'ubahBeras']);
Route::post('beras/{beras}/bayar', [C::class, 'bayarBeras']);
Route::delete('beras/{beras}', [C::class, 'hapusBeras']);
