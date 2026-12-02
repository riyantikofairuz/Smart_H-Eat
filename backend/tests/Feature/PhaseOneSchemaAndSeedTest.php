<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Category;
use App\Models\Menu;
use App\Models\MenuVariationOption;
use App\Models\Operator;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\Promotion;
use App\Models\SalesSummary;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class PhaseOneSchemaAndSeedTest extends TestCase
{
    use RefreshDatabase;

    public function test_database_seeder_populates_initial_data_idempotently(): void
    {
        $this->seed(DatabaseSeeder::class);
        $this->seed(DatabaseSeeder::class);

        $this->assertEquals(2, Operator::count());
        $this->assertEquals(5, Category::count());
        $this->assertEquals(7, Menu::count());
        $this->assertEquals(4, Promotion::count());
        $this->assertGreaterThan(0, MenuVariationOption::count());

        $operator = Operator::where('username', 'kemas')->firstOrFail();
        $this->assertTrue(Hash::check('password123', $operator->password));

        $token = $operator->createToken('operator-mobile')->plainTextToken;
        $this->assertNotEmpty($token);
    }

    public function test_deleting_menu_preserves_historical_order_items_and_sales_summaries(): void
    {
        $this->seed(DatabaseSeeder::class);
        $menu = Menu::firstOrFail();

        $order = Order::create([
            'order_code' => 'ORD-TEST-001',
            'queue_number' => 1,
            'total_amount' => $menu->price,
            'status' => 'paid',
            'paid_at' => now(),
        ]);

        $orderItem = OrderItem::create([
            'order_id' => $order->id,
            'menu_id' => $menu->id,
            'menu_name' => $menu->name,
            'price' => $menu->price,
            'qty' => 1,
            'subtotal' => $menu->price,
        ]);

        $summary = SalesSummary::create([
            'menu_id' => $menu->id,
            'summary_date' => '2026-11-27',
            'qty_sold' => 1,
            'revenue' => $menu->price,
            'order_count' => 1,
        ]);

        $menu->delete();

        $orderItem->refresh();
        $summary->refresh();

        $this->assertNull($orderItem->menu_id);
        $this->assertEquals($menu->name, $orderItem->menu_name);
        $this->assertNull($summary->menu_id);
        $this->assertEquals($menu->price, $summary->revenue);
    }

    public function test_payment_stores_qr_string_and_enforces_unique_gateway_order_id(): void
    {
        $order1 = Order::create([
            'order_code' => 'ORD-PAY-001',
            'total_amount' => 25000,
            'status' => 'pending',
        ]);

        $order2 = Order::create([
            'order_code' => 'ORD-PAY-002',
            'total_amount' => 28000,
            'status' => 'pending',
        ]);

        $payment = Payment::create([
            'order_id' => $order1->id,
            'gateway_order_id' => 'MID-ORD-001',
            'qr_url' => 'https://api.sandbox.midtrans.com/v2/qris/MID-ORD-001/qr-code',
            'qr_string' => '00020101021226670016COM.NOBUBANK.WWW',
            'gross_amount' => 25000,
            'status' => 'pending',
        ]);

        $this->assertEquals('00020101021226670016COM.NOBUBANK.WWW', $payment->qr_string);

        $this->expectException(QueryException::class);

        Payment::create([
            'order_id' => $order2->id,
            'gateway_order_id' => 'MID-ORD-001',
            'gross_amount' => 28000,
            'status' => 'pending',
        ]);
    }

    public function test_sales_summaries_enforces_unique_menu_and_date(): void
    {
        $this->seed(DatabaseSeeder::class);
        $menu = Menu::firstOrFail();

        SalesSummary::create([
            'menu_id' => $menu->id,
            'summary_date' => '2026-11-27',
            'qty_sold' => 2,
            'revenue' => 50000,
            'order_count' => 2,
        ]);

        $this->expectException(QueryException::class);

        SalesSummary::create([
            'menu_id' => $menu->id,
            'summary_date' => '2026-11-27',
            'qty_sold' => 1,
            'revenue' => 25000,
            'order_count' => 1,
        ]);
    }

    public function test_audit_log_links_to_operator_and_casts_metadata(): void
    {
        $this->seed(DatabaseSeeder::class);
        $operator = Operator::where('username', 'kemas')->firstOrFail();

        $log = AuditLog::create([
            'operator_id' => $operator->id,
            'actor' => $operator->username,
            'action' => 'RESTOCK_MENU',
            'object_type' => 'menus',
            'object_id' => '1',
            'result' => 'SUCCESS',
            'metadata' => ['qty_added' => 5, 'stock_after' => 10],
            'occurred_at' => now(),
        ]);

        $log->refresh();

        $this->assertEquals($operator->id, $log->operator->id);
        $this->assertEquals(5, $log->metadata['qty_added']);
    }
}
