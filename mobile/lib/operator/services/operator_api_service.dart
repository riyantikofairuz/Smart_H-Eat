import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../shared/constants/app_constants.dart';
import '../models/category_model.dart';
import '../models/menu_model.dart';

/// Hasil panggilan API: [data] terisi jika sukses, [error] terisi jika gagal.
class ApiResult<T> {
  final T? data;
  final String? error;
  const ApiResult.success(this.data) : error = null;
  const ApiResult.failure(this.error) : data = null;
  bool get ok => error == null;
}

/// Klien HTTP untuk endpoint Laravel menu & kategori milik operator.
class OperatorApiService {
  final String? Function() _tokenProvider;
  static const Duration _timeout = Duration(seconds: 10);
  OperatorApiService(this._tokenProvider);

  // ---------- Kategori ----------

  Future<ApiResult<List<CategoryModel>>> fetchCategories() async {
    final r = await _send('GET', '/categories');
    if (!r.ok) return ApiResult.failure(r.error);
    final list = (r.data as List)
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return ApiResult.success(list);
  }

  /// Simpan seluruh daftar kategori. Hanya id yang dikenal server
  /// ([serverIds]) yang dikirim; kategori baru dikirim tanpa id.
  Future<ApiResult<void>> syncCategories(
    List<CategoryModel> categories,
    Set<int> serverIds,
  ) async {
    final body = {
      'categories': [
        for (int i = 0; i < categories.length; i++)
          {
            'id': serverIds.contains(categories[i].categoryId)
                ? categories[i].categoryId
                : null,
            'name': categories[i].name,
            'order': i,
          },
      ],
    };
    final r = await _send('PUT', '/categories/sync', body: body);
    return r.ok ? const ApiResult.success(null) : ApiResult.failure(r.error);
  }

  // ---------- Menu ----------

  Future<ApiResult<List<MenuModel>>> fetchMenus() async {
    final r = await _send('GET', '/menus');
    if (!r.ok) return ApiResult.failure(r.error);
    final list = (r.data as List)
        .map((e) => MenuModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return ApiResult.success(list);
  }

  Future<ApiResult<MenuModel>> createMenu(MenuModel menu) async {
    final r = await _send('POST', '/menus', body: _menuBody(menu));
    if (!r.ok) return ApiResult.failure(r.error);
    return ApiResult.success(MenuModel.fromJson(r.data as Map<String, dynamic>));
  }

  Future<ApiResult<MenuModel>> updateMenu(MenuModel menu) async {
    final r = await _send('PUT', '/menus/${menu.menuId}', body: _menuBody(menu));
    if (!r.ok) return ApiResult.failure(r.error);
    return ApiResult.success(MenuModel.fromJson(r.data as Map<String, dynamic>));
  }

  Future<ApiResult<void>> deleteMenu(int id) async {
    final r = await _send('DELETE', '/menus/$id');
    return r.ok ? const ApiResult.success(null) : ApiResult.failure(r.error);
  }

  // Body dibuat manual: Laravel menolak price "30000.0" (float) untuk aturan
  // `integer`, jadi harga harus dikirim sebagai int.
  Map<String, dynamic> _menuBody(MenuModel m) => {
        'category_id': m.categoryId,
        'name': m.name,
        'description': m.description,
        'characteristic': m.characteristic,
        'price': m.price.round(),
        'spiciness': m.spiciness,
        'image_url': m.imageUrl,
        'stock': m.stock.clamp(0, 10),
        'max_slot': m.slotCapacity.clamp(1, 10),
        'min_stock_threshold': m.minStock,
      };

  // ---------- HTTP helper ----------

  Future<ApiResult<dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final token = _tokenProvider();
    final uri = Uri.parse('${AppConstants.baseUrl}$path');
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final encoded = body == null ? null : jsonEncode(body);

    try {
      late final http.Response res;
      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: encoded)
              .timeout(_timeout);
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: headers, body: encoded)
              .timeout(_timeout);
          break;
        case 'DELETE':
          res = await http.delete(uri, headers: headers).timeout(_timeout);
          break;
        default:
          res = await http.get(uri, headers: headers).timeout(_timeout);
      }

      dynamic json;
      try {
        json = jsonDecode(res.body);
      } catch (_) {
        return ApiResult.failure(
          'Respons server bukan JSON (HTTP ${res.statusCode}). Cek laravel.log.',
        );
      }

      if (res.statusCode == 401) {
        return const ApiResult.failure('Sesi berakhir. Silakan login ulang.');
      }
      if (res.statusCode >= 200 &&
          res.statusCode < 300 &&
          json is Map &&
          json['success'] == true) {
        return ApiResult.success(json['data']);
      }
      return ApiResult.failure(_extractMessage(json, res.statusCode));
    } on SocketException {
      return ApiResult.failure(
          'Tidak dapat terhubung ke server (${AppConstants.baseUrl}).');
    } on TimeoutException {
      return const ApiResult.failure('Koneksi timeout. Coba lagi.');
    } catch (e) {
      return ApiResult.failure('Terjadi kesalahan: $e');
    }
  }

  String _extractMessage(dynamic json, int status) {
    if (json is Map) {
      final errors = json['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (json['message'] is String) return json['message'] as String;
    }
    return 'Permintaan gagal (HTTP $status).';
  }
}