<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Menu;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class MenuController extends Controller
{
    /** Daftar menu aktif (publik, dipakai kiosk customer & layar operator). */
    public function index()
    {
        $menus = Menu::with(['category', 'variationGroups.variationOptions'])
            ->where('is_active', true)
            ->orderBy('id')
            ->get()
            ->map(fn (Menu $m) => $this->format($m));

        return response()->json(['success' => true, 'data' => $menus]);
    }

    /** Tambah menu (wajib login operator). */
    public function store(Request $request)
    {
        $data = $request->validate($this->rules());

        $menu = Menu::create($this->withDefaults($data));
        $menu->load(['category', 'variationGroups.variationOptions']);

        return response()->json(['success' => true, 'data' => $this->format($menu)], 201);
    }

    /** Ubah menu (wajib login operator). */
    public function update(Request $request, Menu $menu)
    {
        $data = $request->validate($this->rules($menu->id));

        $menu->update($this->withDefaults($data, $menu));
        $menu->load(['category', 'variationGroups.variationOptions']);

        return response()->json(['success' => true, 'data' => $this->format($menu)]);
    }

    /**
     * Hapus menu (wajib login operator).
     * Menu yang sudah pernah dipesan hanya "diarsipkan" (is_active = false)
     * supaya riwayat pesanan & laporan penjualan tidak ikut terhapus.
     */
    public function destroy(Menu $menu)
    {
        if ($menu->orderItems()->exists()) {
            $menu->update(['is_active' => false]);
        } else {
            $menu->delete();
        }

        return response()->json(['success' => true]);
    }

    private function rules(?int $ignoreId = null): array
    {
        return [
            'category_id'         => 'required|integer|exists:categories,id',
            'name'                => [
                'required', 'string', 'max:255',
                Rule::unique('menus', 'name')->where('is_active', true)->ignore($ignoreId),
            ],
            'description'         => 'nullable|string',
            'characteristic'      => 'nullable|string|max:255',
            'price'               => 'required|integer|min:0',
            'spiciness'           => 'nullable|string|max:50',
            'image_url'           => 'nullable|string|max:255',
            'stock'               => 'nullable|integer|min:0|max:10',
            'max_slot'            => 'nullable|integer|min:1|max:10',
            'min_stock_threshold' => 'nullable|integer|min:0',
        ];
    }

    private function withDefaults(array $data, ?Menu $existing = null): array
    {
        return array_merge([
            'spiciness'           => $existing?->spiciness ?? 'Tidak Pedas',
            'stock'               => $existing?->stock ?? 0,
            'max_slot'            => $existing?->max_slot ?? 10,
            'min_stock_threshold' => $existing?->min_stock_threshold ?? 2,
        ], array_filter($data, fn ($v) => $v !== null));
    }

    /** Bentuk JSON yang dibaca MenuModel.fromJson di Flutter. */
    private function format(Menu $m): array
    {
        return [
            'id'                  => $m->id,
            'menu_id'             => $m->id,
            'category_id'         => $m->category_id,
            'category_name'       => $m->category?->name,
            'name'                => $m->name,
            'description'         => $m->description,
            'characteristic'      => $m->characteristic,
            'price'               => $m->price,
            'spiciness'           => $m->spiciness,
            'image_url'           => $m->image_url,
            'stock'               => $m->stock,
            'max_slot'            => $m->max_slot,
            'min_stock_threshold' => $m->min_stock_threshold,
            'is_active'           => $m->is_active,
            'variation_groups'    => $m->variationGroups->map(fn ($g) => [
                'id'          => $g->id,
                'name'        => $g->name,
                'is_required' => $g->is_required,
                'options'     => $g->variationOptions->map(fn ($o) => [
                    'id'          => $o->id,
                    'name'        => $o->name,
                    'extra_price' => $o->extra_price,
                ])->values(),
            ])->values(),
        ];
    }
}