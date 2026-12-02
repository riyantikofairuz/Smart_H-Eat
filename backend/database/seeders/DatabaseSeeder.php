<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Menu;
use App\Models\MenuVariationGroup;
use App\Models\MenuVariationOption;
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
                'category' => 'Mie Tarempa Kering',
                'sort_order' => 0,
                'menus' => [
                    [
                        'name' => 'Mie Tarempa Kering Original',
                        'description' => 'Mie pipih khas Tarempa disajikan kering tanpa kuah, dengan taburan suwiran ikan tongkol gurih, tauge, dan bawang goreng renyah.',
                        'characteristic' => 'Kering',
                        'price' => 25000,
                        'spiciness' => 'Sedang',
                        'image_url' => 'assets/images/products/mie_tarempa_kering.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                        'groups' => [
                            [
                                'name' => 'Tingkat Kepedasan',
                                'is_required' => true,
                                'options' => [
                                    ['name' => 'Tidak Pedas', 'extra_price' => 0],
                                    ['name' => 'Sedang', 'extra_price' => 0],
                                    ['name' => 'Pedas Gurih', 'extra_price' => 0],
                                    ['name' => 'Ekstra Pedas Nampol', 'extra_price' => 2000],
                                ],
                            ],
                            [
                                'name' => 'Tambahan / Topping',
                                'is_required' => false,
                                'options' => [
                                    ['name' => 'Telur Dadar Rempah', 'extra_price' => 4000],
                                    ['name' => 'Kerupuk Kulit Renyah', 'extra_price' => 3000],
                                ],
                            ],
                        ],
                    ],
                    [
                        'name' => 'Mie Tarempa Kering Spesial',
                        'description' => 'Mie Tarempa kering lengkap dengan ekstra topping suwiran tongkol pedas dan telur.',
                        'characteristic' => 'Kering',
                        'price' => 30000,
                        'spiciness' => 'Pedas',
                        'image_url' => 'assets/images/products/mie_tarempa_kering_spesial.jpg',
                        'stock' => 8,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                        'groups' => [
                            [
                                'name' => 'Tingkat Kepedasan',
                                'is_required' => true,
                                'options' => [
                                    ['name' => 'Sedang', 'extra_price' => 0],
                                    ['name' => 'Ekstra Pedas Nampol', 'extra_price' => 2000],
                                ],
                            ],
                        ],
                    ],
                ],
            ],
            [
                'category' => 'Mie Tarempa Basah',
                'sort_order' => 1,
                'menus' => [
                    [
                        'name' => 'Mie Tarempa Basah Original',
                        'description' => 'Mie Tarempa dengan kuah merah kental gurih pedas khas Kepri berlimpah bumbu rempah dan suwiran ikan tongkol segar.',
                        'characteristic' => 'Basah',
                        'price' => 28000,
                        'spiciness' => 'Pedas',
                        'image_url' => 'assets/images/products/mie_tarempa_basah.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                        'groups' => [
                            [
                                'name' => 'Tingkat Kepedasan',
                                'is_required' => true,
                                'options' => [
                                    ['name' => 'Sedang', 'extra_price' => 0],
                                    ['name' => 'Pedas Sambal Ijo', 'extra_price' => 1000],
                                    ['name' => 'Super Pedas Rawit', 'extra_price' => 2000],
                                ],
                            ],
                        ],
                    ],
                    [
                        'name' => 'Mie Tarempa Basah Seafood',
                        'description' => 'Mie Tarempa kuah kental dipadukan udang dan cumi segar.',
                        'characteristic' => 'Basah',
                        'price' => 32000,
                        'spiciness' => 'Sedang',
                        'image_url' => 'assets/images/products/mie_tarempa_basah_seafood.jpg',
                        'stock' => 7,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                        'groups' => [
                            [
                                'name' => 'Tingkat Kepedasan',
                                'is_required' => true,
                                'options' => [
                                    ['name' => 'Sedang', 'extra_price' => 0],
                                    ['name' => 'Super Pedas Rawit', 'extra_price' => 2000],
                                ],
                            ],
                        ],
                    ],
                ],
            ],
            [
                'category' => 'Mie Tarempa Lembab',
                'sort_order' => 2,
                'menus' => [
                    [
                        'name' => 'Mie Tarempa Lembab Original',
                        'description' => 'Mie Tarempa bertekstur lembab dengan sedikit kuah kental gurih, orak-arik telur, dan suwiran ikan tongkol.',
                        'characteristic' => 'Lembab',
                        'price' => 27000,
                        'spiciness' => 'Sedang',
                        'image_url' => 'assets/images/products/mie_tarempa_lembab.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                        'groups' => [
                            [
                                'name' => 'Tingkat Kepedasan',
                                'is_required' => true,
                                'options' => [
                                    ['name' => 'Tidak Pedas', 'extra_price' => 0],
                                    ['name' => 'Sedang', 'extra_price' => 0],
                                    ['name' => 'Pedas Menggelegar', 'extra_price' => 2000],
                                ],
                            ],
                            [
                                'name' => 'Tambahan / Topping',
                                'is_required' => false,
                                'options' => [
                                    ['name' => 'Telur Mata Sapi', 'extra_price' => 4000],
                                    ['name' => 'Bakso Ikan', 'extra_price' => 5000],
                                ],
                            ],
                        ],
                    ],
                ],
            ],
            [
                'category' => 'Mie Tarempa Goreng',
                'sort_order' => 3,
                'menus' => [
                    [
                        'name' => 'Mie Tarempa Goreng',
                        'description' => 'Mie Tarempa digoreng dengan bumbu spesial kecap gurih wangi wok-hei, disajikan dengan suwiran tongkol, acar mentimun, dan kerupuk.',
                        'characteristic' => 'Kering',
                        'price' => 26000,
                        'spiciness' => 'Tidak Pedas',
                        'image_url' => 'assets/menu/mie_tarempa_goreng.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                        'groups' => [
                            [
                                'name' => 'Pilihan Sambal & Jeruk',
                                'is_required' => false,
                                'options' => [
                                    ['name' => 'Ekstra Sambal Rawit Hijau', 'extra_price' => 1500],
                                    ['name' => 'Jeruk Nipis Segar', 'extra_price' => 1000],
                                ],
                            ],
                        ],
                    ],
                ],
            ],
            [
                'category' => 'Mie Tarempa Rebus',
                'sort_order' => 4,
                'menus' => [
                    [
                        'name' => 'Mie Tarempa Rebus',
                        'description' => 'Mie Tarempa dalam kuah kaldu ikan bening segar nan gurih, disajikan hangat dengan sawi hijau, telur, dan irisan cabai rawit.',
                        'characteristic' => 'Rebus',
                        'price' => 28000,
                        'spiciness' => 'Sedang',
                        'image_url' => 'assets/menu/mie_tarempa_rebus.jpg',
                        'stock' => 10,
                        'max_slot' => 10,
                        'min_stock_threshold' => 2,
                        'groups' => [
                            [
                                'name' => 'Tingkat Kepedasan',
                                'is_required' => true,
                                'options' => [
                                    ['name' => 'Tidak Pedas', 'extra_price' => 0],
                                    ['name' => 'Sedang', 'extra_price' => 0],
                                    ['name' => 'Pedas Cabai Rawit', 'extra_price' => 1500],
                                ],
                            ],
                        ],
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
                $menu = Menu::updateOrCreate(
                    ['name' => $menuData['name']],
                    [
                        'category_id' => $category->id,
                        'description' => $menuData['description'],
                        'characteristic' => $menuData['characteristic'],
                        'price' => $menuData['price'],
                        'spiciness' => $menuData['spiciness'],
                        'image_url' => $menuData['image_url'],
                        'stock' => $menuData['stock'],
                        'max_slot' => $menuData['max_slot'],
                        'min_stock_threshold' => $menuData['min_stock_threshold'],
                        'is_active' => true,
                    ]
                );

                foreach ($menuData['groups'] as $groupData) {
                    $group = MenuVariationGroup::updateOrCreate(
                        [
                            'menu_id' => $menu->id,
                            'name' => $groupData['name'],
                        ],
                        [
                            'is_required' => $groupData['is_required'],
                        ]
                    );

                    foreach ($groupData['options'] as $optionData) {
                        MenuVariationOption::updateOrCreate(
                            [
                                'group_id' => $group->id,
                                'name' => $optionData['name'],
                            ],
                            [
                                'extra_price' => $optionData['extra_price'],
                            ]
                        );
                    }
                }
            }
        }

        $promotions = [
            [
                'title' => 'Screensaver Utama Smart H-EAT',
                'media_type' => 'video',
                'video_url' => 'assets/gemini_generated_video_c5b99b1c.mp4',
                'display_order' => 0,
                'is_active' => true,
            ],
            [
                'title' => 'Promo Spesial Mie Tarempa Hangat',
                'media_type' => 'image',
                'video_url' => 'assets/images/banners/banner_1.jpg',
                'display_order' => 1,
                'is_active' => true,
            ],
            [
                'title' => 'Praktis Pesan Langsung Bayar QRIS',
                'media_type' => 'image',
                'video_url' => 'assets/images/banners/banner_2.jpg',
                'display_order' => 2,
                'is_active' => true,
            ],
            [
                'title' => 'Sajian Panas Siap dalam Hitungan Menit',
                'media_type' => 'image',
                'video_url' => 'assets/images/banners/banner_3.jpg',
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
