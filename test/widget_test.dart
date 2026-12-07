import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:stockroom/core/app_scope.dart';
import 'package:stockroom/core/network/api_client.dart';
import 'package:stockroom/core/network/token_storage.dart';
import 'package:stockroom/features/products/presentation/products_page.dart';
import 'package:stockroom/main.dart';

/// Backend mock stateful untuk menguji alur penuh Stockroom di Flutter.
class _FakeStockroomBackend {
  final List<Map<String, dynamic>> categories = [
    {
      'id': 1,
      'name': 'Elektronik',
      'description': 'Perangkat elektronik kantor',
      'iconKey': 'devices',
      'productCount': 1,
      'createdAt': '2026-12-01T00:00:00Z',
      'updatedAt': '2026-12-01T00:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> products = [
    {
      'id': 1,
      'name': 'Laptop Lenovo ThinkPad',
      'sku': 'PRD-1001',
      'description': 'Laptop kerja',
      'categoryId': 1,
      'categoryName': 'Elektronik',
      'categoryIconKey': 'devices',
      'quantity': 10,
      'unit': 'unit',
      'minStockThreshold': 5,
      'purchasePrice': 12500000,
      'sellingPrice': 14000000,
      'imageUrl': null,
      'isLowStock': false,
      'isOutOfStock': false,
      'createdAt': '2026-12-01T00:00:00Z',
      'updatedAt': '2026-12-01T00:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> transactions = [];
  int _nextProductId = 2;
  int _nextTxId = 1;

  http.Client createClient() {
    return MockClient((request) async {
      final path = request.url.path;
      final method = request.method;

      if (path == '/api/auth/login' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['email'] == 'admin@stockroom.id' &&
            body['password'] == 'Stockroom123!') {
          return _ok({
            'token': 'fake-jwt-token',
            'expiresAt': '2027-01-01T00:00:00Z',
            'user': {
              'id': 1,
              'fullName': 'Admin Gudang',
              'email': 'admin@stockroom.id',
              'role': 'Admin',
              'avatarInitials': 'AG',
              'createdAt': '2026-12-01T00:00:00Z',
            },
          });
        }
        return _err(401, 'Email atau kata sandi salah.');
      }

      if (path == '/api/categories' && method == 'GET') {
        return _ok(categories);
      }

      if (path == '/api/products' && method == 'GET') {
        return _ok({
          'items': products,
          'totalCount': products.length,
          'page': 1,
          'pageSize': 50,
          'totalPages': 1,
        });
      }

      if (path == '/api/products' && method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final sku = body['sku'].toString().toUpperCase();
        if (products.any((p) => p['sku'] == sku)) {
          return _err(409, "SKU '$sku' sudah digunakan oleh produk lain.");
        }
        final created = {
          'id': _nextProductId++,
          'name': body['name'],
          'sku': sku,
          'description': body['description'],
          'categoryId': body['categoryId'],
          'categoryName': 'Elektronik',
          'categoryIconKey': 'devices',
          'quantity': body['quantity'],
          'unit': body['unit'] ?? 'unit',
          'minStockThreshold': body['minStockThreshold'] ?? 5,
          'purchasePrice': body['purchasePrice'] ?? 0,
          'sellingPrice': body['sellingPrice'],
          'imageUrl': body['imageUrl'],
          'isLowStock': false,
          'isOutOfStock': false,
          'createdAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        };
        products.add(created);
        return _ok(created, status: 201);
      }

      if (path == '/api/inventory/stock-in' && method == 'POST') {
        return _handleMovement(request.body, isInbound: true);
      }

      if (path == '/api/inventory/stock-out' && method == 'POST') {
        return _handleMovement(request.body, isInbound: false);
      }

      if (path == '/api/inventory/transactions' && method == 'GET') {
        return _ok({
          'items': transactions,
          'totalCount': transactions.length,
          'page': 1,
          'pageSize': 50,
          'totalPages': 1,
        });
      }

      if (path == '/api/dashboard/summary' && method == 'GET') {
        final totalStock = products.fold<int>(
          0,
          (sum, p) => sum + (p['quantity'] as int),
        );
        final totalVal = products.fold<num>(
          0,
          (sum, p) => sum + ((p['quantity'] as int) * (p['purchasePrice'] as num)),
        );
        return _ok({
          'totalProducts': products.length,
          'totalCategories': categories.length,
          'totalStockQuantity': totalStock,
          'totalInventoryValue': totalVal,
          'lowStockCount': 0,
          'outOfStockCount': 0,
          'todayTransactionsCount': transactions.length,
          'stockInCountPeriod': transactions.where((t) => t['type'] == 'StockIn').length,
          'stockInQuantityPeriod': transactions
              .where((t) => t['type'] == 'StockIn')
              .fold<int>(0, (s, t) => s + (t['quantity'] as int)),
          'stockOutCountPeriod': transactions.where((t) => t['type'] == 'StockOut').length,
          'stockOutQuantityPeriod': transactions
              .where((t) => t['type'] == 'StockOut')
              .fold<int>(0, (s, t) => s + (t['quantity'] as int)),
          'recentTransactions': transactions.take(5).toList(),
        });
      }

      if (path == '/api/dashboard/stock-movements' && method == 'GET') {
        return _ok([
          {'date': '2026-12-04T00:00:00Z', 'label': 'Jum', 'stockIn': 5, 'stockOut': 2},
        ]);
      }

      if (path == '/api/dashboard/low-stock' && method == 'GET') {
        return _ok([]);
      }

      if (path == '/api/reports/inventory' && method == 'GET') {
        return _ok({
          'totalProducts': products.length,
          'totalCategories': categories.length,
          'totalStockQuantity': 10,
          'totalInventoryValue': 125000000,
          'lowStockCount': 0,
          'outOfStockCount': 0,
          'categoryDistribution': [
            {
              'categoryId': 1,
              'categoryName': 'Elektronik',
              'productCount': products.length,
              'totalQuantity': 10,
              'totalValue': 125000000,
            }
          ],
          'lowStockItems': [],
          'outOfStockItems': [],
        });
      }

      if (path == '/api/reports/stock-movements' && method == 'GET') {
        return _ok({
          'startDate': '2026-11-21T00:00:00Z',
          'endDate': '2026-12-04T00:00:00Z',
          'totalStockInTransactions': 0,
          'totalStockOutTransactions': 0,
          'totalStockInQuantity': 0,
          'totalStockOutQuantity': 0,
          'dailySeries': [],
          'topMovedProducts': [],
        });
      }

      return _err(404, 'Not found: $method $path');
    });
  }

  http.Response _handleMovement(String rawBody, {required bool isInbound}) {
    final body = jsonDecode(rawBody) as Map<String, dynamic>;
    final productId = body['productId'] as int;
    final qty = body['quantity'] as int;
    final product = products.firstWhere((p) => p['id'] == productId);
    final prev = product['quantity'] as int;
    final next = isInbound ? prev + qty : prev - qty;
    if (next < 0) {
      return _err(400, 'Stok tidak mencukupi. Stok tersedia hanya $prev unit.');
    }
    product['quantity'] = next;
    final tx = {
      'id': _nextTxId++,
      'transactionCode': 'TRX-20261204-00$_nextTxId',
      'productId': productId,
      'productName': product['name'],
      'productSku': product['sku'],
      'productUnit': product['unit'],
      'type': isInbound ? 'StockIn' : 'StockOut',
      'quantity': qty,
      'previousStock': prev,
      'updatedStock': next,
      'transactionDate': DateTime.now().toIso8601String(),
      'partnerName': body['partnerName'],
      'notes': body['notes'],
      'userId': 1,
      'userName': 'Admin Gudang',
      'createdAt': DateTime.now().toIso8601String(),
    };
    transactions.insert(0, tx);
    return _ok(tx, status: 201);
  }

  http.Response _ok(dynamic data, {int status = 200}) => http.Response(
        jsonEncode({'success': true, 'message': 'OK', 'data': data}),
        status,
        headers: {'content-type': 'application/json'},
      );

  http.Response _err(int status, String message) => http.Response(
        jsonEncode({'success': false, 'message': message}),
        status,
        headers: {'content-type': 'application/json'},
      );
}

void main() {
  testWidgets('Alur login, navigasi 5 tab, dan transaksi stok berjalan end-to-end',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final backend = _FakeStockroomBackend();
    final tokenStorage = MemoryTokenStorage();
    final apiClient = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: backend.createClient(),
      baseUrl: 'http://localhost:5080',
    );
    final deps = StockroomDependencies.create(
      tokenStorage: tokenStorage,
      apiClient: apiClient,
    );

    await tester.pumpWidget(StockroomApp(dependencies: deps));
    await tester.pumpAndSettle();

    // 1. Layar Login tampil saat belum autentikasi
    expect(find.text('Masuk ke akun Anda'), findsOneWidget);

    // 2. Uji login dengan kredensial salah -> menampilkan pesan error
    await tester.enterText(find.byType(TextFormField).at(0), 'admin@stockroom.id');
    await tester.enterText(find.byType(TextFormField).at(1), 'salah123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);

    // 3. Login dengan kredensial benar -> masuk ke Dashboard
    await tester.enterText(find.byType(TextFormField).at(1), 'Stockroom123!');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Total Produk'), findsOneWidget);

    // 4. Navigasi ke tab Produk & verifikasi produk dari API tampil
    await tester.tap(find.text('Produk').last);
    await tester.pumpAndSettle();
    expect(find.text('Katalog Produk'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Laptop Lenovo ThinkPad'),
      200,
      scrollable: find.descendant(
        of: find.byType(ProductsPage),
        matching: find.byType(Scrollable),
      ).first,
    );
    expect(find.text('Laptop Lenovo ThinkPad'), findsOneWidget);

    // 5. Catat Stok Masuk via FAB -> stok bertambah dari 10 ke 15
    await tester.tap(find.text('Catat Stok'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stok Masuk').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Jumlah (unit)'), '5');
    await tester.tap(find.widgetWithText(FilledButton, 'Konfirmasi'));
    await tester.pumpAndSettle();

    expect(backend.products.first['quantity'], 15);
    expect(backend.transactions.length, 1);

    // 6. Uji validasi Stok Keluar melebihi stok tersedia (16 > 15) -> ditolak
    await tester.tap(find.text('Catat Stok'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stok Keluar').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Jumlah (unit)'), '16');
    await tester.tap(find.widgetWithText(FilledButton, 'Konfirmasi'));
    await tester.pumpAndSettle();
    expect(find.text('Stok tersedia hanya 15 unit'), findsOneWidget);
    expect(backend.products.first['quantity'], 15);

    // 7. Catat Stok Keluar valid (3 unit) -> stok berkurang menjadi 12
    await tester.enterText(find.widgetWithText(TextFormField, 'Jumlah (unit)'), '3');
    await tester.tap(find.widgetWithText(FilledButton, 'Konfirmasi'));
    await tester.pumpAndSettle();
    expect(backend.products.first['quantity'], 12);
    expect(backend.transactions.length, 2);

    // 8. Navigasi ke tab Transaksi, Laporan, dan Profil
    await tester.tap(find.text('Transaksi').last);
    await tester.pumpAndSettle();
    expect(find.text('Transaksi Stok'), findsOneWidget);

    await tester.tap(find.text('Laporan').last);
    await tester.pumpAndSettle();
    expect(find.text('Laporan & Analitik'), findsOneWidget);

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Admin Gudang'), findsOneWidget);
  });
}
