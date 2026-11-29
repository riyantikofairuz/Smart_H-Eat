<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use App\Models\Category;
use App\Models\Menu;
use App\Models\MenuVariationGroup;
use App\Models\MenuVariationOption;
use App\Models\Operator;

class DatabaseSeeder extends Seeder
{

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        // --- Operator ---
        Operator::firstOrCreate(
            ['username' => 'kemas'],
            ['name' => 'Pak Kemas', 'password' => 'password123']
        );

        // --- Kategori ---
        $categoryNames = [
            'Mie Tarempa Kering',
            'Mie Tarempa Basah',
            'Mie Tarempa Lembab',
            'Mie Tarempa Goreng',
            'Mie Tarempa Rebus',
        ];

        $categoryIds = [];
        foreach ($categoryNames as $i => $name) {
            $category = Category::firstOrCreate(
                ['name' => $name],
                ['sort_order' => $i, 'is_active' => true]
            );
            $categoryIds[$i + 1] = $category->id; // nomor urut 1..5 -> id sebenarnya
        }

        // --- Menu + variasi ---
        $menus = [
            [
                'category' => 1,
                'name' => 'Mie Tarempa Kering',
                'description' => 'Mie pipih khas Tarempa disajikan kering tanpa kuah, dengan taburan suwiran ikan tongkol gurih, tauge, dan bawang goreng renyah.',
                'price' => 25000,
                'spiciness' => 'Sedang',
                'image_url' => 'assets/menu/mie_tarempa_kering.jpg',
                'stock' => 10,
                'min_stock_threshold' => 2,
                'groups' => [
                    [
                        'name' => 'Tingkat Kepedasan',
                        'required' => true,
                        'options' => [
                            ['Tidak Pedas', 0],
                            ['Sedang', 0],
                            ['Pedas Gurih', 0],
                            ['Ekstra Pedas Nampol', 2000],
                        ],
                    ],
                    [
                        'name' => 'Tambahan / Topping',
                        'required' => false,
                        'options' => [
                            ['Telur Dadar Rempah', 4000],
                            ['Kerupuk Kulit Renyah', 3000],
                        ],
                    ],
                ],
            ],
            [
                'category' => 2,
                'name' => 'Mie Tarempa Basah',
                'description' => 'Mie Tarempa dengan kuah merah kental gurih pedas khas Kepri berlimpah bumbu rempah dan suwiran ikan tongkol segar.',
                'price' => 28000,
                'spiciness' => 'Pedas',
                'image_url' => 'assets/menu/mie_tarempa_basah.jpg',
                'stock' => 10,
                'min_stock_threshold' => 2,
                'groups' => [
                    [
                        'name' => 'Tingkat Kepedasan',
                        'required' => true,
                        'options' => [
                            ['Sedang', 0],
                            ['Pedas Sambal Ijo', 1000],
                            ['Super Pedas Rawit', 2000],
                        ],
                    ],
                ],
            ],
            [
                'category' => 3,
                'name' => 'Mie Tarempa Lembab',
                'description' => 'Mie Tarempa bertekstur lembab/nyemek dengan sedikit kuah kental gurih, orak-arik telur, dan suwiran ikan tongkol lezat.',
                'price' => 27000,
                'spiciness' => 'Sedang',
                'image_url' => 'assets/menu/mie_tarempa_lembab.jpg',
                'stock' => 10,
                'min_stock_threshold' => 2,
                'groups' => [
                    [
                        'name' => 'Tingkat Kepedasan',
                        'required' => true,
                        'options' => [
                            ['Tidak Pedas', 0],
                            ['Sedang', 0],
                            ['Pedas Menggelegar', 2000],
                        ],
                    ],
                ],
            ],
            [
                'category' => 4,
                'name' => 'Mie Tarempa Goreng',
                'description' => 'Mie Tarempa digoreng dengan bumbu spesial kecap gurih wangi wok-hei, disajikan dengan suwiran tongkol, acar mentimun, dan kerupuk.',
                'price' => 26000,
                'spiciness' => 'Tidak Pedas',
                'image_url' => 'assets/menu/mie_tarempa_goreng.jpg',
                'stock' => 10,
                'min_stock_threshold' => 2,
                'groups' => [
                    [
                        'name' => 'Pilihan Sambal & Jeruk',
                        'required' => false,
                        'options' => [
                            ['Ekstra Sambal Rawit Hijau', 1500],
                            ['Jeruk Nipis Segar', 1000],
                        ],
                    ],
                ],
            ],
            [
                'category' => 5,
                'name' => 'Mie Tarempa Rebus',
                'description' => 'Mie Tarempa dalam kuah kaldu ikan bening segar nan gurih, disajikan hangat dengan sawi hijau, telur, dan irisan cabai rawit.',
                'price' => 28000,
                'spiciness' => 'Sedang',
                'image_url' => 'assets/menu/mie_tarempa_rebus.jpg',
                'stock' => 10,
                'min_stock_threshold' => 2,
                'groups' => [
                    [
                        'name' => 'Tingkat Kepedasan',
                        'required' => true,
                        'options' => [
                            ['Tidak Pedas', 0],
                            ['Sedang', 0],
                            ['Pedas Cabai Rawit', 1500],
                        ],
                    ],
                ],
            ],
        ];

        foreach ($menus as $row) {
            $menu = Menu::firstOrCreate(
                ['name' => $row['name'], 'is_active' => true],
                [
                    'category_id'         => $categoryIds[$row['category']],
                    'description'         => $row['description'],
                    'price'               => $row['price'],
                    'spiciness'           => $row['spiciness'],
                    'image_url'           => $row['image_url'],
                    'stock'               => $row['stock'],
                    'max_slot'            => 10,
                    'min_stock_threshold' => $row['min_stock_threshold'],
                ]
            );

            // Variasi hanya dibuat saat menu baru dibuat
            if ($menu->wasRecentlyCreated) {
                foreach ($row['groups'] as $g) {
                    $group = MenuVariationGroup::create([
                        'menu_id'     => $menu->id,
                        'name'        => $g['name'],
                        'is_required' => $g['required'],
                    ]);

                    foreach ($g['options'] as [$optName, $extraPrice]) {
                        MenuVariationOption::create([
                            'group_id'    => $group->id,
                            'name'        => $optName,
                            'extra_price' => $extraPrice,
                        ]);
                    }
                }
            }
        }
    }
}
