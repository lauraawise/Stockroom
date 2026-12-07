import 'package:flutter/material.dart';

import '../features/authentication/data/auth_repository.dart';
import '../features/authentication/presentation/auth_controller.dart';
import '../features/categories/data/category_repository.dart';
import '../features/categories/presentation/categories_controller.dart';
import '../features/dashboard/data/dashboard_repository.dart';
import '../features/dashboard/presentation/dashboard_controller.dart';
import '../features/products/data/product_repository.dart';
import '../features/products/presentation/products_controller.dart';
import '../features/reports/data/report_repository.dart';
import '../features/reports/presentation/reports_controller.dart';
import '../features/transactions/data/inventory_repository.dart';
import '../features/transactions/presentation/transactions_controller.dart';
import 'network/api_client.dart';
import 'network/token_storage.dart';
import 'theme/theme_controller.dart';

/// Wadah dependensi dan controller aplikasi yang disuntikkan ke seluruh pohon widget.
class StockroomDependencies {
  StockroomDependencies({
    required this.apiClient,
    required this.tokenStorage,
    required this.preferences,
    required this.auth,
    required this.categories,
    required this.products,
    required this.transactions,
    required this.dashboard,
    required this.reports,
  });

  factory StockroomDependencies.create({
    TokenStorage? tokenStorage,
    ApiClient? apiClient,
  }) {
    final storage = tokenStorage ?? SecureTokenStorage();
    final client = apiClient ?? ApiClient(tokenStorage: storage);
    final preferences = AppPreferencesController();
    final auth = AuthController(
      repository: AuthRepository(client),
      tokenStorage: storage,
    );
    client.setOnUnauthorized(auth.handleUnauthorized);

    return StockroomDependencies(
      apiClient: client,
      tokenStorage: storage,
      preferences: preferences,
      auth: auth,
      categories: CategoriesController(CategoryRepository(client)),
      products: ProductsController(ProductRepository(client)),
      transactions: TransactionsController(InventoryRepository(client)),
      dashboard: DashboardController(DashboardRepository(client)),
      reports: ReportsController(ReportRepository(client)),
    );
  }

  final ApiClient apiClient;
  final TokenStorage tokenStorage;
  final AppPreferencesController preferences;
  final AuthController auth;
  final CategoriesController categories;
  final ProductsController products;
  final TransactionsController transactions;
  final DashboardController dashboard;
  final ReportsController reports;

  /// Memuat ulang seluruh data operasional setelah autentikasi atau perubahan stok.
  Future<void> refreshAllData() async {
    await Future.wait([
      dashboard.load(),
      categories.load(),
      products.load(),
      transactions.load(),
      reports.load(),
    ]);
  }
}

class StockroomScope extends InheritedWidget {
  const StockroomScope({
    super.key,
    required this.deps,
    required super.child,
  });

  final StockroomDependencies deps;

  static StockroomDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StockroomScope>();
    assert(scope != null, 'StockroomScope tidak ditemukan pada pohon widget.');
    return scope!.deps;
  }

  @override
  bool updateShouldNotify(StockroomScope oldWidget) => deps != oldWidget.deps;
}
