<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CategoryController extends Controller
{
    /** Daftar kategori aktif (publik). */
    public function index()
    {
        return response()->json(['success' => true, 'data' => $this->listing()]);
    }

    /**
     * Simpan seluruh daftar kategori sekaligus (wajib login operator).
     * - id kosong        -> kategori baru
     * - id ada           -> ubah nama / urutan
     * - id tidak dikirim -> kategori dihapus
     */
    public function sync(Request $request)
    {
        $data = $request->validate([
            'categories'         => 'present|array',
            'categories.*.id'    => 'nullable|integer',
            'categories.*.name'  => 'required|string|max:255',
            'categories.*.order' => 'nullable|integer',
        ]);

        $names = collect($data['categories'])
            ->map(fn ($c) => mb_strtolower(trim($c['name'])));

        if ($names->count() !== $names->unique()->count()) {
            return response()->json([
                'success' => false,
                'message' => 'Nama kategori tidak boleh kembar.',
            ], 422);
        }

        DB::transaction(function () use ($data) {
            $incomingIds = collect($data['categories'])->pluck('id')->filter()->all();

            // 1) Hapus kategori yang tidak ada lagi di daftar
            $removed = Category::where('is_active', true)
                ->whereNotIn('id', $incomingIds)
                ->get();

            foreach ($removed as $category) {
                if ($category->menus()->where('is_active', true)->exists()) {
                    abort(response()->json([
                        'success' => false,
                        'message' => "Kategori \"{$category->name}\" masih dipakai oleh menu aktif.",
                    ], 422));
                }

                if ($category->menus()->exists()) {
                    // Masih punya menu arsip (ada riwayat pesanan) -> sembunyikan saja
                    $category->update(['is_active' => false]);
                } else {
                    $category->delete();
                }
            }

            // 2) Tambah / ubah sisanya
            foreach ($data['categories'] as $i => $row) {
                $payload = [
                    'name'       => trim($row['name']),
                    'sort_order' => $row['order'] ?? $i,
                    'is_active'  => true,
                ];

                $existing = !empty($row['id'])
                    ? Category::where('is_active', true)->find($row['id'])
                    : null;

                if ($existing) {
                    $existing->update($payload);
                } else {
                    Category::create($payload);
                }
            }
        });

        return response()->json(['success' => true, 'data' => $this->listing()]);
    }

    private function listing()
    {
        return Category::where('is_active', true)
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get()
            ->map(fn (Category $c) => [
                'id'          => $c->id,
                'category_id' => $c->id,
                'name'        => $c->name,
                'order'       => $c->sort_order,
                'is_active'   => $c->is_active,
            ])
            ->values();
    }
}
