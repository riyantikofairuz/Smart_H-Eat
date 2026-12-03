import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../shared/constants/app_constants.dart';
import '../models/category_model.dart';
import '../models/menu_model.dart';
import '../models/operator_model.dart';
import '../models/order_model.dart';
import '../models/restock_log_model.dart';
import '../models/sales_report_model.dart';

class ApiResult<T> {
  final T? data;
  final String? error;

  const ApiResult.success(this.data) : error = null;
  const ApiResult.failure(this.error) : data = null;

  bool get ok => error == null;
}

enum OperatorLoginOutcome {
  authenticated,
  rejected,
  offline,
}

class OperatorLoginAttempt {
  final OperatorLoginOutcome outcome;
  final OperatorModel? operator;
  final String? message;

  const OperatorLoginAttempt._({
    required this.outcome,
    this.operator,
    this.message,
  });

  factory OperatorLoginAttempt.authenticated(OperatorModel operator) {
    return OperatorLoginAttempt._(
      outcome: OperatorLoginOutcome.authenticated,
      operator: operator,
    );
  }

  factory OperatorLoginAttempt.rejected(String message) {
    return OperatorLoginAttempt._(
      outcome: OperatorLoginOutcome.rejected,
      message: message,
    );
  }

  factory OperatorLoginAttempt.offline() {
    return const OperatorLoginAttempt._(
      outcome: OperatorLoginOutcome.offline,
    );
  }
}

class OperatorApiService {
  static OperatorApiService? overrideInstance;
  static final OperatorApiService _defaultInstance = OperatorApiService();

  static OperatorApiService get instance => overrideInstance ?? _defaultInstance;

  final http.Client _client;
  final String _baseUrl;
  String? _authToken;

  OperatorApiService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConstants.apiV1BaseUrl;

  bool get hasToken => _authToken != null && _authToken!.isNotEmpty;

  void setToken(String? token) {
    _authToken = token;
  }

  Map<String, String> get _authHeaders => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (hasToken) 'Authorization': 'Bearer $_authToken',
      };

  Future<OperatorLoginAttempt> login(String username, String password) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/operator/login'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'username': username.trim(),
              'password': password.trim(),
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 400 && response.body.isEmpty) {
        return OperatorLoginAttempt.offline();
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && decoded['success'] == true) {
        final data = decoded['data'] as Map<String, dynamic>;
        final op = OperatorModel.fromJson(data);
        _authToken = op.token;
        return OperatorLoginAttempt.authenticated(op);
      }

      if (response.statusCode == 401 || response.statusCode == 422) {
        return OperatorLoginAttempt.rejected(
          (decoded['message'] as String?) ?? 'Username atau password salah.',
        );
      }

      return OperatorLoginAttempt.offline();
    } catch (_) {
      return OperatorLoginAttempt.offline();
    }
  }

  Future<void> logout() async {
    if (!hasToken) return;
    final currentHeaders = _authHeaders;
    _authToken = null;
    try {
      await _client
          .post(
            Uri.parse('$_baseUrl/operator/logout'),
            headers: currentHeaders,
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<List<CategoryModel>?> fetchCategories() async {
    if (!hasToken) return null;
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/operator/categories'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;
      final list = (decoded['data'] as List<dynamic>?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(CategoryModel.fromJson)
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<ApiResult<List<CategoryModel>>> syncCategoriesResult(
    List<CategoryModel> categories,
    Set<int> serverIds,
  ) async {
    if (!hasToken) {
      return const ApiResult.failure('Sesi login operator tidak ditemukan.');
    }
    try {
      final response = await _client
          .put(
            Uri.parse('$_baseUrl/operator/categories/sync'),
            headers: _authHeaders,
            body: jsonEncode({
              'categories': [
                for (int i = 0; i < categories.length; i++)
                  {
                    'id': serverIds.isEmpty ||
                            serverIds.contains(categories[i].categoryId)
                        ? categories[i].categoryId
                        : null,
                    'name': categories[i].name,
                    'order': i,
                  },
              ],
            }),
          )
          .timeout(const Duration(seconds: 8));

      final decoded = _tryDecode(response.body);
      if (response.statusCode == 200 && decoded?['success'] == true) {
        final list = (decoded!['data'] as List<dynamic>?) ?? const [];
        return ApiResult.success(
          list
              .whereType<Map<String, dynamic>>()
              .map(CategoryModel.fromJson)
              .toList(),
        );
      }

      return ApiResult.failure(
        _extractError(decoded, response.statusCode),
      );
    } catch (_) {
      return const ApiResult.failure(
        'Tidak dapat terhubung ke server Laravel.',
      );
    }
  }

  Future<List<CategoryModel>?> syncCategories(
    List<CategoryModel> categories, [
    Set<int> serverIds = const {},
  ]) async {
    final result = await syncCategoriesResult(categories, serverIds);
    return result.data;
  }

  Future<List<MenuModel>?> fetchMenus() async {
    if (!hasToken) return null;
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/operator/menus'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;
      final list = (decoded['data'] as List<dynamic>?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(MenuModel.fromJson)
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<ApiResult<MenuModel>> createMenuResult(MenuModel menu) async {
    if (!hasToken) {
      return const ApiResult.failure('Sesi login operator tidak ditemukan.');
    }
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/operator/menus'),
            headers: _authHeaders,
            body: jsonEncode(_menuPayload(menu)),
          )
          .timeout(const Duration(seconds: 8));

      final decoded = _tryDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded?['success'] == true) {
        return ApiResult.success(
          MenuModel.fromJson(decoded!['data'] as Map<String, dynamic>),
        );
      }

      return ApiResult.failure(_extractError(decoded, response.statusCode));
    } catch (_) {
      return const ApiResult.failure(
        'Tidak dapat terhubung ke server Laravel.',
      );
    }
  }

  Future<MenuModel?> createMenu(MenuModel menu) async {
    final r = await createMenuResult(menu);
    return r.data;
  }

  Future<ApiResult<MenuModel>> updateMenuResult(MenuModel menu) async {
    if (!hasToken) {
      return const ApiResult.failure('Sesi login operator tidak ditemukan.');
    }
    try {
      final response = await _client
          .put(
            Uri.parse('$_baseUrl/operator/menus/${menu.menuId}'),
            headers: _authHeaders,
            body: jsonEncode(_menuPayload(menu)),
          )
          .timeout(const Duration(seconds: 8));

      final decoded = _tryDecode(response.body);
      if (response.statusCode == 200 && decoded?['success'] == true) {
        return ApiResult.success(
          MenuModel.fromJson(decoded!['data'] as Map<String, dynamic>),
        );
      }

      return ApiResult.failure(_extractError(decoded, response.statusCode));
    } catch (_) {
      return const ApiResult.failure(
        'Tidak dapat terhubung ke server Laravel.',
      );
    }
  }

  Future<MenuModel?> updateMenu(MenuModel menu) async {
    final r = await updateMenuResult(menu);
    return r.data;
  }

  Future<ApiResult<void>> deleteMenuResult(int id) async {
    if (!hasToken) {
      return const ApiResult.failure('Sesi login operator tidak ditemukan.');
    }
    try {
      final response = await _client
          .delete(
            Uri.parse('$_baseUrl/operator/menus/$id'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        return const ApiResult.success(null);
      }

      final decoded = _tryDecode(response.body);
      return ApiResult.failure(_extractError(decoded, response.statusCode));
    } catch (_) {
      return const ApiResult.failure(
        'Tidak dapat terhubung ke server Laravel.',
      );
    }
  }

  Future<bool> deleteMenu(int id) async {
    final r = await deleteMenuResult(id);
    return r.ok;
  }

  Future<MenuModel?> restockMenu(int id, int qtyAdded, String note) async {
    if (!hasToken) return null;
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl/operator/menus/$id/restock'),
            headers: _authHeaders,
            body: jsonEncode({
              'qty_added': qtyAdded,
              'note': note,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;
      return MenuModel.fromJson(decoded['data'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<List<RestockLogModel>?> fetchRestockLogs() async {
    if (!hasToken) return null;
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/operator/restock-logs'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;
      final list = (decoded['data'] as List<dynamic>?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(RestockLogModel.fromJson)
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<List<OrderModel>?> fetchOrders() async {
    if (!hasToken) return null;
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/operator/orders'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;
      final list = (decoded['data'] as List<dynamic>?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(OrderModel.fromJson)
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<SalesReportData?> fetchSalesReport(SalesPeriod period) async {
    if (!hasToken) return null;
    final periodKey = switch (period) {
      SalesPeriod.daily => 'daily',
      SalesPeriod.weekly => 'weekly',
      SalesPeriod.monthly => 'monthly',
    };
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/operator/reports/sales?period=$periodKey'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return null;
      return SalesReportData.fromJson(
        decoded['data'] as Map<String, dynamic>,
        period,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _menuPayload(MenuModel menu) => {
        'category_id': menu.categoryId,
        'name': menu.name,
        'description': menu.description,
        'characteristic': menu.characteristic,
        'price': menu.price.round(),
        'spiciness': menu.spiciness,
        'image_url': menu.imageUrl,
        'stock': menu.stock.clamp(0, 100),
        'max_slot': menu.slotCapacity.clamp(1, 100),
        'min_stock_threshold': menu.minStock,
        'is_active': menu.isActive,
      };

  Map<String, dynamic>? _tryDecode(String raw) {
    try {
      final parsed = jsonDecode(raw);
      return parsed is Map<String, dynamic> ? parsed : null;
    } catch (_) {
      return null;
    }
  }

  String _extractError(Map<String, dynamic>? decoded, int statusCode) {
    if (decoded != null) {
      final errors = decoded['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (decoded['message'] is String &&
          (decoded['message'] as String).isNotEmpty) {
        return decoded['message'] as String;
      }
    }
    return 'Permintaan gagal ($statusCode).';
  }
}
