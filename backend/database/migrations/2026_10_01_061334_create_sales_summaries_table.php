<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sales_summaries', function (Blueprint $table) {
            $table->id();
            $table->foreignId('menu_id')->nullable()->constrained('menus')->nullOnDelete();
            $table->date('summary_date');
            $table->integer('qty_sold');
            $table->integer('revenue');
            $table->integer('order_count');
            $table->timestamps();

            $table->unique(['menu_id', 'summary_date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sales_summaries');
    }
};
