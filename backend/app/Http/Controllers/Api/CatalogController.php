<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Promotion;
use Illuminate\Http\JsonResponse;

class CatalogController extends Controller
{
    public function promotions(): JsonResponse
    {
        $promotions = Promotion::where('is_active', true)
            ->orderBy('display_order')
            ->orderBy('id')
            ->get()
            ->map(fn (Promotion $promo) => [
                'id' => $promo->id,
                'title' => $promo->title,
                'media_type' => $promo->media_type,
                'media_url' => $promo->video_url,
                'video_url' => $promo->video_url,
                'display_order' => $promo->display_order,
            ]);

        return response()->json([
            'success' => true,
            'data' => $promotions,
        ]);
    }

    public function catalog(): JsonResponse
    {
        $categories = Category::where('is_active', true)
            ->with([
                'menus' => fn ($query) => $query
                    ->where('is_active', true)
                    ->orderBy('id'),
            ])
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get()
            ->map(fn (Category $category) => [
                'id' => $category->id,
                'name' => $category->name,
                'order' => $category->sort_order,
                'menus' => $category->menus->map(fn ($menu) => [
                    'id' => $menu->id,
                    'category_id' => $menu->category_id,
                    'category_name' => $category->name,
                    'name' => $menu->name,
                    'description' => $menu->description,
                    'price' => $menu->price,
                    'image_url' => $menu->image_url,
                    'stock' => $menu->stock,
                    'max_slot' => $menu->max_slot,
                    'min_stock_threshold' => $menu->min_stock_threshold,
                    'is_available' => $menu->stock > 0,
                ])->values(),
            ]);

        return response()->json([
            'success' => true,
            'data' => [
                'categories' => $categories,
            ],
        ]);
    }
}
