import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../operator/models/menu_model.dart';

/// Helper untuk pemetaan dan resolusi aset gambar menu Smart H-EAT.
/// Menghubungkan setiap menu dengan gambar lokal di `assets/images/menu/`
/// melalui AssetManifest agar hanya memuat file yang benar-benar ada di bundle.
class MenuImageHelper {
  static const String baseMenuAssetDir = 'assets/images/menu/';

  static Set<String>? _bundledAssets;

  /// Inisialisasi daftar aset yang ada di dalam bundle aplikasi saat runtime
  static Future<void> init() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final rawAssets = manifest.listAssets();
      final set = <String>{};
      for (final a in rawAssets) {
        set.add(a);
        try {
          set.add(Uri.decodeFull(a));
        } catch (_) {}
        try {
          set.add(Uri.encodeFull(a));
        } catch (_) {}
      }
      _bundledAssets = set;
    } catch (e) {
      debugPrint('[MenuImageHelper] Gagal memuat AssetManifest: $e');
      _bundledAssets = {};
    }
  }

  /// Memastikan daftar aset bundle terinisialisasi
  static Future<void> ensureInitialized() async {
    if (_bundledAssets == null) {
      await init();
    }
  }

  /// Set daftar aset secara manual (berguna untuk testing atau mocking)
  @visibleForTesting
  static void setBundledAssetsForTesting(Set<String>? assets) {
    _bundledAssets = assets;
  }

  static const Map<String, String> defaultMenuImages = {
    'bihun goreng sayur': 'assets/images/menu/bihun-goreng-sayur.jpg',
    'nasi uduk': 'assets/images/menu/nasi-uduk.jpg',
    'sup tahu telur': 'assets/images/menu/sup-tahu-telur.jpg',
    'lemper ayam': 'assets/images/menu/lemper-ayam.jpg',
    'soto ayam bening': 'assets/images/menu/soto-ayam-bening.jpg',
    'bakso sapi kuah (tanpa mie)': 'assets/images/menu/bakso-sapi.jpg',
    'rawon daging sapi': 'assets/images/menu/rawon-daging.jpg',
    'nasi goreng': 'assets/images/menu/nasi-goreng.jpg',
    'ayam geprek': 'assets/images/menu/ayam-geprek.jpg',
    'ayam bakar taliwang': 'assets/images/menu/ayam-bakar-taliwang.jpg',
    'ayam goreng': 'assets/images/menu/ayam-goreng.jpg',
    'bubur ayam': 'assets/images/menu/bubur-ayam.jpg',
    'dendeng balado basah': 'assets/images/menu/dendeng-balado.jpg',
    'nasi': 'assets/images/menu/nasi-putih.jpg',
    'pecel lele': 'assets/images/menu/pecel-lele.jpg',
    'sayur sop': 'assets/images/menu/sayur-sop.jpg',
    'lontong sayur': 'assets/images/menu/lontong-sayur.jpg',
    'mie ayam': 'assets/images/menu/mie-ayam.jpg',
    'nasi padang ayam pop': 'assets/images/menu/nasi-padang-ayam-pop.jpg',
    'capcay goreng / kuah (ayam)': 'assets/images/menu/capcay.jpg',
  };

  /// Mengubah nama menu menjadi nama file slug standar (contoh: "Roti Bakar Keju" -> "roti_bakar_keju")
  static String slugify(String name) {
    return name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  /// Mendapatkan daftar kandidat path gambar yang mungkin digunakan untuk menu ini.
  static List<String> getCandidateAssetPaths(MenuModel menu) {
    final candidates = <String>[];

    // 1. Jika menu memiliki properti imageUrl eksplisit (dari database / form)
    if (menu.imageUrl != null && menu.imageUrl!.trim().isNotEmpty) {
      final img = menu.imageUrl!.trim();
      if (img.startsWith('assets/') ||
          img.startsWith('http://') ||
          img.startsWith('https://')) {
        candidates.add(img);
      } else {
        candidates.add('$baseMenuAssetDir$img');
      }
    }

    final rawName = menu.name.trim();
    final slug = slugify(rawName);
    final normalized = rawName.toLowerCase();

    // 2. Pemetaan default eksplisit
    if (defaultMenuImages.containsKey(normalized)) {
      candidates.add(defaultMenuImages[normalized]!);
    }

    // 3. Nama persis (TitleCase / spasi) dengan ekstensi umum
    final extensions = ['.jpg', '.png', '.jpeg', '.webp'];
    for (final ext in extensions) {
      candidates.add('$baseMenuAssetDir$rawName$ext');
    }

    // 4. Variasi tanpa kata pelengkap (misal "Mie Tarempa Lembab Seafood" -> "Mie Tarempa Lembab")
    final withoutKeywords = rawName
        .replaceAll(RegExp(r'\b(Seafood|Hangat|Panas|Spesial)\b', caseSensitive: false), '')
        .trim();
    if (withoutKeywords != rawName && withoutKeywords.isNotEmpty) {
      for (final ext in extensions) {
        candidates.add('$baseMenuAssetDir$withoutKeywords$ext');
      }
    }

    // 5. Format slug/snake_case dengan ekstensi umum
    for (final ext in extensions) {
      candidates.add('$baseMenuAssetDir$slug$ext');
    }

    // Hapus duplikat sambil menjaga prioritas urutan
    return candidates.toSet().toList();
  }

  /// Mencari path aset yang BENAR-BENAR TERSEDIA di asset bundle aplikasi.
  /// Jika ada di manifest atau ada di pemetaan terverifikasi, mengembalikan path tersebut.
  /// Jika tidak ada aset yang tersedia, mengembalikan null agar langsung menampilkan placeholder.
  static String? resolveExistingAssetPath(MenuModel menu) {
    // Jika menu memiliki imageUrl berupa jaringan (http/https), kembalikan langsung
    if (menu.imageUrl != null &&
        (menu.imageUrl!.startsWith('http://') || menu.imageUrl!.startsWith('https://'))) {
      return menu.imageUrl;
    }

    final candidates = getCandidateAssetPaths(menu);

    // Jika manifest sudah dimuat, hanya pilih yang benar-benar ada di bundle
    if (_bundledAssets != null && _bundledAssets!.isNotEmpty) {
      for (final candidate in candidates) {
        if (_bundledAssets!.contains(candidate) ||
            _bundledAssets!.contains(Uri.encodeFull(candidate)) ||
            _bundledAssets!.contains(Uri.decodeFull(candidate))) {
          return candidate;
        }
      }
      return null;
    }

    // Fallback jika manifest belum dimuat (misal pada widget test synchronous awal):
    final normalized = menu.name.trim().toLowerCase();
    if (defaultMenuImages.containsKey(normalized)) {
      return defaultMenuImages[normalized];
    }

    return candidates.isNotEmpty ? candidates.first : null;
  }

  /// Mendapatkan path aset default berdasarkan nama menu
  static String getDefaultAssetPathForName(String name) {
    final normalized = name.trim().toLowerCase();
    if (defaultMenuImages.containsKey(normalized)) {
      return defaultMenuImages[normalized]!;
    }
    final rawName = name.trim();
    return '$baseMenuAssetDir$rawName.jpg';
  }

  /// Resolusi path gambar utama untuk objek MenuModel
  static String resolveImagePath(MenuModel menu) {
    return resolveExistingAssetPath(menu) ?? getDefaultAssetPathForName(menu.name);
  }

  /// Mendapatkan ikon representatif berdasarkan kategori makanan untuk placeholder
  static IconData getCategoryIcon(String categoryName) {
    final lower = categoryName.toLowerCase();
    if (lower.contains('nasi')) {
      return Icons.rice_bowl_rounded;
    } else if (lower.contains('sup') || lower.contains('kuah') || lower.contains('soto')) {
      return Icons.soup_kitchen_rounded;
    } else if (lower.contains('mie') || lower.contains('pasta') || lower.contains('kwetiau')) {
      return Icons.ramen_dining_rounded;
    }
    return Icons.restaurant_rounded;
  }
}
