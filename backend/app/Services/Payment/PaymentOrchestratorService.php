<?php

namespace App\Services\Payment;

use App\Models\AuditLog;
use App\Models\DeviceCommand;
use App\Models\Menu;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\OrderItemVariation;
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

    public function checkout(array $items): Order
    {
        if ($items === []) {
            throw new PaymentException('Daftar item pesanan tidak boleh kosong.', 422, 'EMPTY_CART');
        }

        $expiryMinutes = max(1, (int) config('midtrans.expiry_minutes', 5));

        $requestedQtyByMenu = [];
        foreach ($items as $item) {
            $menuId = (int) ($item['menu_id'] ?? 0);
            $qty = (int) ($item['qty'] ?? 0);
            if ($menuId <= 0 || $qty <= 0) {
                throw new PaymentException('Item pesanan atau jumlah porsi tidak valid.', 422, 'INVALID_ITEM');
            }
            $requestedQtyByMenu[$menuId] = ($requestedQtyByMenu[$menuId] ?? 0) + $qty;
        }

        ksort($requestedQtyByMenu);

        [$order, $payment, $midtransItems] = DB::transaction(function () use ($items, $requestedQtyByMenu, $expiryMinutes) {
            $menus = Menu::with('variationGroups.variationOptions')
                ->whereIn('id', array_keys($requestedQtyByMenu))
                ->orderBy('id')
                ->lockForUpdate()
                ->get()
                ->keyBy('id');

            foreach ($requestedQtyByMenu as $menuId => $totalNeeded) {
                $menu = $menus->get($menuId);
                if (! $menu || ! $menu->is_active) {
                    throw new PaymentException("Menu dengan ID {$menuId} tidak tersedia.", 422, 'MENU_UNAVAILABLE');
                }
                if ($menu->stock < $totalNeeded) {
                    throw new PaymentException(
                        "Stok {$menu->name} tidak mencukupi (tersisa {$menu->stock}).",
                        422,
                        'INSUFFICIENT_STOCK'
                    );
                }
            }

            $preparedItems = [];
            $midtransItems = [];
            $grandTotal = 0;

            foreach ($items as $index => $item) {
                $menu = $menus->get((int) $item['menu_id']);
                $qty = (int) $item['qty'];
                $selectedOptionIds = array_values(array_unique(array_map('intval', $item['variation_option_ids'] ?? [])));

                $optionsById = [];
                foreach ($menu->variationGroups as $group) {
                    foreach ($group->variationOptions as $opt) {
                        $optionsById[$opt->id] = [
                            'group_id' => $group->id,
                            'group_name' => $group->name,
                            'option_name' => $opt->name,
                            'extra_price' => (int) $opt->extra_price,
                        ];
                    }
                }

                $selectedByGroup = [];
                $selectedVariations = [];
                $extraUnitTotal = 0;

                foreach ($selectedOptionIds as $optionId) {
                    if (! isset($optionsById[$optionId])) {
                        throw new PaymentException(
                            "Opsi variasi #{$optionId} tidak valid untuk menu {$menu->name}.",
                            422,
                            'INVALID_VARIATION_OPTION'
                        );
                    }
                    $meta = $optionsById[$optionId];
                    $selectedByGroup[$meta['group_id']][] = $optionId;
                    $selectedVariations[] = $meta;
                    $extraUnitTotal += $meta['extra_price'];
                }

                foreach ($menu->variationGroups as $group) {
                    $pickedCount = count($selectedByGroup[$group->id] ?? []);
                    if ($group->is_required && $pickedCount === 0) {
                        throw new PaymentException(
                            "Variasi wajib '{$group->name}' harus dipilih untuk {$menu->name}.",
                            422,
                            'MISSING_REQUIRED_VARIATION'
                        );
                    }
                    if ($group->is_required && $pickedCount > 1) {
                        throw new PaymentException(
                            "Variasi '{$group->name}' hanya boleh dipilih satu opsi.",
                            422,
                            'MULTIPLE_SINGLE_VARIATION'
                        );
                    }
                }

                $unitPrice = (int) $menu->price + $extraUnitTotal;
                $subtotal = $unitPrice * $qty;
                $grandTotal += $subtotal;

                $preparedItems[] = [
                    'menu' => $menu,
                    'qty' => $qty,
                    'base_price' => (int) $menu->price,
                    'subtotal' => $subtotal,
                    'variations' => $selectedVariations,
                ];

                $midtransItems[] = [
                    'id' => 'ITEM-' . $menu->id . '-' . ($index + 1),
                    'price' => $unitPrice,
                    'quantity' => $qty,
                    'name' => Str::limit($menu->name, 50, ''),
                ];
            }

            $stockReservations = [];
            foreach ($requestedQtyByMenu as $menuId => $totalNeeded) {
                $menu = $menus->get($menuId);
                $before = (int) $menu->stock;
                $menu->stock = $before - $totalNeeded;
                $menu->save();

                $stockReservations[] = [
                    'menu_id' => $menu->id,
                    'menu_name' => $menu->name,
                    'qty_reserved' => $totalNeeded,
                    'stock_before' => $before,
                    'stock_after' => (int) $menu->stock,
                ];
            }

            $orderCode = $this->generateOrderCode();

            $order = Order::create([
                'order_code' => $orderCode,
                'queue_number' => null,
                'total_amount' => $grandTotal,
                'status' => 'pending',
                'expired_at' => now()->addMinutes($expiryMinutes),
                'paid_at' => null,
            ]);

            foreach ($preparedItems as $prepared) {
                $orderItem = OrderItem::create([
                    'order_id' => $order->id,
                    'menu_id' => $prepared['menu']->id,
                    'menu_name' => $prepared['menu']->name,
                    'price' => $prepared['base_price'],
                    'qty' => $prepared['qty'],
                    'subtotal' => $prepared['subtotal'],
                ]);

                foreach ($prepared['variations'] as $variation) {
                    OrderItemVariation::create([
                        'order_item_id' => $orderItem->id,
                        'group_name' => $variation['group_name'],
                        'option_name' => $variation['option_name'],
                        'extra_price' => $variation['extra_price'],
                    ]);
                }
            }

            $payment = Payment::create([
                'order_id' => $order->id,
                'gateway_order_id' => $order->order_code,
                'qr_url' => null,
                'qr_string' => null,
                'gross_amount' => $grandTotal,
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
                    'total_amount' => $grandTotal,
                    'reservations' => $stockReservations,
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
                $lockedOrder = Order::with('orderItems')->lockForUpdate()->find($order->id);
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

        return $order->fresh(['payment', 'orderItems.itemVariations', 'deviceCommands']);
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
        $order = Order::with(['payment', 'orderItems.itemVariations', 'deviceCommands'])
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
            return $order->fresh(['payment', 'orderItems.itemVariations', 'deviceCommands']);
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
            $order = Order::with(['payment', 'orderItems'])
                ->where('order_code', $orderCode)
                ->lockForUpdate()
                ->firstOrFail();

            if ($order->status !== 'pending') {
                return $order->fresh(['payment', 'orderItems.itemVariations', 'deviceCommands']);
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

            return $order->fresh(['payment', 'orderItems.itemVariations', 'deviceCommands']);
        });
    }

    private function restoreReservedStock(Order $order): array
    {
        $qtyByMenu = [];
        foreach ($order->orderItems as $item) {
            if ($item->menu_id !== null) {
                $qtyByMenu[(int) $item->menu_id] = ($qtyByMenu[(int) $item->menu_id] ?? 0) + (int) $item->qty;
            }
        }

        if ($qtyByMenu === []) {
            return [];
        }

        ksort($qtyByMenu);

        $menus = Menu::whereIn('id', array_keys($qtyByMenu))
            ->orderBy('id')
            ->lockForUpdate()
            ->get()
            ->keyBy('id');

        $restored = [];
        foreach ($qtyByMenu as $menuId => $qty) {
            $menu = $menus->get($menuId);
            if ($menu) {
                $before = (int) $menu->stock;
                $menu->stock = $before + $qty;
                $menu->save();

                $restored[] = [
                    'menu_id' => $menu->id,
                    'menu_name' => $menu->name,
                    'qty_restored' => $qty,
                    'stock_before' => $before,
                    'stock_after' => (int) $menu->stock,
                ];
            }
        }

        return $restored;
    }

    private function recordSalesSummary(Order $order, string $summaryDate): void
    {
        $grouped = [];
        foreach ($order->orderItems as $item) {
            if ($item->menu_id === null) {
                continue;
            }
            $menuId = (int) $item->menu_id;
            if (! isset($grouped[$menuId])) {
                $grouped[$menuId] = ['qty_sold' => 0, 'revenue' => 0];
            }
            $grouped[$menuId]['qty_sold'] += (int) $item->qty;
            $grouped[$menuId]['revenue'] += (int) $item->subtotal;
        }

        ksort($grouped);

        foreach ($grouped as $menuId => $totals) {
            $summary = SalesSummary::where('menu_id', $menuId)
                ->whereDate('summary_date', $summaryDate)
                ->lockForUpdate()
                ->first();

            if ($summary) {
                $summary->update([
                    'qty_sold' => (int) $summary->qty_sold + $totals['qty_sold'],
                    'revenue' => (int) $summary->revenue + $totals['revenue'],
                    'order_count' => (int) $summary->order_count + 1,
                ]);
            } else {
                SalesSummary::create([
                    'menu_id' => $menuId,
                    'summary_date' => $summaryDate,
                    'qty_sold' => $totals['qty_sold'],
                    'revenue' => $totals['revenue'],
                    'order_count' => 1,
                ]);
            }
        }
    }

    private function generateOrderCode(): string
    {
        return 'ORD-' . now()->format('Ymd') . '-' . strtoupper(Str::random(6));
    }
}
