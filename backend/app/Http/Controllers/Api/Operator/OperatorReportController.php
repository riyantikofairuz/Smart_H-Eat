<?php

namespace App\Http\Controllers\Api\Operator;

use App\Http\Controllers\Controller;
use App\Models\Order;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class OperatorReportController extends Controller
{
    public function orders(): JsonResponse
    {
        $orders = Order::with(['orderItems.itemVariations', 'payment'])
            ->latest('id')
            ->limit(50)
            ->get()
            ->map(fn (Order $order) => [
                'order_id' => $order->id,
                'order_code' => $order->order_code,
                'queue_number' => $order->queue_number
                    ? 'A-' . str_pad((string) $order->queue_number, 2, '0', STR_PAD_LEFT)
                    : '-',
                'total_amount' => $order->total_amount,
                'status' => $this->mapOrderUiStatus($order->status),
                'raw_status' => $order->status,
                'paid_at' => ($order->paid_at ?? $order->created_at)?->toIso8601String(),
                'items' => $order->orderItems->map(fn ($item) => [
                    'order_item_id' => $item->id,
                    'order_id' => $order->id,
                    'menu_id' => $item->menu_id ?? 0,
                    'menu_name' => $item->menu_name,
                    'price' => $item->price,
                    'qty' => $item->qty,
                    'subtotal' => $item->subtotal,
                    'variations' => $item->itemVariations->map(fn ($v) => [
                        'order_item_variation_id' => $v->id,
                        'order_item_id' => $item->id,
                        'group_name' => $v->group_name,
                        'option_name' => $v->option_name,
                        'extra_price' => $v->extra_price,
                    ])->values(),
                ])->values(),
            ]);

        return response()->json([
            'success' => true,
            'data' => $orders,
        ]);
    }

    public function salesReport(Request $request): JsonResponse
    {
        $period = $request->query('period', 'daily');
        if (! in_array($period, ['daily', 'weekly', 'monthly'], true)) {
            $period = 'daily';
        }

        $now = now();

        if ($period === 'daily') {
            $start = $now->copy()->startOfDay();
            $end = $now->copy()->endOfDay();
            $buckets = [
                '08:00' => 0,
                '10:00' => 0,
                '12:00' => 0,
                '14:00' => 0,
                '16:00' => 0,
                '18:00' => 0,
                '20:00' => 0,
            ];
        } elseif ($period === 'weekly') {
            $start = $now->copy()->startOfWeek(Carbon::MONDAY);
            $end = $now->copy()->endOfWeek(Carbon::SUNDAY);
            $buckets = [
                'Sen' => 0,
                'Sel' => 0,
                'Rab' => 0,
                'Kam' => 0,
                'Jum' => 0,
                'Sab' => 0,
                'Min' => 0,
            ];
        } else {
            $start = $now->copy()->startOfMonth();
            $end = $now->copy()->endOfMonth();
            $buckets = [
                'M-1' => 0,
                'M-2' => 0,
                'M-3' => 0,
                'M-4' => 0,
            ];
        }

        $paidOrders = Order::with('orderItems')
            ->where('status', 'paid')
            ->whereBetween('paid_at', [$start, $end])
            ->get();

        $totalRevenue = 0;
        $totalPortions = 0;
        $menuAggregates = [];

        $dayNames = [
            1 => 'Sen',
            2 => 'Sel',
            3 => 'Rab',
            4 => 'Kam',
            5 => 'Jum',
            6 => 'Sab',
            7 => 'Min',
        ];

        foreach ($paidOrders as $order) {
            $totalRevenue += (int) $order->total_amount;
            $paidAt = $order->paid_at ?? $order->created_at ?? $now;

            $orderPortions = 0;
            foreach ($order->orderItems as $item) {
                $qty = (int) $item->qty;
                $subtotal = (int) $item->subtotal;
                $orderPortions += $qty;
                $totalPortions += $qty;

                $menuName = $item->menu_name;
                if (! isset($menuAggregates[$menuName])) {
                    $menuAggregates[$menuName] = [
                        'menu_name' => $menuName,
                        'portions_sold' => 0,
                        'total_revenue' => 0,
                    ];
                }
                $menuAggregates[$menuName]['portions_sold'] += $qty;
                $menuAggregates[$menuName]['total_revenue'] += $subtotal;
            }

            if ($period === 'daily') {
                $bucketKey = $this->resolveDailyHourBucket((int) $paidAt->format('G'));
                $buckets[$bucketKey] += $orderPortions;
            } elseif ($period === 'weekly') {
                $bucketKey = $dayNames[(int) $paidAt->dayOfWeekIso] ?? 'Sen';
                $buckets[$bucketKey] += $orderPortions;
            } else {
                $dayOfMonth = (int) $paidAt->day;
                $bucketKey = match (true) {
                    $dayOfMonth <= 7 => 'M-1',
                    $dayOfMonth <= 14 => 'M-2',
                    $dayOfMonth <= 21 => 'M-3',
                    default => 'M-4',
                };
                $buckets[$bucketKey] += $orderPortions;
            }
        }

        $maxBucketCount = max($buckets);
        $peakLabel = array_key_first($buckets);
        $trends = [];

        foreach ($buckets as $label => $count) {
            $isPeak = $maxBucketCount > 0 && $count === $maxBucketCount && $peakLabel === array_key_first(array_filter($buckets, fn ($v) => $v === $maxBucketCount));
            if ($isPeak) {
                $peakLabel = $label;
            }
            $trends[] = [
                'day_name' => $label,
                'count' => $count,
                'is_peak' => $isPeak,
            ];
        }

        usort(
            $menuAggregates,
            fn (array $a, array $b) => $b['portions_sold'] <=> $a['portions_sold']
        );

        $peakSummary = $maxBucketCount > 0
            ? "Puncak: {$peakLabel} ({$maxBucketCount} Porsi)"
            : 'Belum ada transaksi pada periode ini';

        return response()->json([
            'success' => true,
            'data' => [
                'period' => $period,
                'total_revenue' => $totalRevenue,
                'total_revenue_display' => $this->formatRupiahShort($totalRevenue),
                'total_portions' => $totalPortions,
                'peak_summary' => $peakSummary,
                'daily_trends' => $trends,
                'menu_sales' => array_values($menuAggregates),
            ],
        ]);
    }

    private function resolveDailyHourBucket(int $hour): string
    {
        return match (true) {
            $hour < 10 => '08:00',
            $hour < 12 => '10:00',
            $hour < 14 => '12:00',
            $hour < 16 => '14:00',
            $hour < 18 => '16:00',
            $hour < 20 => '18:00',
            default => '20:00',
        };
    }

    private function mapOrderUiStatus(string $status): string
    {
        return match ($status) {
            'paid' => 'diproses',
            'completed' => 'selesai',
            default => $status,
        };
    }

    private function formatRupiahShort(int $amount): string
    {
        if ($amount >= 1000000) {
            $millions = round($amount / 1000000, 2);
            $formatted = str_replace('.', ',', rtrim(rtrim(number_format($millions, 2, '.', ''), '0'), '.'));
            return "Rp {$formatted} Jt";
        }

        return 'Rp ' . number_format($amount, 0, ',', '.');
    }
}
