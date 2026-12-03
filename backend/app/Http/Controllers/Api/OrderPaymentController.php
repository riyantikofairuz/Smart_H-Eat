<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Services\Payment\PaymentOrchestratorService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class OrderPaymentController extends Controller
{
    public function __construct(
        private readonly PaymentOrchestratorService $orchestrator,
    ) {}

    public function checkout(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'items' => ['required', 'array', 'min:1'],
            'items.*.menu_id' => ['required', 'integer', 'min:1'],
            'items.*.qty' => ['required', 'integer', 'min:1'],
            'items.*.variation_option_ids' => ['sometimes', 'array'],
            'items.*.variation_option_ids.*' => ['integer', 'min:1'],
        ]);

        $order = $this->orchestrator->checkout($validated['items']);

        return response()->json([
            'success' => true,
            'message' => 'Pesanan dan kode QRIS berhasil dibuat.',
            'data' => $this->formatOrder($order),
        ], 201);
    }

    public function status(Request $request, string $orderCode): JsonResponse
    {
        $sync = $request->boolean('sync', false);
        $order = $this->orchestrator->getOrderStatus($orderCode, $sync);

        return response()->json([
            'success' => true,
            'data' => $this->formatOrder($order),
        ]);
    }

    public function cancel(string $orderCode): JsonResponse
    {
        $order = $this->orchestrator->cancelOrderByCustomer($orderCode);

        return response()->json([
            'success' => true,
            'message' => 'Pesanan berhasil dibatalkan dan stok telah dikembalikan.',
            'data' => $this->formatOrder($order),
        ]);
    }

    private function formatOrder(Order $order): array
    {
        $remainingSeconds = 0;
        if ($order->status === 'pending' && $order->expired_at) {
            $remainingSeconds = max(0, (int) now()->diffInSeconds($order->expired_at, false));
        }

        return [
            'order_id' => $order->id,
            'order_code' => $order->order_code,
            'queue_number' => $order->queue_number
                ? 'A-' . str_pad((string) $order->queue_number, 2, '0', STR_PAD_LEFT)
                : null,
            'queue_number_raw' => $order->queue_number,
            'total_amount' => $order->total_amount,
            'status' => $order->status,
            'expired_at' => $order->expired_at?->toIso8601String(),
            'paid_at' => $order->paid_at?->toIso8601String(),
            'remaining_seconds' => $remainingSeconds,
            'payment' => $order->payment ? [
                'payment_id' => $order->payment->id,
                'gateway_order_id' => $order->payment->gateway_order_id,
                'qr_url' => $order->payment->qr_url,
                'qr_string' => $order->payment->qr_string,
                'gross_amount' => $order->payment->gross_amount,
                'status' => $order->payment->status,
                'paid_at' => $order->payment->paid_at?->toIso8601String(),
            ] : null,
            'items' => $order->orderItems->map(fn ($item) => [
                'order_item_id' => $item->id,
                'menu_id' => $item->menu_id,
                'menu_name' => $item->menu_name,
                'price' => $item->price,
                'qty' => $item->qty,
                'subtotal' => $item->subtotal,
                'variations' => $item->itemVariations->map(fn ($v) => [
                    'group_name' => $v->group_name,
                    'option_name' => $v->option_name,
                    'extra_price' => $v->extra_price,
                ])->values(),
            ])->values(),
            'device_commands' => $order->deviceCommands->map(fn ($cmd) => [
                'command_id' => $cmd->id,
                'command' => $cmd->command,
                'status' => $cmd->status,
                'sent_at' => $cmd->sent_at?->toIso8601String(),
                'execute_at' => $cmd->execute_at?->toIso8601String(),
            ])->values(),
        ];
    }
}
