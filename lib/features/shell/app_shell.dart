import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../dashboard/presentation/dashboard_page.dart';
import '../products/presentation/products_page.dart';
import '../profile/presentation/profile_page.dart';
import '../reports/presentation/reports_page.dart';
import '../transactions/domain/inventory_transaction.dart';
import '../transactions/presentation/stock_movement_sheet.dart';
import '../transactions/presentation/transactions_page.dart';

/// Kerangka navigasi utama dengan 5 modul konsisten pada mobile dan layar lebar.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _navItems = [
    (Icons.grid_view_rounded, 'Dashboard'),
    (Icons.inventory_2_outlined, 'Produk'),
    (Icons.swap_horiz_rounded, 'Transaksi'),
    (Icons.bar_chart_rounded, 'Laporan'),
    (Icons.person_outline_rounded, 'Profil'),
  ];

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  Future<void> _openQuickMovement() async {
    final type = await showModalBottomSheet<TransactionType>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Catat Pergerakan Stok',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.successSoft,
                  child: Icon(Icons.south_west_rounded, color: AppColors.success),
                ),
                title: const Text('Stok Masuk', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Tambah stok barang dari pemasok atau retur'),
                onTap: () => Navigator.pop(sheetContext, TransactionType.stockIn),
              ),
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.warningSoft,
                  child: Icon(Icons.north_east_rounded, color: Color(0xFFB56203)),
                ),
                title: const Text('Stok Keluar', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Catat pengeluaran atau pengiriman barang'),
                onTap: () => Navigator.pop(sheetContext, TransactionType.stockOut),
              ),
            ],
          ),
        ),
      ),
    );
    if (type == null || !mounted) return;
    final tx = await showStockMovementDialog(context, initialType: type);
    if (tx != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${tx.type.label} dicatat (${tx.productName}).'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 850;
        final pages = [
          DashboardPage(onNavigateTab: _selectTab),
          const ProductsPage(),
          const TransactionsPage(),
          const ReportsPage(),
          const ProfilePage(),
        ];

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 68,
            titleSpacing: wide ? 28 : 18,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.inventory_2_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Stockroom',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            actions: [
              ListenableBuilder(
                listenable: deps.dashboard,
                builder: (context, _) {
                  final alertCount = (deps.dashboard.summary?.lowStockCount ?? 0) +
                      (deps.dashboard.summary?.outOfStockCount ?? 0);
                  return IconButton(
                    tooltip: alertCount > 0
                        ? '$alertCount produk stok menipis/habis'
                        : 'Semua stok aman',
                    onPressed: () {
                      deps.products.setStockStatus('alert');
                      _selectTab(1);
                    },
                    icon: Badge(
                      isLabelVisible: alertCount > 0,
                      label: Text('$alertCount'),
                      child: const Icon(Icons.notifications_none_rounded),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Muat ulang data',
                onPressed: () => deps.refreshAllData(),
                icon: const Icon(Icons.refresh_rounded),
              ),
              ListenableBuilder(
                listenable: deps.auth,
                builder: (context, _) {
                  final initials = deps.auth.user?.avatarInitials ?? 'ST';
                  return Padding(
                    padding: const EdgeInsets.only(left: 4, right: 16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _selectTab(4),
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: AppColors.accentSoft,
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
                  labelType: NavigationRailLabelType.all,
                  leading: const SizedBox(height: 12),
                  destinations: [
                    for (final item in _navItems)
                      NavigationRailDestination(
                        icon: Icon(item.$1),
                        selectedIcon: Icon(item.$1),
                        label: Text(item.$2),
                      ),
                  ],
                ),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: pages,
                ),
              ),
            ],
          ),
          floatingActionButton: _selectedIndex <= 2
              ? FloatingActionButton.extended(
                  onPressed: _openQuickMovement,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.swap_vert_rounded),
                  label: const Text('Catat Stok'),
                )
              : null,
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
                  destinations: [
                    for (final item in _navItems)
                      NavigationDestination(
                        icon: Icon(item.$1),
                        label: item.$2,
                      ),
                  ],
                ),
        );
      },
    );
  }
}
