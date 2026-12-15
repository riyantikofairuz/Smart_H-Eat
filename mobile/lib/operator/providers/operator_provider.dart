import 'dart:async';

import 'package:flutter/foundation.dart';
import '../models/category_model.dart';
import '../models/menu_model.dart';
import '../models/operator_model.dart';
import '../models/order_model.dart';
import '../models/restock_log_model.dart';
import '../models/sales_report_model.dart';
import '../services/operator_api_service.dart';

class OperatorProvider extends ChangeNotifier {
  static final OperatorProvider _instance = OperatorProvider._internal();
  factory OperatorProvider() => _instance;
  OperatorProvider._internal() {
    _initializeSeedData();
  }

  OperatorModel? _currentOperator = const OperatorModel(
    operatorId: 1,
    name: 'Pak Kemas',
    username: 'kemas',
    password: 'password123',
    role: 'Operator Lapangan & Mesin',
  );

  bool _isLoggedIn = false;
  bool _isApiConnected = false;
  String? authToken;
  Set<int> _serverCategoryIds = {};
  String? lastLoadError;
  final Map<SalesPeriod, SalesReportData> _liveReports = {};

  OperatorModel? get currentOperator => _currentOperator;
  bool get isLoggedIn => _isLoggedIn;
  bool get isApiConnected => _isApiConnected;

  Future<bool> login(String username, String password) async {
    final cleanUsername = username.trim();
    final cleanPassword = password.trim();

    final attempt =
        await OperatorApiService.instance.login(cleanUsername, cleanPassword);

    if (attempt.outcome == OperatorLoginOutcome.authenticated &&
        attempt.operator != null) {
      _currentOperator = attempt.operator;
      authToken = attempt.operator!.token;
      _isLoggedIn = true;
      _isApiConnected = true;
      await refreshFromServer();
      notifyListeners();
      return true;
    }

    if (attempt.outcome == OperatorLoginOutcome.rejected) {
      return false;
    }

    final lowerUsername = cleanUsername.toLowerCase();
    final validUsernames = [
      'kemas',
      'operator',
      'admin',
      'operator@smartheat.id',
    ];
    final validPasswords = [
      'password123',
      'password',
      '123456',
      'operator123',
      'admin123',
      'admin',
      '123',
      '1',
    ];

    if (validUsernames.contains(lowerUsername) &&
        (validPasswords.contains(cleanPassword) || lowerUsername == 'admin')) {
      _currentOperator = OperatorModel(
        operatorId: lowerUsername == 'admin' ? 99 : 1,
        name: lowerUsername == 'admin'
            ? 'Administrator'
            : (lowerUsername == 'kemas'
                ? 'Pak Kemas'
                : 'Operator Smart H-EAT'),
        username: lowerUsername,
        password: cleanPassword,
        role: lowerUsername == 'admin' ? 'Administrator' : 'Operator Lapangan',
      );
      _isLoggedIn = true;
      _isApiConnected = false;
      notifyListeners();
      return true;
    }

    return false;
  }

  void loginFromApi(OperatorModel operator) {
    _currentOperator = operator;
    authToken = operator.token;
    OperatorApiService.instance.setToken(authToken);
    _isLoggedIn = true;
    _isApiConnected = authToken != null && authToken!.isNotEmpty;
    notifyListeners();
    if (_isApiConnected) {
      unawaited(refreshFromServer());
    }
  }

  void logout() {
    if (_isApiConnected) {
      unawaited(OperatorApiService.instance.logout());
    }
    authToken = null;
    _isLoggedIn = false;
    _isApiConnected = false;
    _liveReports.clear();
    notifyListeners();
  }

  final List<CategoryModel> _categories = [
    CategoryModel(categoryId: 1, name: 'Mie Tarempa Kering', order: 0),
    CategoryModel(categoryId: 2, name: 'Mie Tarempa Basah', order: 1),
    CategoryModel(categoryId: 3, name: 'Mie Tarempa Lembab', order: 2),
    CategoryModel(categoryId: 4, name: 'Mie Tarempa Goreng', order: 3),
    CategoryModel(categoryId: 5, name: 'Mie Tarempa Rebus', order: 4),
  ];

  List<CategoryModel> get categories => List.unmodifiable(_categories);

  Future<void> refreshFromServer() async {
    if (!_isApiConnected || !OperatorApiService.instance.hasToken) return;

    final api = OperatorApiService.instance;
    final results = await Future.wait([
      api.fetchCategories(),
      api.fetchMenus(),
      api.fetchRestockLogs(),
      api.fetchOrders(),
      api.fetchSalesReport(SalesPeriod.daily),
      api.fetchSalesReport(SalesPeriod.weekly),
      api.fetchSalesReport(SalesPeriod.monthly),
    ]);

    final remoteCategories = results[0] as List<CategoryModel>?;
    final remoteMenus = results[1] as List<MenuModel>?;
    final remoteLogs = results[2] as List<RestockLogModel>?;
    final remoteOrders = results[3] as List<OrderModel>?;
    final daily = results[4] as SalesReportData?;
    final weekly = results[5] as SalesReportData?;
    final monthly = results[6] as SalesReportData?;

    if (remoteCategories != null) {
      _categories
        ..clear()
        ..addAll(remoteCategories);
      _serverCategoryIds = remoteCategories.map((c) => c.categoryId).toSet();
    }
    if (remoteMenus != null) {
      _menus
        ..clear()
        ..addAll(remoteMenus);
    }
    if (remoteLogs != null) {
      _restockLogs
        ..clear()
        ..addAll(remoteLogs);
    }
    if (remoteOrders != null) {
      _orders
        ..clear()
        ..addAll(remoteOrders);
    }
    if (daily != null) _liveReports[SalesPeriod.daily] = daily;
    if (weekly != null) _liveReports[SalesPeriod.weekly] = weekly;
    if (monthly != null) _liveReports[SalesPeriod.monthly] = monthly;

    lastLoadError = null;
    notifyListeners();
  }

  Future<String?> loadFromApi() async {
    if (!_isApiConnected || !OperatorApiService.instance.hasToken) {
      return null;
    }
    await refreshFromServer();
    return null;
  }

  Future<String?> addMenuRemote(MenuModel menu) async {
    if (!_isApiConnected || !OperatorApiService.instance.hasToken) {
      addMenu(menu);
      return null;
    }
    final r = await OperatorApiService.instance.createMenuResult(menu);
    if (!r.ok) return r.error;
    await refreshFromServer();
    return null;
  }

  Future<String?> updateMenuRemote(MenuModel menu) async {
    if (!_isApiConnected || !OperatorApiService.instance.hasToken) {
      updateMenu(menu);
      return null;
    }
    final r = await OperatorApiService.instance.updateMenuResult(menu);
    if (!r.ok) return r.error;
    await refreshFromServer();
    return null;
  }

  Future<String?> deleteMenuRemote(int id) async {
    if (!_isApiConnected || !OperatorApiService.instance.hasToken) {
      deleteMenu(id);
      return null;
    }
    final r = await OperatorApiService.instance.deleteMenuResult(id);
    if (!r.ok) return r.error;
    await refreshFromServer();
    return null;
  }

  Future<String?> saveCategoriesRemote(List<CategoryModel> list) async {
    if (!_isApiConnected || !OperatorApiService.instance.hasToken) {
      saveCategories(list);
      return null;
    }
    final r = await OperatorApiService.instance
        .syncCategoriesResult(list, _serverCategoryIds);
    if (!r.ok) return r.error;
    await refreshFromServer();
    return null;
  }

  void addCategory(String name) {
    if (name.trim().isEmpty) return;
    final newId = _categories.isEmpty
        ? 1
        : (_categories.map((c) => c.categoryId).reduce((a, b) => a > b ? a : b) + 1);
    _categories.add(CategoryModel(
      categoryId: newId,
      name: name.trim(),
      order: _categories.length,
    ));
    notifyListeners();
    if (_isApiConnected) {
      unawaited(saveCategoriesRemote(List<CategoryModel>.from(_categories)));
    }
  }

  void updateCategory(int id, String newName) {
    final index = _categories.indexWhere((c) => c.categoryId == id);
    if (index != -1 && newName.trim().isNotEmpty) {
      _categories[index].name = newName.trim();
      notifyListeners();
      if (_isApiConnected) {
        unawaited(saveCategoriesRemote(List<CategoryModel>.from(_categories)));
      }
    }
  }

  void deleteCategory(int id) {
    _categories.removeWhere((c) => c.categoryId == id);
    notifyListeners();
    if (_isApiConnected) {
      unawaited(saveCategoriesRemote(List<CategoryModel>.from(_categories)));
    }
  }

  void reorderCategories(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _categories.removeAt(oldIndex);
    _categories.insert(newIndex, item);
    for (int i = 0; i < _categories.length; i++) {
      _categories[i].order = i;
    }
    notifyListeners();
  }

  void saveCategories(List<CategoryModel> updatedCategories) {
    _categories.clear();
    for (int i = 0; i < updatedCategories.length; i++) {
      _categories.add(updatedCategories[i].copyWith(order: i));
    }
    notifyListeners();
    if (_isApiConnected) {
      unawaited(saveCategoriesRemote(List<CategoryModel>.from(_categories)));
    }
  }

  // Menus (F016 & F018)
  final List<MenuModel> _menus = [];
  List<MenuModel> get menus => List.unmodifiable(_menus);

  int get totalStock => _menus.fold<int>(0, (sum, m) => sum + m.stock);
  int get totalCapacity => _menus.fold<int>(0, (sum, m) => sum + m.slotCapacity);
  List<MenuModel> get lowStockMenus => _menus.where((m) => m.stock <= m.minStock).toList();

  MenuModel? getMenuById(int id) {
    try {
      return _menus.firstWhere((m) => m.menuId == id);
    } catch (_) {
      return null;
    }
  }

  void addMenu(MenuModel menu) {
    final newId = _menus.isEmpty
        ? 1
        : (_menus.map((m) => m.menuId).reduce((a, b) => a > b ? a : b) + 1);
    // Atur stok maksimal 10 porsi per menu
    final clampedStock = menu.stock.clamp(0, 10);
    _menus.add(menu.copyWith(
      menuId: newId,
      stock: clampedStock,
      slotCapacity: 10,
    ));
    notifyListeners();
  }

  void updateMenu(MenuModel updated) {
    final index = _menus.indexWhere((m) => m.menuId == updated.menuId);
    if (index != -1) {
      final clampedStock = updated.stock.clamp(0, 10);
      _menus[index] = updated.copyWith(
        stock: clampedStock,
        slotCapacity: 10,
      );
      notifyListeners();
    }
  }

  void deleteMenu(int id) {
    _menus.removeWhere((m) => m.menuId == id);
    notifyListeners();
  }

  final List<RestockLogModel> _restockLogs = [];
  List<RestockLogModel> get restockLogs => List.unmodifiable(_restockLogs);

  bool restockMenu(int id, int qtyAdded, {String note = 'Restock rutin tray mesin'}) {
    if (qtyAdded <= 0) return false;
    final index = _menus.indexWhere((m) => m.menuId == id);
    if (index != -1) {
      final current = _menus[index];
      final stockBefore = current.stock;
      const maxLimit = 10;
      final newStock = (current.stock + qtyAdded).clamp(0, maxLimit);
      if (newStock == stockBefore) {
        return false; // Sudah mencapai batas maksimal 10 porsi
      }
      _menus[index] = current.copyWith(stock: newStock, slotCapacity: maxLimit);

      // Record to restock_logs (SKPPL F020 & F021)
      final newLogId = _restockLogs.isEmpty ? 1 : (_restockLogs.first.restockLogId + 1);
      _restockLogs.insert(
        0,
        RestockLogModel(
          restockLogId: newLogId,
          menuId: current.menuId,
          menuName: current.name,
          operatorId: _currentOperator?.operatorId ?? 1,
          operatorName: _currentOperator?.name ?? 'Pak Kemas',
          qtyAdded: newStock - stockBefore,
          stockBefore: stockBefore,
          stockAfter: newStock,
          note: note,
          createdAt: DateTime.now(),
        ),
      );

      notifyListeners();
      if (_isApiConnected) {
        unawaited(_restockMenuRemote(id, newStock - stockBefore, note));
      }
      return true;
    }
    return false;
  }

  Future<void> _restockMenuRemote(int id, int qtyAdded, String note) async {
    final updated =
        await OperatorApiService.instance.restockMenu(id, qtyAdded, note);
    if (updated != null) {
      await refreshFromServer();
    }
  }

  // Live Orders Monitoring (F015)
  final List<OrderModel> _orders = [];
  List<OrderModel> get orders => List.unmodifiable(_orders);

  int get activeOrdersCount => _orders.where((o) => o.status == 'diproses' || o.status == 'siap_diambil').length;

  void updateOrderStatus(int orderId, String newStatus) {
    final index = _orders.indexWhere((o) => o.orderId == orderId);
    if (index != -1) {
      _orders[index].status = newStatus;
      notifyListeners();
    }
  }

  bool placeOrder({
    required int menuId,
  }) {
    final index = _menus.indexWhere((m) => m.menuId == menuId);
    if (index == -1) return false;

    final menu = _menus[index];
    if (menu.stock < 1) {
      return false;
    }

    final newStock = (menu.stock - 1).clamp(0, 10);
    _menus[index] = menu.copyWith(stock: newStock);

    final newId = _orders.isEmpty ? 1 : (_orders.map((o) => o.orderId).reduce((a, b) => a > b ? a : b) + 1);
    final queueNum = 'A-0${newId.toString().padLeft(2, '0')}';
    final randomCode = 'ORD-${DateTime.now().year}${DateTime.now().month.toString().padLeft(2, '0')}${DateTime.now().day.toString().padLeft(2, '0')}-${100 + newId}';

    final newOrder = OrderModel(
      orderId: newId,
      orderCode: randomCode,
      menuId: menu.menuId,
      menuName: menu.name,
      queueNumber: queueNum,
      totalAmount: menu.price,
      status: 'diproses',
      paidAt: DateTime.now(),
    );

    _orders.insert(0, newOrder);
    notifyListeners();
    return true;
  }

  void simulateIncomingOrder() {
    final availableMenus = _menus.where((m) => m.stock > 0).toList();
    if (availableMenus.isEmpty) return;

    final newId = _orders.isEmpty ? 1 : (_orders.map((o) => o.orderId).reduce((a, b) => a > b ? a : b) + 1);
    final queueNum = 'A-0${newId.toString().padLeft(2, '0')}';
    final randomCode = 'ORD-${DateTime.now().year}${DateTime.now().month.toString().padLeft(2, '0')}${DateTime.now().day.toString().padLeft(2, '0')}-${100 + newId}';

    final sampleMenu = availableMenus[(newId - 1) % availableMenus.length];

    final newStock = (sampleMenu.stock - 1).clamp(0, 10);
    final menuIndex = _menus.indexWhere((m) => m.menuId == sampleMenu.menuId);
    if (menuIndex != -1) {
      _menus[menuIndex] = sampleMenu.copyWith(stock: newStock);
    }

    final newOrder = OrderModel(
      orderId: newId,
      orderCode: randomCode,
      menuId: sampleMenu.menuId,
      menuName: sampleMenu.name,
      queueNumber: queueNum,
      totalAmount: sampleMenu.price,
      status: 'diproses',
      paidAt: DateTime.now(),
    );

    _orders.insert(0, newOrder);
    notifyListeners();
  }

  SalesReportData getSalesReport(SalesPeriod period) {
    if (_isApiConnected && _liveReports.containsKey(period)) {
      return _liveReports[period]!;
    }

    switch (period) {
      case SalesPeriod.daily:
        return SalesReportData(
          period: SalesPeriod.daily,
          totalRevenueDisplay: 'Rp 2,8 Jt',
          totalPortions: 70,
          peakSummary: 'Puncak: 12.00 - 13.00 (28 Porsi)',
          dailyTrends: [
            SalesDailyTrend(dayName: '08:00', count: 8),
            SalesDailyTrend(dayName: '10:00', count: 12),
            SalesDailyTrend(dayName: '12:00', count: 28, isPeak: true),
            SalesDailyTrend(dayName: '14:00', count: 10),
            SalesDailyTrend(dayName: '16:00', count: 6),
            SalesDailyTrend(dayName: '18:00', count: 18),
            SalesDailyTrend(dayName: '20:00', count: 12),
          ],
          menuSales: [
            MenuSalesStat(
              menuName: 'Mie Tarempa Kering',
              portionsSold: 28,
              totalRevenue: 700000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Basah',
              portionsSold: 22,
              totalRevenue: 616000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Lembab',
              portionsSold: 20,
              totalRevenue: 540000,
            ),
          ],
        );

      case SalesPeriod.weekly:
        return SalesReportData(
          period: SalesPeriod.weekly,
          totalRevenueDisplay: 'Rp 19 Jt',
          totalPortions: 482,
          peakSummary: 'Puncak: Jum (94 Porsi)',
          dailyTrends: [
            SalesDailyTrend(dayName: 'Sen', count: 54),
            SalesDailyTrend(dayName: 'Sel', count: 62),
            SalesDailyTrend(dayName: 'Rab', count: 58),
            SalesDailyTrend(dayName: 'Kam', count: 70),
            SalesDailyTrend(dayName: 'Jum', count: 94, isPeak: true),
            SalesDailyTrend(dayName: 'Sab', count: 82),
            SalesDailyTrend(dayName: 'Min', count: 62),
          ],
          menuSales: [
            MenuSalesStat(
              menuName: 'Mie Tarempa Kering',
              portionsSold: 148,
              totalRevenue: 3700000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Basah',
              portionsSold: 132,
              totalRevenue: 3696000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Lembab',
              portionsSold: 112,
              totalRevenue: 3024000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Goreng',
              portionsSold: 90,
              totalRevenue: 2340000,
            ),
          ],
        );

      case SalesPeriod.monthly:
        return SalesReportData(
          period: SalesPeriod.monthly,
          totalRevenueDisplay: 'Rp 78 Jt',
          totalPortions: 1940,
          peakSummary: 'Puncak: Minggu ke-3 (540 Porsi)',
          dailyTrends: [
            SalesDailyTrend(dayName: 'M-1', count: 420),
            SalesDailyTrend(dayName: 'M-2', count: 490),
            SalesDailyTrend(dayName: 'M-3', count: 540, isPeak: true),
            SalesDailyTrend(dayName: 'M-4', count: 490),
          ],
          menuSales: [
            MenuSalesStat(
              menuName: 'Mie Tarempa Kering',
              portionsSold: 610,
              totalRevenue: 15250000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Basah',
              portionsSold: 540,
              totalRevenue: 15120000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Lembab',
              portionsSold: 450,
              totalRevenue: 12150000,
            ),
            MenuSalesStat(
              menuName: 'Mie Tarempa Goreng',
              portionsSold: 340,
              totalRevenue: 8840000,
            ),
          ],
        );
    }
  }

  void _initializeSeedData() {
    _menus.addAll([
      const MenuModel(
        menuId: 1,
        categoryId: 1,
        name: 'Mie Tarempa Kering',
        description: 'Mie pipih khas Tarempa disajikan kering tanpa kuah, dengan taburan suwiran ikan tongkol gurih, tauge, dan bawang goreng renyah.',
        price: 25000,
        imageUrl: 'assets/images/menu/mie-ayam.jpg',
        stock: 10,
        slotCapacity: 10,
        minStock: 2,
      ),
      const MenuModel(
        menuId: 2,
        categoryId: 2,
        name: 'Mie Tarempa Basah',
        description: 'Mie Tarempa dengan kuah merah kental gurih khas Kepri berlimpah bumbu rempah dan suwiran ikan tongkol segar.',
        price: 28000,
        imageUrl: 'assets/images/menu/soto-ayam-bening.jpg',
        stock: 10,
        slotCapacity: 10,
        minStock: 2,
      ),
      const MenuModel(
        menuId: 3,
        categoryId: 3,
        name: 'Mie Tarempa Lembab',
        description: 'Mie Tarempa bertekstur lembab dengan sedikit kuah kental gurih, orak-arik telur, dan suwiran ikan tongkol lezat.',
        price: 27000,
        imageUrl: 'assets/images/menu/bihun-goreng-sayur.jpg',
        stock: 10,
        slotCapacity: 10,
        minStock: 2,
      ),
      const MenuModel(
        menuId: 4,
        categoryId: 4,
        name: 'Mie Tarempa Goreng',
        description: 'Mie Tarempa digoreng dengan bumbu spesial kecap gurih wangi wok-hei, disajikan dengan suwiran tongkol, acar mentimun, dan kerupuk.',
        price: 26000,
        imageUrl: 'assets/images/menu/nasi-goreng.jpg',
        stock: 10,
        slotCapacity: 10,
        minStock: 2,
      ),
      const MenuModel(
        menuId: 5,
        categoryId: 5,
        name: 'Mie Tarempa Rebus',
        description: 'Mie Tarempa dalam kuah kaldu ikan bening segar nan gurih, disajikan hangat dengan sawi hijau dan telur.',
        price: 28000,
        imageUrl: 'assets/images/menu/bakso-sapi.jpg',
        stock: 10,
        slotCapacity: 10,
        minStock: 2,
      ),
    ]);

    _restockLogs.addAll([
      RestockLogModel(
        restockLogId: 101,
        menuId: 1,
        menuName: 'Mie Tarempa Kering',
        operatorId: 1,
        operatorName: 'Pak Kemas',
        qtyAdded: 4,
        stockBefore: 6,
        stockAfter: 10,
        note: 'Restock shift pagi tray 1',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      RestockLogModel(
        restockLogId: 102,
        menuId: 2,
        menuName: 'Mie Tarempa Basah',
        operatorId: 1,
        operatorName: 'Pak Kemas',
        qtyAdded: 3,
        stockBefore: 7,
        stockAfter: 10,
        note: 'Pengisian ulang setelah lonjakan makan siang',
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
      RestockLogModel(
        restockLogId: 103,
        menuId: 3,
        menuName: 'Mie Tarempa Lembab',
        operatorId: 1,
        operatorName: 'Pak Kemas',
        qtyAdded: 2,
        stockBefore: 8,
        stockAfter: 10,
        note: 'Restock produk baru dari dapur sentral',
        createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      ),
      RestockLogModel(
        restockLogId: 104,
        menuId: 4,
        menuName: 'Mie Tarempa Goreng',
        operatorId: 1,
        operatorName: 'Pak Kemas',
        qtyAdded: 5,
        stockBefore: 5,
        stockAfter: 10,
        note: 'Restock harian tray 4',
        createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 8)),
      ),
    ]);

    _orders.addAll([
      OrderModel(
        orderId: 1,
        orderCode: 'ORD-20261019-001',
        menuId: 3,
        menuName: 'Mie Tarempa Lembab',
        queueNumber: 'A-01',
        totalAmount: 27000,
        status: 'diproses',
        paidAt: DateTime.now().subtract(const Duration(minutes: 2)),
      ),
      OrderModel(
        orderId: 2,
        orderCode: 'ORD-20261019-002',
        menuId: 1,
        menuName: 'Mie Tarempa Kering',
        queueNumber: 'A-02',
        totalAmount: 25000,
        status: 'siap_diambil',
        paidAt: DateTime.now().subtract(const Duration(minutes: 8)),
      ),
      OrderModel(
        orderId: 3,
        orderCode: 'ORD-20261019-003',
        menuId: 2,
        menuName: 'Mie Tarempa Basah',
        queueNumber: 'A-03',
        totalAmount: 28000,
        status: 'selesai',
        paidAt: DateTime.now().subtract(const Duration(minutes: 25)),
      ),
      OrderModel(
        orderId: 4,
        orderCode: 'ORD-20261019-004',
        menuId: 4,
        menuName: 'Mie Tarempa Goreng',
        queueNumber: 'A-04',
        totalAmount: 26000,
        status: 'menunggu_pembayaran',
        paidAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    ]);
  }
}