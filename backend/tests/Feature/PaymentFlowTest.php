<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\DeviceCommand;
use App\Models\Menu;
use App\Models\Order;
use App\Models\PaymentLog;
use App\Models\SalesSummary;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class PaymentFlowTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'midtrans.is_production' => false,
            'midtrans.server_key' => 'SB-Mid-server-test-secret-key',
            'midtrans.client_key' => 'SB-Mid-client-test-key',
            'midtrans.signature_secret_key' => '',
            'midtrans.mock_mode' => false,
            'midtrans.expiry_minutes' => 5,
        ]);

        $this->seed(DatabaseSeeder::class);
    }

    public function test_catalog_and_promotions_endpoints_return_active_data(): void
    {
        $promoResponse = $this->getJson('/api/v1/promotions');
        $promoResponse->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonCount(4, 'data');

        $catalogResponse = $this->getJson('/api/v1/catalog');
        $catalogResponse->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonCount(5, 'data.categories');
    }

    public function test_checkout_reserves_stock_calculates_variations_and_generates_qris(): void
    {
        Http::fake([
            'https://api.sandbox.midtrans.com/v2/charge' => function ($request) {
                $body = $request->data();
                return Http::response([
                    'status_code' => '201',
                    'status_message' => 'QRIS transaction is created',
                    'order_id' => $body['transaction_details']['order_id'],
                    'gross_amount' => (string) $body['transaction_details']['gross_amount'],
                    'payment_type' => 'qris',
                    'transaction_status' => 'pending',
                    'qr_string' => '00020101021226670016COM.MIDTRANS.WWW',
                    'actions' => [
                        [
                            'name' => 'generate-qr-code',
                            'method' => 'GET',
                            'url' => 'https://api.sandbox.midtrans.com/v2/qris/test/qr-code',
                        ],
                    ],
                ], 200);
            },
        ]);

        $menu = Menu::with('variationGroups.variationOptions')
            ->where('name', 'Mie Tarempa Kering Original')
            ->firstOrFail();

        $initialStock = $menu->stock;
        $spicyExtraOption = $menu->variationGroups
            ->firstWhere('name', 'Tingkat Kepedasan')
            ->variationOptions
            ->firstWhere('name', 'Ekstra Pedas Nampol');

        $toppingOption = $menu->variationGroups
            ->firstWhere('name', 'Tambahan / Topping')
            ->variationOptions
            ->firstWhere('name', 'Telur Dadar Rempah');

        $expectedUnitPrice = $menu->price + $spicyExtraOption->extra_price + $toppingOption->extra_price;
        $expectedTotal = $expectedUnitPrice * 2;

        $response = $this->postJson('/api/v1/orders/checkout', [
            'items' => [
                [
                    'menu_id' => $menu->id,
                    'qty' => 2,
                    'variation_option_ids' => [$spicyExtraOption->id, $toppingOption->id],
                ],
            ],
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.total_amount', $expectedTotal)
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.payment.qr_string', '00020101021226670016COM.MIDTRANS.WWW')
            ->assertJsonPath('data.payment.qr_url', 'https://api.sandbox.midtrans.com/v2/qris/test/qr-code');

        $menu->refresh();
        $this->assertEquals($initialStock - 2, $menu->stock);
        $this->assertDatabaseHas('audit_logs', ['action' => 'ORDER_CREATED', 'result' => 'SUCCESS']);
        $this->assertDatabaseHas('audit_logs', ['action' => 'QRIS_GENERATED', 'result' => 'SUCCESS']);
    }

    public function test_checkout_rejects_insufficient_stock_or_missing_required_variation(): void
    {
        $menu = Menu::with('variationGroups.variationOptions')
            ->where('name', 'Mie Tarempa Kering Original')
            ->firstOrFail();

        $missingRequired = $this->postJson('/api/v1/orders/checkout', [
            'items' => [
                [
                    'menu_id' => $menu->id,
                    'qty' => 1,
                    'variation_option_ids' => [],
                ],
            ],
        ]);

        $missingRequired->assertStatus(422)
            ->assertJsonPath('error_code', 'MISSING_REQUIRED_VARIATION');

        $requiredOption = $menu->variationGroups
            ->firstWhere('is_required', true)
            ->variationOptions
            ->first();

        $overStock = $this->postJson('/api/v1/orders/checkout', [
            'items' => [
                [
                    'menu_id' => $menu->id,
                    'qty' => 99,
                    'variation_option_ids' => [$requiredOption->id],
                ],
            ],
        ]);

        $overStock->assertStatus(422)
            ->assertJsonPath('error_code', 'INSUFFICIENT_STOCK');

        $menu->refresh();
        $this->assertEquals(10, $menu->stock);
    }

    public function test_midtrans_failure_rolls_back_reserved_stock_cleanly(): void
    {
        Http::fake([
            'https://api.sandbox.midtrans.com/v2/charge' => Http::response([
                'status_code' => '500',
                'status_message' => 'Internal Server Error',
            ], 500),
        ]);

        $menu = Menu::with('variationGroups.variationOptions')
            ->where('name', 'Mie Tarempa Kering Original')
            ->firstOrFail();
        $requiredOption = $menu->variationGroups->firstWhere('is_required', true)->variationOptions->first();

        $response = $this->postJson('/api/v1/orders/checkout', [
            'items' => [
                [
                    'menu_id' => $menu->id,
                    'qty' => 3,
                    'variation_option_ids' => [$requiredOption->id],
                ],
            ],
        ]);

        $response->assertStatus(502)
            ->assertJsonPath('error_code', 'MIDTRANS_CHARGE_REJECTED');

        $menu->refresh();
        $this->assertEquals(10, $menu->stock);
        $this->assertDatabaseHas('audit_logs', ['action' => 'QRIS_GENERATION_FAILED', 'result' => 'FAILED']);
    }

    public function test_webhook_rejects_invalid_signature_and_processes_valid_settlement_idempotently(): void
    {
        $orderCode = $this->createSamplePendingOrder(qty: 2);
        $order = Order::where('order_code', $orderCode)->firstOrFail();
        $grossAmount = (string) $order->total_amount;

        $forgedResponse = $this->postJson('/api/v1/webhooks/midtrans', [
            'order_id' => $orderCode,
            'status_code' => '200',
            'gross_amount' => $grossAmount,
            'transaction_status' => 'settlement',
            'fraud_status' => 'accept',
            'signature_key' => 'forged_invalid_signature',
        ]);

        $forgedResponse->assertStatus(403)
            ->assertJsonPath('error_code', 'INVALID_SIGNATURE');

        $this->assertEquals('pending', $order->fresh()->status);
        $this->assertTrue(
            PaymentLog::where('order_id', $order->id)->where('signature_valid', false)->exists()
        );

        $validSignature = hash(
            'sha512',
            $orderCode . '200' . $grossAmount . config('midtrans.server_key')
        );

        $payload = [
            'order_id' => $orderCode,
            'status_code' => '200',
            'gross_amount' => $grossAmount,
            'transaction_status' => 'settlement',
            'fraud_status' => 'accept',
            'signature_key' => $validSignature,
        ];

        $this->postJson('/api/v1/webhooks/midtrans', $payload)->assertOk();
        $this->postJson('/api/v1/webhooks/midtrans', $payload)->assertOk();

        $order->refresh();
        $this->assertEquals('paid', $order->status);
        $this->assertEquals(1, $order->queue_number);
        $this->assertEquals(1, DeviceCommand::where('order_id', $order->id)->count());

        $summary = SalesSummary::firstOrFail();
        $this->assertEquals(2, $summary->qty_sold);
        $this->assertEquals(1, $summary->order_count);

        $pendingCmds = $this->getJson('/api/v1/device/commands/pending');
        $pendingCmds->assertOk()->assertJsonCount(1, 'data');
        $cmdId = $pendingCmds->json('data.0.command_id');

        $this->postJson("/api/v1/device/commands/{$cmdId}/ack", ['status' => 'executed'])
            ->assertOk()
            ->assertJsonPath('data.status', 'executed');
    }

    public function test_customer_cancel_and_scheduler_timeout_restore_reserved_stock(): void
    {
        Http::fake([
            'https://api.sandbox.midtrans.com/*' => Http::response([
                'status_code' => '200',
                'transaction_status' => 'cancel',
            ], 200),
        ]);

        $orderCode1 = $this->createSamplePendingOrder(qty: 2);
        $menu = Menu::where('name', 'Mie Tarempa Kering Original')->firstOrFail();
        $this->assertEquals(8, $menu->stock);

        $this->postJson("/api/v1/orders/{$orderCode1}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');

        $this->assertEquals(10, $menu->fresh()->stock);

        $orderCode2 = $this->createSamplePendingOrder(qty: 3);
        $this->assertEquals(7, $menu->fresh()->stock);

        Order::where('order_code', $orderCode2)->update([
            'expired_at' => now()->subMinute(),
        ]);

        $this->artisan('orders:expire-overdue')->assertExitCode(0);

        $this->assertEquals('expired', Order::where('order_code', $orderCode2)->value('status'));
        $this->assertEquals(10, $menu->fresh()->stock);
        $this->assertTrue(AuditLog::where('action', 'ORDER_EXPIRED')->exists());
    }

    public function test_status_endpoint_supports_direct_gateway_sync_fallback(): void
    {
        $orderCode = $this->createSamplePendingOrder(qty: 1);

        Http::fake([
            "https://api.sandbox.midtrans.com/v2/{$orderCode}/status" => Http::response([
                'status_code' => '200',
                'order_id' => $orderCode,
                'transaction_status' => 'settlement',
                'fraud_status' => 'accept',
            ], 200),
        ]);

        $response = $this->getJson("/api/v1/orders/{$orderCode}/status?sync=1");
        $response->assertOk()
            ->assertJsonPath('data.status', 'paid')
            ->assertJsonPath('data.queue_number', 'A-01');
    }

    private function createSamplePendingOrder(int $qty): string
    {
        config(['midtrans.mock_mode' => true]);

        $menu = Menu::with('variationGroups.variationOptions')
            ->where('name', 'Mie Tarempa Kering Original')
            ->firstOrFail();

        $requiredOption = $menu->variationGroups
            ->firstWhere('is_required', true)
            ->variationOptions
            ->firstWhere('extra_price', 0);

        $response = $this->postJson('/api/v1/orders/checkout', [
            'items' => [
                [
                    'menu_id' => $menu->id,
                    'qty' => $qty,
                    'variation_option_ids' => [$requiredOption->id],
                ],
            ],
        ])->assertCreated();

        config(['midtrans.mock_mode' => false]);

        return (string) $response->json('data.order_code');
    }
}
