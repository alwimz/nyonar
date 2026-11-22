<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('saldo', function (Blueprint $table) {
            $table->id();
            $table->string('nama');
            $table->unsignedBigInteger('nominal')->default(0);
            $table->timestamps();
        });

        Schema::create('saldo_beras', function (Blueprint $table) {
            $table->id();
            $table->foreignId('jenis_beras_id')->constrained('jenis_beras')->cascadeOnDelete();
            $table->string('pemilik');
            $table->decimal('berat', 10, 2)->default(0);
            $table->unsignedBigInteger('harga_satuan')->default(0);
            $table->unsignedBigInteger('total')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('saldo_beras');
        Schema::dropIfExists('saldo');
    }
};
