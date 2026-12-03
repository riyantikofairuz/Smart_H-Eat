<?php

namespace Tests\Feature;

use App\Models\Menu;
use App\Services\Payment\PaymentOrchestratorService;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class OperatorApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'midtrans.is_production' => false,
            'midtrans.mock_mode' => true,
            'midtrans.expiry_minutes' => 5,
        ]);

        $this->seed(DatabaseSeeder::class);
    }

    public function test_operator_login_sanctum_protection_and_logout(): void
    {
        $this->getJson('/api/v1/operator/menus')->assertStatus(401);

        $badLogin = $this->postJson('/api/v1/operator/login', [
            'username' => 'kemas',
            'password' => 'wrong-password',
        ]);
        $badLogin->assertStatus(401)->assertJsonPath('success', false);

        $login = $this->postJson('/api/v1/operator/login', [
            'username' => 'kemas',
            'password' => 'password123',
        ]);

        $login->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.username', 'kemas');

        $token = $login->json('data.token');
        $this->assertNotEmpty($token);

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/v1/operator/menus')
            ->assertOk()
            ->assertJsonCount(7, 'data');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/v1/operator/logout')
            ->assertOk();
    }

    public function test_operator_can_manage_categories_menus_and_restock_logs(): void
    {
        $token = $this->loginToken();
        $headers = ['Authorization' => "Bearer {$token}"];

        $categoriesRes = $this->withHeaders($headers)->getJson('/api/v1/operator/categories');
        $categoriesRes->assertOk();
        $existingCategories = $categoriesRes->json('data');
        $existingCategories[] = ['id' => 0, 'name' => 'Mie Tarempa Spesial'];

        $syncRes = $this->withHeaders($headers)->putJson('/api/v1/operator/categories/sync', [
            'categories' => $existingCategories,
        ]);
        $syncRes->assertOk()->assertJsonCount(6, 'data');

        $newCategoryId = collect($syncRes->json('data'))
            ->firstWhere('name', 'Mie Tarempa Spesial')['id'];

        $createMenu = $this->withHeaders($headers)->postJson('/api/v1/operator/menus', [
            'category_id' => $newCategoryId,
            'name' => 'Mie Tarempa Goreng Spesial',
            'characteristic' => 'Kering',
            'spiciness' => 'Pedas',
            'price' => 29000,
            'stock' => 6,
            'max_slot' => 10,
        ]);
        $createMenu->assertCreated()
            ->assertJsonPath('data.name', 'Mie Tarempa Goreng Spesial')
            ->assertJsonPath('data.stock', 6);

        $newMenuId = $createMenu->json('data.menu_id');

        $restock = $this->withHeaders($headers)->postJson("/api/v1/operator/menus/{$newMenuId}/restock", [
            'qty_added' => 3,
            'note' => 'Restock sore hari',
        ]);
        $restock->assertOk()->assertJsonPath('data.stock', 9);

        $logs = $this->withHeaders($headers)->getJson('/api/v1/operator/restock-logs');
        $logs->assertOk()->assertJsonPath('data.0.qty_added', 3);
    }

    public function test_paid_customer_qris_order_reflects_in_operator_sales_report(): void
    {
        $token = $this->loginToken();
        $headers = ['Authorization' => "Bearer {$token}"];

        $menu = Menu::with('variationGroups.variationOptions')
            ->where('name', 'Mie Tarempa Kering Original')
            ->firstOrFail();
        $reqOpt = $menu->variationGroups->firstWhere('is_required', true)->variationOptions->first();

        $orchestrator = app(PaymentOrchestratorService::class);
        $order = $orchestrator->checkout([
            [
                'menu_id' => $menu->id,
                'qty' => 2,
                'variation_option_ids' => [$reqOpt->id],
            ],
        ]);
        $orchestrator->applyGatewayStatus($order->order_code, 'settlement', 'accept', 'TEST');

        $dailyReport = $this->withHeaders($headers)
            ->getJson('/api/v1/operator/reports/sales?period=daily');

        $dailyReport->assertOk()
            ->assertJsonPath('data.total_portions', 2)
            ->assertJsonPath('data.total_revenue', 50000)
            ->assertJsonPath('data.menu_sales.0.menu_name', 'Mie Tarempa Kering Original')
            ->assertJsonPath('data.menu_sales.0.portions_sold', 2);

        $ordersList = $this->withHeaders($headers)->getJson('/api/v1/operator/orders');
        $ordersList->assertOk()
            ->assertJsonPath('data.0.order_code', $order->order_code)
            ->assertJsonPath('data.0.queue_number', 'A-01');
    }

    private function loginToken(): string
    {
        return (string) $this->postJson('/api/v1/operator/login', [
            'username' => 'kemas',
            'password' => 'password123',
        ])->json('data.token');
    }
}
