<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('menus', function (Blueprint $table) {
            $table->string('characteristic')->nullable()->after('description');
            $table->string('spiciness')->default('Tidak Pedas')->after('price');
            $table->integer('max_slot')->default(10)->after('stock');
        });

        Schema::table('categories', function (Blueprint $table) {
            $table->integer('sort_order')->default(0)->after('name');
            $table->boolean('is_active')->default(true)->after('sort_order');
        });
    }

    public function down(): void
    {
        Schema::table('menus', function (Blueprint $table) {
            $table->dropColumn(['characteristic', 'spiciness', 'max_slot']);
        });

        Schema::table('categories', function (Blueprint $table) {
            $table->dropColumn(['sort_order', 'is_active']);
        });
    }
};
