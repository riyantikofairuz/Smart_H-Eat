<?php

namespace App\Console\Commands;

use App\Services\Payment\PaymentOrchestratorService;
use Illuminate\Console\Command;

class ExpireOverdueOrders extends Command
{
    protected $signature = 'orders:expire-overdue';

    protected $description = 'Membatalkan otomatis pesanan yang melewati batas waktu bayar dan mengembalikan stok';

    public function handle(PaymentOrchestratorService $orchestrator): int
    {
        $count = $orchestrator->expireOverdueOrders();

        $this->info("Pesanan kedaluwarsa yang diproses: {$count}");

        return self::SUCCESS;
    }
}
