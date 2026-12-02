import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../shared/constants/app_constants.dart';
import '../models/banner_item.dart';
import '../models/cart_item.dart';
import '../models/kiosk_order_session.dart';
import '../models/product_item.dart';

class KioskApiException implements Exception {
  final String message;
  final String errorCode;

  const KioskApiException(this.message, {this.errorCode = 'API_ERROR'});

  @override
  String toString() => message;
}

class KioskCatalogResult {
  final List<String> categories;
  final List<ProductItem> products;

  const KioskCatalogResult({
    required this.categories,
    required this.products,
  });
}

class KioskPromotionsResult {
  final String? videoUrl;
  final List<BannerItem> banners;

  const KioskPromotionsResult({
    this.videoUrl,
    required this.banners,
  });
}

class KioskApiService {
  static KioskApiService? overrideInstance;
  static final KioskApiService _defaultInstance = KioskApiService();

  static KioskApiService get instance => overrideInstance ?? _defaultInstance;

  final http.Client _client;
  final String _baseUrl;

  KioskApiService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConstants.apiV1BaseUrl;

  Future<KioskPromotionsResult?> fetchPromotions() async {
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/promotions'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;

      final list = (decoded['data'] as List<dynamic>?) ?? const [];
      String? videoUrl;
      final banners = <BannerItem>[];

      for (final raw in list.whereType<Map<String, dynamic>>()) {
        final mediaType = (raw['media_type'] as String?) ?? 'image';
        final mediaUrl =
            (raw['media_url'] as String?) ?? (raw['video_url'] as String?) ?? '';
        if (mediaUrl.isEmpty) continue;

        if (mediaType == 'video' && videoUrl == null) {
          videoUrl = mediaUrl;
        } else if (mediaType == 'image') {
          banners.add(
            BannerItem(
              id: 'promo_${raw['id']}',
              title: (raw['title'] as String?) ?? '',
              imagePath: mediaUrl,
            ),
          );
        }
      }

      return KioskPromotionsResult(videoUrl: videoUrl, banners: banners);
    } catch (_) {
      return null;
    }
  }

  Future<KioskCatalogResult?> fetchCatalog() async {
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/catalog'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;

      final data = (decoded['data'] as Map<String, dynamic>?) ?? const {};
      final rawCategories = (data['categories'] as List<dynamic>?) ?? const [];

      final categories = <String>['Semua'];
      final products = <ProductItem>[];

      for (final rawCat in rawCategories.whereType<Map<String, dynamic>>()) {
        final fullName = (rawCat['name'] as String?) ?? '';
        if (fullName.isEmpty) continue;

        final shortLabel = _normalizeCategoryLabel(fullName);
        if (!categories.contains(shortLabel)) {
          categories.add(shortLabel);
        }

        final rawMenus = (rawCat['menus'] as List<dynamic>?) ?? const [];
        for (final rawMenu in rawMenus.whereType<Map<String, dynamic>>()) {
          products.add(
            ProductItem.fromApiJson(rawMenu, categoryLabel: shortLabel),
          );
        }
      }

      return KioskCatalogResult(categories: categories, products: products);
    } catch (_) {
      return null;
    }
  }

  Future<KioskOrderSession> checkoutOrder(List<CartItem> items) async {
    final payloadItems = items.map((item) {
      return {
        'menu_id': item.menuId,
        'qty': item.quantity,
        'variation_option_ids': item.variationOptionIds,
      };
    }).toList();

    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/orders/checkout'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'items': payloadItems}),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded['success'] == true) {
        return KioskOrderSession.fromJson(
          decoded['data'] as Map<String, dynamic>,
        );
      }

      throw KioskApiException(
        (decoded['message'] as String?) ?? 'Gagal memproses checkout pesanan.',
        errorCode: (decoded['error_code'] as String?) ?? 'CHECKOUT_FAILED',
      );
    } on KioskApiException {
      rethrow;
    } on TimeoutException {
      throw const KioskApiException(
        'Koneksi ke server pembayaran timeout. Silakan coba lagi.',
        errorCode: 'TIMEOUT',
      );
    } catch (_) {
      throw KioskApiException(
        'Tidak dapat terhubung ke server ($_baseUrl). Pastikan backend Laravel aktif.',
        errorCode: 'CONNECTION_ERROR',
      );
    }
  }

  Future<KioskOrderSession?> fetchOrderStatus(
    String orderCode, {
    bool sync = true,
  }) async {
    try {
      final query = sync ? '?sync=1' : '';
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/orders/$orderCode/status$query'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;

      return KioskOrderSession.fromJson(
        decoded['data'] as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<KioskOrderSession?> cancelOrder(String orderCode) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/orders/$orderCode/cancel'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && decoded['success'] == true) {
        return KioskOrderSession.fromJson(
          decoded['data'] as Map<String, dynamic>,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _normalizeCategoryLabel(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.toLowerCase().startsWith('mie tarempa ')) {
      final rest = trimmed.substring('mie tarempa '.length).trim();
      if (rest.isNotEmpty) return rest;
    }
    return trimmed;
  }
}
