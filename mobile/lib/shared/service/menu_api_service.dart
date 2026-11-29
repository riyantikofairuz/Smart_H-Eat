import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';
import '../../operator/models/menu_model.dart';

class MenuApiService {
  Future<List<MenuModel>> fetchMenus() async {
    final res = await http
        .get(Uri.parse('${AppConstants.baseUrl}/menus'),
            headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 8));

    if (res.statusCode != 200) {
      throw Exception('Gagal memuat menu (${res.statusCode})');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return (body['data'] as List)
        .map((e) => MenuModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}