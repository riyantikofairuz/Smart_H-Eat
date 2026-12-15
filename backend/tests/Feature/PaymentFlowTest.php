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
            ->assertJsonCount(4, 'data.categories');
    }

    public function test_checkout_reserves_one_portion_and_generates_qris(): void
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

        $menu = Menu::where('name', 'Nasi Uduk')->firstOrFail();
        $initialStock = $menu->stock;

        $response = $this->postJson('/api/v1/orders/checkout', [
            'menu_id' => $menu->id,
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.menu_id', $menu->id)
            ->assertJsonPath('data.menu_name', $menu->name)
            ->assertJsonPath('data.total_amount', $menu->price)
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.payment.qr_string', '00020101021226670016COM.MIDTRANS.WWW')
            ->assertJsonPath('data.payment.qr_url', 'https://api.sandbox.midtrans.com/v2/qris/test/qr-code');

        $menu->refresh();
        $this->assertEquals($initialStock - 1, $menu->stock);
        $this->assertDatabaseHas('audit_logs', ['action' => 'ORDER_CREATED', 'result' => 'SUCCESS']);
        $this->assertDatabaseHas('audit_logs', ['action' => 'QRIS_GENERATED', 'result' => 'SUCCESS']);
    }

    public function test_checkout_rejects_out_of_stock_or_unavailable_menu(): void
    {
        $menu = Menu::where('name', 'Nasi Uduk')->firstOrFail();
        $menu->update(['stock' => 0]);

        $outOfStock = $this->postJson('/api/v1/orders/checkout', [
            'menu_id' => $menu->id,
        ]);

        $outOfStock->assertStatus(422)
            ->assertJsonPath('error_code', 'INSUFFICIENT_STOCK');

        $unavailable = $this->postJson('/api/v1/orders/checkout', [
            'menu_id' => 99999,
        ]);

        $unavailable->assertStatus(422)
            ->assertJsonPath('error_code', 'MENU_UNAVAILABLE');
    }

    public function test_midtrans_failure_rolls_back_reserved_stock_cleanly(): void
    {
        Http::fake([
            'https://api.sandbox.midtrans.com/v2/charge' => Http::response([
                'status_code' => '500',
                'status_message' => 'Internal Server Error',
            ], 500),
        ]);

        $menu = Menu::where('name', 'Nasi Uduk')->firstOrFail();

        $response = $this->postJson('/api/v1/orders/checkout', [
            'menu_id' => $menu->id,
        ]);

        $response->assertStatus(502)
            ->assertJsonPath('error_code', 'MIDTRANS_CHARGE_REJECTED');

        $menu->refresh();
        $this->assertEquals(10, $menu->stock);
        $this->assertDatabaseHas('audit_logs', ['action' => 'QRIS_GENERATION_FAILED', 'result' => 'FAILED']);
    }

    public function test_webhook_rejects_invalid_signature_and_processes_valid_settlement_idempotently(): void
    {
        $orderCode = $this->createSamplePendingOrder();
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
        $this->assertEquals(1, $summary->qty_sold);
        $this->assertEquals(1, $summary->order_count);

        $pendingCmds = $this->getJson('/api/v1/device/commands/pending');
        $pendingCmds->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.menu_name', 'Nasi Uduk');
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

        $orderCode1 = $this->createSamplePendingOrder();
        $menu = Menu::where('name', 'Nasi Uduk')->firstOrFail();
        $this->assertEquals(9, $menu->stock);

        $this->postJson("/api/v1/orders/{$orderCode1}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');

        $this->assertEquals(10, $menu->fresh()->stock);

        $orderCode2 = $this->createSamplePendingOrder();
        $this->assertEquals(9, $menu->fresh()->stock);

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
        $orderCode = $this->createSamplePendingOrder();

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

    private function createSamplePendingOrder(): string
    {
        config(['midtrans.mock_mode' => true]);

        $menu = Menu::where('name', 'Nasi Uduk')->firstOrFail();

        $response = $this->postJson('/api/v1/orders/checkout', [
            'menu_id' => $menu->id,
        ])->assertCreated();

        config(['midtrans.mock_mode' => false]);

        return (string) $response->json('data.order_code');
    }
}
