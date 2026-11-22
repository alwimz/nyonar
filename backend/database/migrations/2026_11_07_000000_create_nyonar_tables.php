<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pengaturan', function (Blueprint $table) {
            $table->id();
            $table->string('kunci')->unique();
            $table->text('nilai')->nullable();
            $table->timestamps();
        });

        Schema::create('jenis_beras', function (Blueprint $table) {
            $table->id();
            $table->string('nama')->unique();
            $table->decimal('stok', 12, 2)->default(0);
            $table->unsignedBigInteger('harga')->default(0);
            $table->timestamps();
        });

        Schema::create('pinjaman', function (Blueprint $table) {
            $table->id();
            $table->string('nama');
            $table->unsignedBigInteger('jumlah');
            $table->string('status', 20)->default('aktif');
            $table->timestamps();
        });

        Schema::create('beras_belum_bayar', function (Blueprint $table) {
            $table->id();
            $table->foreignId('jenis_beras_id')->constrained('jenis_beras');
            $table->string('pemilik');
            $table->decimal('berat', 10, 2);
            $table->unsignedBigInteger('harga_per_kg');
            $table->unsignedBigInteger('total');
            $table->boolean('potong_pinjaman')->default(false);
            $table->timestamp('dibayar_at')->nullable();
            $table->timestamps();
        });

        Schema::create('beras_pinjaman', function (Blueprint $table) {
            $table->foreignId('beras_belum_bayar_id')->constrained('beras_belum_bayar')->cascadeOnDelete();
            $table->foreignId('pinjaman_id')->constrained('pinjaman')->cascadeOnDelete();
            $table->primary(['beras_belum_bayar_id', 'pinjaman_id']);
        });

        $now = now();
        DB::table('jenis_beras')->insert(collect(['Anyar / Panimor', 'Koning', 'Menir', 'Palotan', 'Panimberek'])
            ->map(fn ($n) => ['nama' => $n, 'created_at' => $now, 'updated_at' => $now])->all());
    }

    public function down(): void
    {
        Schema::dropIfExists('beras_pinjaman');
        Schema::dropIfExists('beras_belum_bayar');
        Schema::dropIfExists('pinjaman');
        Schema::dropIfExists('jenis_beras');
        Schema::dropIfExists('pengaturan');
    }
};

