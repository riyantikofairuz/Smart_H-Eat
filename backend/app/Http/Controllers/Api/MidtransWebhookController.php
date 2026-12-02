<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\Payment\PaymentOrchestratorService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MidtransWebhookController extends Controller
{
    public function __construct(
        private readonly PaymentOrchestratorService $orchestrator,
    ) {}

    public function handle(Request $request): JsonResponse
    {
        $order = $this->orchestrator->handleWebhook($request->all());

        return response()->json([
            'success' => true,
            'message' => 'Notifikasi webhook berhasil diproses.',
            'data' => [
                'order_code' => $order->order_code,
                'status' => $order->status,
            ],
        ]);
    }
}
