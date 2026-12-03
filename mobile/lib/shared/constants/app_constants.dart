import 'package:flutter/foundation.dart';

class AppConstants {
  static const String appName = 'Smart H-EAT';
  static const String appTagline = 'Smart H-EAT';
  static const String operatorMode = 'OPERATOR MODE';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const String apiBaseUrlMobile = 'http://10.0.2.2:8000/api';
  static const String apiBaseUrlDesktop = 'http://127.0.0.1:8000/api';

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
    }
    if (kIsWeb) {
      return apiBaseUrlDesktop;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return apiBaseUrlMobile;
    }
    return apiBaseUrlDesktop;
  }

  static String get apiV1BaseUrl {
    final root = baseUrl;
    return root.endsWith('/v1') ? root : '$root/v1';
  }
}
