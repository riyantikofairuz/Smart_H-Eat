import '../models/banner_model.dart';
import '../models/product_model.dart';

class DummyData {
  static const List<String> categories = ['Semua', 'Kering', 'Lembab', 'Basah'];

  static const List<BannerItem> banners = [
    BannerItem(
      id: 'banner_1',
      title: 'Promo Spesial Sajian Hangat Pilihan',
      imagePath: 'assets/images/menu/nasi-goreng.jpg',
    ),
    BannerItem(
      id: 'banner_2',
      title: 'Praktis Pesan Langsung Bayar QRIS',
      imagePath: 'assets/images/menu/ayam-bakar-taliwang.jpg',
    ),
    BannerItem(
      id: 'banner_3',
      title: 'Sajian Panas Siap dalam Hitungan Menit',
      imagePath: 'assets/images/menu/soto-ayam-bening.jpg',
    ),
  ];

  static const List<ProductItem> products = [
    ProductItem(
      id: 'prod_1',
      name: 'Mie Tarempa Lembab Seafood',
      price: 28000,
      category: 'Lembab',
      imagePath: 'assets/images/menu/mie-ayam.jpg',
      description: 'Mie pipih khas Tarempa dengan saus lembab gurih, cumi, udang segar, dan telur mata sapi.',
      stock: 10,
    ),
    ProductItem(
      id: 'prod_2',
      name: 'Mie Tarempa Lembab Ayam',
      price: 25000,
      category: 'Lembab',
      imagePath: 'assets/images/menu/bihun-goreng-sayur.jpg',
      description: 'Mie Tarempa tekstur lembab dengan suwiran ayam gurih, bumbu rempah pilihan, dan taburan bawang goreng renyah.',
      stock: 8,
    ),
    ProductItem(
      id: 'prod_3',
      name: 'Mie Tarempa Kering Seafood',
      price: 28000,
      category: 'Kering',
      imagePath: 'assets/images/menu/nasi-goreng.jpg',
      description: 'Mie Tarempa goreng kering renyah gurih dengan potongan seafood melimpah dan telur mata sapi lezat.',
      stock: 9,
    ),
    ProductItem(
      id: 'prod_4',
      name: 'Mie Tarempa Kering Spesial',
      price: 30000,
      category: 'Kering',
      imagePath: 'assets/images/menu/ayam-bakar-taliwang.jpg',
      description: 'Varian kering spesial dengan porsi suwiran ayam, seafood, serta telur ceplok khas Smart H-Eat.',
      stock: 7,
    ),
    ProductItem(
      id: 'prod_5',
      name: 'Mie Tarempa Basah Seafood',
      price: 28000,
      category: 'Basah',
      imagePath: 'assets/images/menu/soto-ayam-bening.jpg',
      description: 'Mie Tarempa berkuah kental nikmat kaya rempah disajikan hangat dengan aneka sari laut pilihan.',
      stock: 10,
    ),
    ProductItem(
      id: 'prod_6',
      name: 'Mie Tarempa Basah Spesial',
      price: 32000,
      category: 'Basah',
      imagePath: 'assets/images/menu/bakso-sapi.jpg',
      description: 'Mie kuah basah porsi spesial dengan kuah rempah hangat khas mesin Smart H-Eat.',
      stock: 6,
    ),
    ProductItem(
      id: 'prod_7',
      name: 'Mie Tarempa Lembab Daging',
      price: 30000,
      category: 'Lembab',
      imagePath: 'assets/images/menu/rawon-daging.jpg',
      description: 'Mie Tarempa bertekstur lembab dipadu irisan daging sapi empuk bercita rasa manis gurih khas Melayu.',
      stock: 8,
    ),
  ];
}
