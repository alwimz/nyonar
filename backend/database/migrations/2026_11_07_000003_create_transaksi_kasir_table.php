<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('transaksi_kasir', function (Blueprint $table) {
            $table->id();
            $table->enum('tipe', ['beli', 'jual']); // beli = beras masuk (kas keluar), jual = beras keluar (kas masuk)
            $table->foreignId('jenis_beras_id')->constrained('jenis_beras')->cascadeOnDelete();
            $table->string('nama_pihak'); // nama pembeli / penjual
            $table->decimal('berat', 10, 2)->default(0);
            $table->unsignedBigInteger('harga_per_kg')->default(0);
            $table->unsignedBigInteger('total')->default(0);
            $table->text('catatan')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('transaksi_kasir');
    }
};

