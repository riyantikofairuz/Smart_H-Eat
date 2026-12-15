<?php

namespace App\Services\Payment;

use App\Models\AuditLog;
use App\Models\DeviceCommand;
use App\Models\Menu;
use App\Models\Order;
use App\Models\Payment;
use App\Models\PaymentLog;
use App\Models\SalesSummary;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Throwable;

class PaymentOrchestratorService
{
    public function __construct(
        private readonly MidtransQrisService $midtrans,
    ) {}

    public function checkout(int $menuId): Order
    {
        if ($menuId <= 0) {
            throw new PaymentException('Menu pesanan tidak valid.', 422, 'INVALID_MENU');
        }

        $expiryMinutes = max(1, (int) config('midtrans.expiry_minutes', 5));

        [$order, $payment, $midtransItems] = DB::transaction(function () use ($menuId, $expiryMinutes) {
            $menu = Menu::where('id', $menuId)
                ->lockForUpdate()
                ->first();

            if (! $menu || ! $menu->is_active) {
                throw new PaymentException("Menu dengan ID {$menuId} tidak tersedia.", 422, 'MENU_UNAVAILABLE');
            }

            if ($menu->stock < 1) {
                throw new PaymentException(
                    "Stok {$menu->name} sudah habis.",
                    422,
                    'INSUFFICIENT_STOCK'
                );
            }

            $stockBefore = (int) $menu->stock;
            $menu->stock = $stockBefore - 1;
            $menu->save();

            $unitPrice = (int) $menu->price;
            $orderCode = $this->generateOrderCode();

            $order = Order::create([
                'order_code' => $orderCode,
                'menu_id' => $menu->id,
                'menu_name' => $menu->name,
                'queue_number' => null,
                'total_amount' => $unitPrice,
                'status' => 'pending',
                'expired_at' => now()->addMinutes($expiryMinutes),
                'paid_at' => null,
            ]);

            $midtransItems = [
                [
                    'id' => 'MENU-' . $menu->id,
                    'price' => $unitPrice,
                    'quantity' => 1,
                    'name' => Str::limit($menu->name, 50, ''),
                ],
            ];

            $payment = Payment::create([
                'order_id' => $order->id,
                'gateway_order_id' => $order->order_code,
                'qr_url' => null,
                'qr_string' => null,
                'gross_amount' => $unitPrice,
                'status' => 'pending',
                'paid_at' => null,
            ]);

            AuditLog::create([
                'actor' => 'KIOSK_CUSTOMER',
                'action' => 'ORDER_CREATED',
                'object_type' => 'orders',
                'object_id' => $order->order_code,
                'result' => 'SUCCESS',
                'metadata' => [
                    'menu_id' => $menu->id,
                    'menu_name' => $menu->name,
                    'total_amount' => $unitPrice,
                    'stock_before' => $stockBefore,
                    'stock_after' => (int) $menu->stock,
                ],
                'occurred_at' => now(),
            ]);

            return [$order, $payment, $midtransItems];
        });

        try {
            $chargeResult = $this->midtrans->createQrisCharge(
                gatewayOrderId: $order->order_code,
                grossAmount: (int) $order->total_amount,
                itemDetails: $midtransItems,
                expiryMinutes: $expiryMinutes,
            );

            DB::transaction(function () use ($order, $payment, $chargeResult) {
                $payment->update([
                    'gateway_order_id' => $chargeResult['gateway_order_id'],
                    'qr_url' => $chargeResult['qr_url'],
                    'qr_string' => $chargeResult['qr_string'],
                    'status' => 'pending',
                ]);

                PaymentLog::create([
                    'payment_id' => $payment->id,
                    'order_id' => $order->id,
                    'event_type' => 'CHARGE_CREATED',
                    'status' => $chargeResult['transaction_status'],
                    'signature_valid' => null,
                    'payload' => $chargeResult['raw'],
                ]);

                AuditLog::create([
                    'actor' => 'SYSTEM',
                    'action' => 'QRIS_GENERATED',
                    'object_type' => 'payments',
                    'object_id' => (string) $payment->id,
                    'result' => 'SUCCESS',
                    'metadata' => [
                        'order_code' => $order->order_code,
                        'gateway_order_id' => $chargeResult['gateway_order_id'],
                        'gross_amount' => $order->total_amount,
                    ],
                    'occurred_at' => now(),
                ]);
            });
        } catch (Throwable $e) {
            DB::transaction(function () use ($order, $payment, $e) {
                $lockedOrder = Order::lockForUpdate()->find($order->id);
                if ($lockedOrder && $lockedOrder->status === 'pending') {
                    $restored = $this->restoreReservedStock($lockedOrder);
                    $lockedOrder->update(['status' => 'failed']);
                    $payment->update(['status' => 'failed']);

                    AuditLog::create([
                        'actor' => 'SYSTEM',
                        'action' => 'QRIS_GENERATION_FAILED',
                        'object_type' => 'orders',
                        'object_id' => $lockedOrder->order_code,
                        'result' => 'FAILED',
                        'metadata' => [
                            'reason' => $e->getMessage(),
                            'restored_stock' => $restored,
                        ],
                        'occurred_at' => now(),
                    ]);
                }
            });

            if ($e instanceof PaymentException) {
                throw $e;
            }

            throw new PaymentException('Gagal memproses pembuatan QRIS.', 502, 'QRIS_FAILED');
        }

        return $order->fresh(['payment', 'deviceCommands']);
    }

    public function handleWebhook(array $payload): Order
    {
        $gatewayOrderId = (string) ($payload['order_id'] ?? '');
        $statusCode = (string) ($payload['status_code'] ?? '');
        $grossAmount = (string) ($payload['gross_amount'] ?? '');
        $signatureKey = (string) ($payload['signature_key'] ?? '');
        $transactionStatus = (string) ($payload['transaction_status'] ?? '');
        $fraudStatus = (string) ($payload['fraud_status'] ?? 'accept');

        if ($gatewayOrderId === '' || $transactionStatus === '') {
            throw new PaymentException('Payload webhook Midtrans tidak lengkap.', 422, 'INVALID_WEBHOOK_PAYLOAD');
        }

        $payment = Payment::with('order')->where('gateway_order_id', $gatewayOrderId)->first();
        if (! $payment || ! $payment->order) {
            throw new PaymentException('Transaksi tidak ditemukan.', 404, 'PAYMENT_NOT_FOUND');
        }

        $signatureValid = $this->midtrans->verifySignature(
            orderId: $gatewayOrderId,
            statusCode: $statusCode,
            grossAmount: $grossAmount,
            signatureKey: $signatureKey,
        );

        PaymentLog::create([
            'payment_id' => $payment->id,
            'order_id' => $payment->order_id,
            'event_type' => 'WEBHOOK_' . strtoupper($transactionStatus),
            'status' => $transactionStatus,
            'signature_valid' => $signatureValid,
            'payload' => $payload,
        ]);

        if (! $signatureValid) {
            AuditLog::create([
                'actor' => 'MIDTRANS_WEBHOOK',
                'action' => 'WEBHOOK_SIGNATURE_INVALID',
                'object_type' => 'orders',
                'object_id' => $payment->order->order_code,
                'result' => 'FAILED',
                'metadata' => [
                    'gateway_order_id' => $gatewayOrderId,
                    'transaction_status' => $transactionStatus,
                ],
                'occurred_at' => now(),
            ]);

            throw new PaymentException('Signature webhook tidak valid.', 403, 'INVALID_SIGNATURE');
        }

        return $this->applyGatewayStatus(
            orderCode: $payment->order->order_code,
            transactionStatus: $transactionStatus,
            fraudStatus: $fraudStatus,
            source: 'MIDTRANS_WEBHOOK',
        );
    }

    public function getOrderStatus(string $orderCode, bool $syncWithGateway = false): Order
    {
        $order = Order::with(['payment', 'deviceCommands'])
            ->where('order_code', $orderCode)
            ->first();

        if (! $order) {
            throw new PaymentException('Pesanan tidak ditemukan.', 404, 'ORDER_NOT_FOUND');
        }

        if ($order->status === 'pending') {
            if ($syncWithGateway && $order->payment?->gateway_order_id) {
                $remote = $this->midtrans->fetchTransactionStatus($order->payment->gateway_order_id);
                $remoteStatus = (string) ($remote['transaction_status'] ?? '');
                $fraudStatus = (string) ($remote['fraud_status'] ?? 'accept');

                if ($remoteStatus !== '' && $remoteStatus !== 'pending') {
                    return $this->applyGatewayStatus(
                        orderCode: $order->order_code,
                        transactionStatus: $remoteStatus,
                        fraudStatus: $fraudStatus,
                        source: 'GATEWAY_STATUS_SYNC',
                    );
                }
            }

            if ($order->expired_at && $order->expired_at->lte(now())) {
                return $this->applyGatewayStatus(
                    orderCode: $order->order_code,
                    transactionStatus: 'expire',
                    fraudStatus: 'accept',
                    source: 'TIMEOUT_CHECK',
                );
            }
        }

        return $order;
    }

    public function cancelOrderByCustomer(string $orderCode): Order
    {
        $order = Order::with('payment')->where('order_code', $orderCode)->first();
        if (! $order) {
            throw new PaymentException('Pesanan tidak ditemukan.', 404, 'ORDER_NOT_FOUND');
        }

        if ($order->status === 'paid') {
            throw new PaymentException(
                'Pesanan yang sudah dibayar tidak dapat dibatalkan.',
                409,
                'ORDER_ALREADY_PAID'
            );
        }

        if (in_array($order->status, ['cancelled', 'expired'], true)) {
            return $order->fresh(['payment', 'deviceCommands']);
        }

        if ($order->payment?->gateway_order_id) {
            $cancelResponse = $this->midtrans->cancelTransaction($order->payment->gateway_order_id);
            if ($cancelResponse !== []) {
                PaymentLog::create([
                    'payment_id' => $order->payment->id,
                    'order_id' => $order->id,
                    'event_type' => 'CUSTOMER_CANCEL_REQUEST',
                    'status' => (string) ($cancelResponse['transaction_status'] ?? 'cancel'),
                    'signature_valid' => null,
                    'payload' => $cancelResponse,
                ]);
            }
        }

        return $this->applyGatewayStatus(
            orderCode: $order->order_code,
            transactionStatus: 'cancel',
            fraudStatus: 'accept',
            source: 'KIOSK_CUSTOMER',
        );
    }

    public function expireOverdueOrders(): int
    {
        $overdueCodes = Order::where('status', 'pending')
            ->whereNotNull('expired_at')
            ->where('expired_at', '<=', now())
            ->pluck('order_code');

        $expiredCount = 0;

        foreach ($overdueCodes as $orderCode) {
            $updated = $this->applyGatewayStatus(
                orderCode: $orderCode,
                transactionStatus: 'expire',
                fraudStatus: 'accept',
                source: 'SCHEDULER_TIMEOUT',
            );

            if ($updated->status === 'expired') {
                $expiredCount++;
            }
        }

        return $expiredCount;
    }

    public function applyGatewayStatus(
        string $orderCode,
        string $transactionStatus,
        string $fraudStatus = 'accept',
        string $source = 'SYSTEM',
    ): Order {
        return DB::transaction(function () use ($orderCode, $transactionStatus, $fraudStatus, $source) {
            $order = Order::with('payment')
                ->where('order_code', $orderCode)
                ->lockForUpdate()
                ->firstOrFail();

            if ($order->status !== 'pending') {
                return $order->fresh(['payment', 'deviceCommands']);
            }

            $isSettled = $transactionStatus === 'settlement'
                || ($transactionStatus === 'capture' && $fraudStatus === 'accept');

            if ($isSettled) {
                $paidAt = now();
                $nextQueueNumber = ((int) Order::whereDate('paid_at', $paidAt->toDateString())->max('queue_number')) + 1;

                $order->update([
                    'status' => 'paid',
                    'paid_at' => $paidAt,
                    'queue_number' => $nextQueueNumber,
                ]);

                $order->payment?->update([
                    'status' => 'paid',
                    'paid_at' => $paidAt,
                ]);

                $this->recordSalesSummary($order, $paidAt->toDateString());

                DeviceCommand::create([
                    'order_id' => $order->id,
                    'command' => 'DISPENSE_ORDER',
                    'status' => 'pending',
                    'sent_at' => null,
                    'execute_at' => null,
                ]);

                AuditLog::create([
                    'actor' => $source,
                    'action' => 'PAYMENT_SETTLED',
                    'object_type' => 'orders',
                    'object_id' => $order->order_code,
                    'result' => 'SUCCESS',
                    'metadata' => [
                        'menu_id' => $order->menu_id,
                        'menu_name' => $order->menu_name,
                        'total_amount' => $order->total_amount,
                        'queue_number' => $nextQueueNumber,
                        'source' => $source,
                    ],
                    'occurred_at' => $paidAt,
                ]);
            } elseif ($transactionStatus === 'expire') {
                $restored = $this->restoreReservedStock($order);

                $order->update(['status' => 'expired']);
                $order->payment?->update(['status' => 'expired']);

                AuditLog::create([
                    'actor' => $source,
                    'action' => 'ORDER_EXPIRED',
                    'object_type' => 'orders',
                    'object_id' => $order->order_code,
                    'result' => 'SUCCESS',
                    'metadata' => [
                        'restored_stock' => $restored,
                        'source' => $source,
                    ],
                    'occurred_at' => now(),
                ]);
            } elseif (in_array($transactionStatus, ['cancel', 'deny', 'failure'], true)) {
                $restored = $this->restoreReservedStock($order);

                $order->update(['status' => 'cancelled']);
                $order->payment?->update(['status' => 'cancelled']);

                AuditLog::create([
                    'actor' => $source,
                    'action' => 'ORDER_CANCELLED',
                    'object_type' => 'orders',
                    'object_id' => $order->order_code,
                    'result' => 'SUCCESS',
                    'metadata' => [
                        'restored_stock' => $restored,
                        'source' => $source,
                    ],
                    'occurred_at' => now(),
                ]);
            }

            return $order->fresh(['payment', 'deviceCommands']);
        });
    }

    private function restoreReservedStock(Order $order): array
    {
        if ($order->menu_id === null) {
            return [];
        }

        $menu = Menu::where('id', (int) $order->menu_id)
            ->lockForUpdate()
            ->first();

        if (! $menu) {
            return [];
        }

        $before = (int) $menu->stock;
        $menu->stock = $before + 1;
        $menu->save();

        return [
            [
                'menu_id' => $menu->id,
                'menu_name' => $menu->name,
                'qty_restored' => 1,
                'stock_before' => $before,
                'stock_after' => (int) $menu->stock,
            ],
        ];
    }

    private function recordSalesSummary(Order $order, string $summaryDate): void
    {
        if ($order->menu_id === null) {
            return;
        }

        $menuId = (int) $order->menu_id;
        $revenue = (int) $order->total_amount;

        $summary = SalesSummary::where('menu_id', $menuId)
            ->whereDate('summary_date', $summaryDate)
            ->lockForUpdate()
            ->first();

        if ($summary) {
            $summary->update([
                'qty_sold' => (int) $summary->qty_sold + 1,
                'revenue' => (int) $summary->revenue + $revenue,
                'order_count' => (int) $summary->order_count + 1,
            ]);
        } else {
            SalesSummary::create([
                'menu_id' => $menuId,
                'summary_date' => $summaryDate,
                'qty_sold' => 1,
                'revenue' => $revenue,
                'order_count' => 1,
            ]);
        }
    }

    private function generateOrderCode(): string
    {
        return 'ORD-' . now()->format('Ymd') . '-' . strtoupper(Str::random(6));
    }
}
