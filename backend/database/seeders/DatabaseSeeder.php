<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Menu;
use App\Models\Operator;
use App\Models\Promotion;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        Operator::updateOrCreate(
            ['username' => 'kemas'],
            [
                'name' => 'Pak Kemas',
                'password' => 'password123',
            ]
        );

        Operator::updateOrCreate(
            ['username' => 'admin'],
            [
                'name' => 'Administrator',
                'password' => 'admin123',
            ]
        );

        $catalog = [
            [
                'category' => 'Nasi & Lontong',
                'sort_order' => 0,
                'menus' => [
                    [
                        'name' => 'Nasi Uduk',
                        'description' => '1 piring (350 g): nasi + bihun + orek + telur iris.',
                        'price' => 18000,
                        'image_url' => 'assets/images/menu/nasi-uduk.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Nasi Goreng',
                        'description' => '1 porsi (±200 g) nasi goreng hangat siap saji.',
                        'price' => 20000,
                        'image_url' => 'assets/images/menu/nasi-goreng.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Bubur Ayam',
                        'description' => '1 mangkok bubur ayam hangat gurih.',
                        'price' => 15000,
                        'image_url' => 'assets/images/menu/bubur-ayam.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Nasi',
                        'description' => '1 piring (250 g) nasi putih hangat.',
                        'price' => 6000,
                        'image_url' => 'assets/images/menu/nasi-putih.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Lontong Sayur',
                        'description' => '1 porsi lengkap (lontong + sayur + telur + kerupuk).',
                        'price' => 18000,
                        'image_url' => 'assets/images/menu/lontong-sayur.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Nasi Padang Ayam Pop',
                        'description' => '1 bungkus (nasi + ayam pop + sayur + sambal).',
                        'price' => 25000,
                        'image_url' => 'assets/images/menu/nasi-padang-ayam-pop.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                ],
            ],
            [
                'category' => 'Sup & Berkuah',
                'sort_order' => 1,
                'menus' => [
                    [
                        'name' => 'Sup Tahu Telur',
                        'description' => '1 mangkuk sedang sup hangat.',
                        'price' => 15000,
                        'image_url' => 'assets/images/menu/sup-tahu-telur.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Soto Ayam Bening',
                        'description' => '1 porsi (400 g) soto ayam kuah bening segar.',
                        'price' => 20000,
                        'image_url' => 'assets/images/menu/soto-ayam-bening.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Bakso Sapi Kuah (Tanpa Mie)',
                        'description' => '1 mangkuk (5 butir bakso halus + kuah + sayur).',
                        'price' => 22000,
                        'image_url' => 'assets/images/menu/bakso-sapi.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Rawon Daging Sapi',
                        'description' => '1 mangkuk (daging + kuah + tauge).',
                        'price' => 28000,
                        'image_url' => 'assets/images/menu/rawon-daging.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Sayur Sop',
                        'description' => '1 mangkuk sedang sayur sop segar hangat.',
                        'price' => 12000,
                        'image_url' => 'assets/images/menu/sayur-sop.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                ],
            ],
            [
                'category' => 'Mie & Tumisan',
                'sort_order' => 2,
                'menus' => [
                    [
                        'name' => 'Bihun Goreng Sayur',
                        'description' => '1 porsi (200 g) bihun goreng sayur hangat.',
                        'price' => 16000,
                        'image_url' => 'assets/images/menu/bihun-goreng-sayur.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Mie Ayam',
                        'description' => '1 mangkok standar lengkap.',
                        'price' => 18000,
                        'image_url' => 'assets/images/menu/mie-ayam.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Capcay Goreng / Kuah (Ayam)',
                        'description' => '1 porsi piring makan (tanpa nasi).',
                        'price' => 20000,
                        'image_url' => 'assets/images/menu/capcay.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                ],
            ],
            [
                'category' => 'Lauk & Camilan',
                'sort_order' => 3,
                'menus' => [
                    [
                        'name' => 'Lemper Ayam',
                        'description' => '1 bungkus daun pisang.',
                        'price' => 8000,
                        'image_url' => 'assets/images/menu/lemper-ayam.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Ayam Geprek',
                        'description' => '1 potong dada + sambal (tanpa nasi).',
                        'price' => 18000,
                        'image_url' => 'assets/images/menu/ayam-geprek.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Ayam Bakar Taliwang',
                        'description' => '1 potong (paha/dada besar) (tanpa nasi).',
                        'price' => 24000,
                        'image_url' => 'assets/images/menu/ayam-bakar-taliwang.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Ayam Goreng',
                        'description' => '1 potong (±85 g daging + kulit, tanpa tulang) (tanpa nasi).',
                        'price' => 16000,
                        'image_url' => 'assets/images/menu/ayam-goreng.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Dendeng Balado Basah',
                        'description' => '1 potong lebar (±100 g) (tanpa nasi).',
                        'price' => 26000,
                        'image_url' => 'assets/images/menu/dendeng-balado.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                    [
                        'name' => 'Pecel Lele',
                        'description' => '1 ekor lele + sambal + lalap (tanpa nasi).',
                        'price' => 17000,
                        'image_url' => 'assets/images/menu/pecel-lele.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                    ],
                ],
            ],
        ];

        foreach ($catalog as $categoryData) {
            $category = Category::updateOrCreate(
                ['name' => $categoryData['category']],
                [
                    'sort_order' => $categoryData['sort_order'],
                    'is_active' => true,
                ]
            );

            foreach ($categoryData['menus'] as $menuData) {
                Menu::updateOrCreate(
                    ['name' => $menuData['name']],
                    [
                        'category_id' => $category->id,
                        'description' => $menuData['description'],
                        'price' => $menuData['price'],
                        'image_url' => $menuData['image_url'],
                        'stock' => $menuData['stock'],
                        'max_slot' => $menuData['max_slot'],
                        'min_stock_threshold' => $menuData['min_stock_threshold'],
                        'is_active' => true,
                    ]
                );
            }
        }

        $promotions = [
            [
                'title' => 'Screensaver Utama Smart H-EAT',
                'media_type' => 'video',
                'video_url' => 'assets/video_promotion.mp4',
                'display_order' => 0,
                'is_active' => true,
            ],
            [
                'title' => 'Promo Spesial Sajian Hangat Pilihan',
                'media_type' => 'image',
                'video_url' => 'assets/images/menu/nasi-goreng.jpg',
                'display_order' => 1,
                'is_active' => true,
            ],
            [
                'title' => 'Praktis Pesan Langsung Bayar QRIS',
                'media_type' => 'image',
                'video_url' => 'assets/images/menu/ayam-bakar-taliwang.jpg',
                'display_order' => 2,
                'is_active' => true,
            ],
            [
                'title' => 'Sajian Panas Siap dalam Hitungan Menit',
                'media_type' => 'image',
                'video_url' => 'assets/images/menu/soto-ayam-bening.jpg',
                'display_order' => 3,
                'is_active' => true,
            ],
        ];

        foreach ($promotions as $promo) {
            Promotion::updateOrCreate(
                ['title' => $promo['title']],
                $promo
            );
        }
    }
}
