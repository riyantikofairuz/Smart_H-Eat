<?php

namespace App\Http\Controllers\Api\Operator;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Category;
use App\Models\Menu;
use App\Models\Operator;
use App\Models\RestockLog;
use App\Services\Payment\PaymentException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class OperatorCatalogController extends Controller
{
    public function categories(): JsonResponse
    {
        $categories = Category::where('is_active', true)
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get()
            ->values()
            ->map(fn (Category $cat, int $idx) => [
                'id' => $cat->id,
                'category_id' => $cat->id,
                'name' => $cat->name,
                'order' => $cat->sort_order ?? $idx,
                'is_active' => $cat->is_active,
            ]);

        return response()->json([
            'success' => true,
            'data' => $categories,
        ]);
    }

    public function syncCategories(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'categories' => ['present', 'array'],
            'categories.*.id' => ['nullable', 'integer'],
            'categories.*.name' => ['required', 'string', 'max:255'],
            'categories.*.order' => ['nullable', 'integer'],
        ]);

        $names = collect($validated['categories'])
            ->map(fn ($c) => mb_strtolower(trim($c['name'])));

        if ($names->count() !== $names->unique()->count()) {
            throw new PaymentException(
                'Nama kategori tidak boleh kembar.',
                422,
                'DUPLICATE_CATEGORY'
            );
        }

        $operator = $this->resolveOperator($request);

        DB::transaction(function () use ($validated, $operator) {
            $incomingIds = collect($validated['categories'])
                ->pluck('id')
                ->filter(fn ($id) => (int) $id > 0)
                ->map(fn ($id) => (int) $id)
                ->all();

            $removed = Category::where('is_active', true)
                ->whereNotIn('id', $incomingIds)
                ->get();

            foreach ($removed as $category) {
                if ($category->menus()->where('is_active', true)->exists()) {
                    throw new PaymentException(
                        "Kategori '{$category->name}' tidak dapat dihapus karena masih dipakai oleh menu aktif.",
                        422,
                        'CATEGORY_IN_USE'
                    );
                }

                if ($category->menus()->exists()) {
                    $category->update(['is_active' => false]);
                } else {
                    $category->delete();
                }
            }

            foreach ($validated['categories'] as $idx => $catData) {
                $id = isset($catData['id']) ? (int) $catData['id'] : 0;
                $payload = [
                    'name' => trim($catData['name']),
                    'sort_order' => $catData['order'] ?? $idx,
                    'is_active' => true,
                ];

                $existing = $id > 0
                    ? Category::where('is_active', true)->find($id)
                    : null;

                if ($existing) {
                    $existing->update($payload);
                } else {
                    Category::updateOrCreate(
                        ['name' => $payload['name']],
                        $payload
                    );
                }
            }

            AuditLog::create([
                'operator_id' => $operator?->id,
                'actor' => $operator?->username ?? 'OPERATOR',
                'action' => 'CATEGORIES_SYNCED',
                'object_type' => 'categories',
                'object_id' => null,
                'result' => 'SUCCESS',
                'metadata' => ['count' => count($validated['categories'])],
                'occurred_at' => now(),
            ]);
        });

        return $this->categories();
    }

    public function menus(): JsonResponse
    {
        $menus = Menu::with('category')
            ->where('is_active', true)
            ->orderBy('id')
            ->get()
            ->map(fn (Menu $menu) => $this->formatMenu($menu));

        return response()->json([
            'success' => true,
            'data' => $menus,
        ]);
    }

    public function storeMenu(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'category_id' => ['required', 'integer', 'exists:categories,id'],
            'name' => [
                'required',
                'string',
                'max:255',
                Rule::unique('menus', 'name')->where('is_active', true),
            ],
            'description' => ['nullable', 'string'],
            'price' => ['sometimes', 'integer', 'min:0'],
            'image_url' => ['nullable', 'string', 'max:255'],
            'stock' => ['sometimes', 'integer', 'min:0', 'max:100'],
            'max_slot' => ['sometimes', 'integer', 'min:1', 'max:100'],
            'min_stock_threshold' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $operator = $this->resolveOperator($request);

        $menu = DB::transaction(function () use ($validated, $operator) {
            $maxSlot = (int) ($validated['max_slot'] ?? 10);
            $initialStock = min($maxSlot, (int) ($validated['stock'] ?? 0));

            $menu = Menu::create([
                'category_id' => (int) $validated['category_id'],
                'name' => trim($validated['name']),
                'description' => $validated['description'] ?? 'Sajian hangat khas Smart H-EAT.',
                'price' => (int) ($validated['price'] ?? 30000),
                'image_url' => $validated['image_url'] ?? null,
                'stock' => $initialStock,
                'max_slot' => $maxSlot,
                'min_stock_threshold' => (int) ($validated['min_stock_threshold'] ?? 2),
                'is_active' => (bool) ($validated['is_active'] ?? true),
            ]);

            if ($initialStock > 0 && $operator) {
                RestockLog::create([
                    'menu_id' => $menu->id,
                    'operator_id' => $operator->id,
                    'qty_added' => $initialStock,
                    'stock_before' => 0,
                    'stock_after' => $initialStock,
                    'note' => 'Stok awal penambahan menu baru',
                ]);
            }

            AuditLog::create([
                'operator_id' => $operator?->id,
                'actor' => $operator?->username ?? 'OPERATOR',
                'action' => 'MENU_CREATED',
                'object_type' => 'menus',
                'object_id' => (string) $menu->id,
                'result' => 'SUCCESS',
                'metadata' => [
                    'name' => $menu->name,
                    'price' => $menu->price,
                    'initial_stock' => $initialStock,
                ],
                'occurred_at' => now(),
            ]);

            return $menu->fresh('category');
        });

        return response()->json([
            'success' => true,
            'message' => 'Menu berhasil ditambahkan.',
            'data' => $this->formatMenu($menu),
        ], 201);
    }

    public function updateMenu(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'category_id' => ['sometimes', 'integer', 'exists:categories,id'],
            'name' => [
                'sometimes',
                'string',
                'max:255',
                Rule::unique('menus', 'name')->where('is_active', true)->ignore($id),
            ],
            'description' => ['nullable', 'string'],
            'price' => ['sometimes', 'integer', 'min:0'],
            'image_url' => ['nullable', 'string', 'max:255'],
            'stock' => ['sometimes', 'integer', 'min:0', 'max:100'],
            'max_slot' => ['sometimes', 'integer', 'min:1', 'max:100'],
            'min_stock_threshold' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $operator = $this->resolveOperator($request);

        $menu = DB::transaction(function () use ($id, $validated, $operator) {
            $menu = Menu::lockForUpdate()->findOrFail($id);
            $maxSlot = (int) ($validated['max_slot'] ?? $menu->max_slot ?? 10);
            $stockBefore = (int) $menu->stock;
            $stockAfter = array_key_exists('stock', $validated)
                ? min($maxSlot, (int) $validated['stock'])
                : $stockBefore;

            $menu->update([
                'category_id' => $validated['category_id'] ?? $menu->category_id,
                'name' => isset($validated['name']) ? trim($validated['name']) : $menu->name,
                'description' => array_key_exists('description', $validated)
                    ? $validated['description']
                    : $menu->description,
                'price' => $validated['price'] ?? $menu->price,
                'image_url' => array_key_exists('image_url', $validated)
                    ? $validated['image_url']
                    : $menu->image_url,
                'stock' => $stockAfter,
                'max_slot' => $maxSlot,
                'min_stock_threshold' => $validated['min_stock_threshold'] ?? $menu->min_stock_threshold,
                'is_active' => $validated['is_active'] ?? $menu->is_active,
            ]);

            if ($stockAfter > $stockBefore && $operator) {
                RestockLog::create([
                    'menu_id' => $menu->id,
                    'operator_id' => $operator->id,
                    'qty_added' => $stockAfter - $stockBefore,
                    'stock_before' => $stockBefore,
                    'stock_after' => $stockAfter,
                    'note' => 'Penambahan stok melalui pembaruan menu',
                ]);
            }

            AuditLog::create([
                'operator_id' => $operator?->id,
                'actor' => $operator?->username ?? 'OPERATOR',
                'action' => 'MENU_UPDATED',
                'object_type' => 'menus',
                'object_id' => (string) $menu->id,
                'result' => 'SUCCESS',
                'metadata' => [
                    'name' => $menu->name,
                    'stock_before' => $stockBefore,
                    'stock_after' => $stockAfter,
                ],
                'occurred_at' => now(),
            ]);

            return $menu->fresh('category');
        });

        return response()->json([
            'success' => true,
            'message' => 'Menu berhasil diperbarui.',
            'data' => $this->formatMenu($menu),
        ]);
    }

    public function destroyMenu(Request $request, int $id): JsonResponse
    {
        $operator = $this->resolveOperator($request);

        DB::transaction(function () use ($id, $operator) {
            $menu = Menu::lockForUpdate()->findOrFail($id);
            $deletedName = $menu->name;

            if ($menu->orders()->exists()) {
                $menu->update(['is_active' => false]);
            } else {
                $menu->delete();
            }

            AuditLog::create([
                'operator_id' => $operator?->id,
                'actor' => $operator?->username ?? 'OPERATOR',
                'action' => 'MENU_DELETED',
                'object_type' => 'menus',
                'object_id' => (string) $id,
                'result' => 'SUCCESS',
                'metadata' => ['name' => $deletedName],
                'occurred_at' => now(),
            ]);
        });

        return response()->json([
            'success' => true,
            'message' => 'Menu berhasil dihapus.',
        ]);
    }

    public function restockMenu(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'qty_added' => ['required', 'integer', 'min:1', 'max:100'],
            'note' => ['nullable', 'string', 'max:500'],
        ]);

        $operator = $this->resolveOperator($request);
        if (! $operator) {
            throw new PaymentException('Sesi operator tidak valid.', 403, 'FORBIDDEN');
        }

        $menu = DB::transaction(function () use ($id, $validated, $operator) {
            $menu = Menu::lockForUpdate()->findOrFail($id);
            $maxSlot = (int) ($menu->max_slot ?: 10);
            $before = (int) $menu->stock;
            $added = (int) $validated['qty_added'];
            $after = min($maxSlot, $before + $added);

            if ($after === $before) {
                throw new PaymentException(
                    "Stok slot mesin sudah penuh (maksimal {$maxSlot} porsi).",
                    422,
                    'SLOT_FULL'
                );
            }

            $actualAdded = $after - $before;
            $menu->update(['stock' => $after]);

            RestockLog::create([
                'menu_id' => $menu->id,
                'operator_id' => $operator->id,
                'qty_added' => $actualAdded,
                'stock_before' => $before,
                'stock_after' => $after,
                'note' => $validated['note'] ?? 'Restock rutin tray mesin',
            ]);

            AuditLog::create([
                'operator_id' => $operator->id,
                'actor' => $operator->username,
                'action' => 'MENU_RESTOCKED',
                'object_type' => 'menus',
                'object_id' => (string) $menu->id,
                'result' => 'SUCCESS',
                'metadata' => [
                    'qty_added' => $actualAdded,
                    'stock_before' => $before,
                    'stock_after' => $after,
                ],
                'occurred_at' => now(),
            ]);

            return $menu->fresh('category');
        });

        return response()->json([
            'success' => true,
            'message' => 'Stok menu berhasil ditambah.',
            'data' => $this->formatMenu($menu),
        ]);
    }

    public function restockLogs(): JsonResponse
    {
        $logs = RestockLog::with(['menu', 'operator'])
            ->latest('id')
            ->limit(50)
            ->get()
            ->map(fn (RestockLog $log) => [
                'restock_log_id' => $log->id,
                'menu_id' => $log->menu_id,
                'menu_name' => $log->menu?->name ?? 'Menu Terhapus',
                'operator_id' => $log->operator_id,
                'operator_name' => $log->operator?->name ?? 'Operator',
                'qty_added' => $log->qty_added,
                'stock_before' => $log->stock_before,
                'stock_after' => $log->stock_after,
                'note' => $log->note ?? '',
                'created_at' => $log->created_at?->toIso8601String(),
            ]);

        return response()->json([
            'success' => true,
            'data' => $logs,
        ]);
    }

    private function resolveOperator(Request $request): ?Operator
    {
        $user = $request->user();

        return $user instanceof Operator ? $user : null;
    }

    private function formatMenu(Menu $menu): array
    {
        $maxSlot = (int) ($menu->max_slot ?: 10);

        return [
            'id' => $menu->id,
            'menu_id' => $menu->id,
            'category_id' => $menu->category_id,
            'category_name' => $menu->category?->name ?? '',
            'name' => $menu->name,
            'description' => $menu->description,
            'price' => $menu->price,
            'image_url' => $menu->image_url,
            'stock' => $menu->stock,
            'slot_capacity' => $maxSlot,
            'max_slot' => $maxSlot,
            'min_stock' => $menu->min_stock_threshold,
            'min_stock_threshold' => $menu->min_stock_threshold,
            'is_low_stock' => $menu->stock <= $menu->min_stock_threshold,
            'is_active' => $menu->is_active,
        ];
    }
}
