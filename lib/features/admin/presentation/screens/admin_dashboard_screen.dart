import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:bookhub2/core/theme/app_colors.dart';
import 'package:bookhub2/core/theme/app_spacing.dart';

const _lowStockLimit = 5;

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const _AccessDenied();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Could not verify admin permissions.')),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data?.data()?['role'] != 'admin') {
          return const _AccessDenied();
        }
        return const _AdminWorkspace();
      },
    );
  }
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Admin dashboard')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.admin_panel_settings_outlined,
              size: 58,
              color: AppColors.error,
            ),
            SizedBox(height: AppSpacing.md),
            Text(
              'You do not have access to the admin dashboard.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

class _AdminWorkspace extends StatefulWidget {
  const _AdminWorkspace();

  @override
  State<_AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<_AdminWorkspace> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      _OverviewTab(),
      _OrdersTab(),
      _BooksTab(),
      _CustomersTab(),
      _CategoriesTab(),
      _ActivityTab(),
    ];
    const labels = [
      'Overview',
      'Orders',
      'Books',
      'Users',
      'Categories',
      'Activity',
    ];
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            Container(
              width: 224,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(right: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 24, 18, 18),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.navy,
                          foregroundColor: Colors.white,
                          child: Icon(Icons.menu_book, size: 20),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'BookHub Admin',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: NavigationRail(
                      selectedIndex: _tab,
                      labelType: NavigationRailLabelType.all,
                      minWidth: 224,
                      groupAlignment: -1,
                      onDestinationSelected: (value) =>
                          setState(() => _tab = value),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.dashboard_outlined),
                          selectedIcon: Icon(Icons.dashboard),
                          label: Text('Overview'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.receipt_long_outlined),
                          selectedIcon: Icon(Icons.receipt_long),
                          label: Text('Orders'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.menu_book_outlined),
                          selectedIcon: Icon(Icons.menu_book),
                          label: Text('Books'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.people_outline),
                          selectedIcon: Icon(Icons.people),
                          label: Text('Users'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.category_outlined),
                          selectedIcon: Icon(Icons.category),
                          label: Text('Categories'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.history_outlined),
                          selectedIcon: Icon(Icons.history),
                          label: Text('Activity'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 72,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    alignment: Alignment.centerLeft,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(
                        bottom: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Text(
                      labels[_tab],
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1240),
                        child: pages[_tab],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'BookHub Admin',
          style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800),
        ),
        backgroundColor: AppColors.surface,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: pages[_tab],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Books',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Activity',
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatefulWidget {
  const _OverviewTab();

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  String _period = 'month';

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: firestore
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, ordersSnapshot) =>
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: firestore.collection('books').snapshots(),
            builder: (context, booksSnapshot) {
              if (!ordersSnapshot.hasData || !booksSnapshot.hasData) {
                if (ordersSnapshot.hasError || booksSnapshot.hasError) {
                  return const Center(
                    child: Text('Could not load dashboard data.'),
                  );
                }
                return const Center(child: CircularProgressIndicator());
              }
              final orders = ordersSnapshot.data!.docs;
              final books = booksSnapshot.data!.docs;
              final now = DateTime.now();
              final start = switch (_period) {
                'day' => DateTime(now.year, now.month, now.day),
                'year' => DateTime(now.year),
                'all' => DateTime(2000),
                _ => DateTime(now.year, now.month),
              };
              final previousStart = switch (_period) {
                'day' => start.subtract(const Duration(days: 1)),
                'year' => DateTime(now.year - 1),
                'all' => DateTime(2000),
                _ => DateTime(now.year, now.month - 1),
              };
              final previousEnd = switch (_period) {
                'day' => now.subtract(const Duration(days: 1)),
                'year' => DateTime(
                  now.year - 1,
                  now.month,
                  now.day,
                  now.hour,
                  now.minute,
                ),
                'all' => DateTime.now(),
                _ => DateTime(
                  now.year,
                  now.month - 1,
                  now.day
                      .clamp(1, DateTime(now.year, now.month, 0).day)
                      .toInt(),
                  now.hour,
                  now.minute,
                ),
              };
              final currentOrders = orders.where((order) {
                final createdAt = order.data()['createdAt'];
                final date = createdAt is Timestamp ? createdAt.toDate() : null;
                return date != null &&
                    !date.isBefore(start) &&
                    (date.isBefore(now) || _period == 'all');
              }).toList();
              final previousOrders = orders.where((order) {
                final createdAt = order.data()['createdAt'];
                final date = createdAt is Timestamp ? createdAt.toDate() : null;
                return date != null &&
                    !date.isBefore(previousStart) &&
                    date.isBefore(previousEnd);
              }).toList();
              final revenue = currentOrders.fold<double>(
                0,
                    (total, order) =>
                total +
                    ((order.data()['status'] == 'cancelled')
                        ? 0
                        : (order.data()['total'] as num?)?.toDouble() ?? 0),
              );
              final previousRevenue = previousOrders.fold<double>(
                0,
                    (total, order) =>
                total +
                    ((order.data()['status'] == 'cancelled')
                        ? 0
                        : (order.data()['total'] as num?)?.toDouble() ?? 0),
              );
              final growth = previousRevenue == 0
                  ? 0.0
                  : ((revenue - previousRevenue) / previousRevenue) * 100;
              final bookTitles = {
                for (final book in books)
                  book.id: book.data()['title'] as String? ?? 'Untitled',
              };
              final bookCategories = {
                for (final book in books)
                  book.id: book.data()['categoryId'] as String? ?? 'Other',
              };
              final salesByBook = <String, int>{};
              final salesByCategory = <String, double>{};
              for (final order in currentOrders) {
                if (order.data()['status'] == 'cancelled') continue;
                if (order.data()['items'] is! List) continue;
                for (final item in order.data()['items'] as List) {
                  if (item is! Map) continue;
                  final bookId = item['bookId']?.toString() ?? '';
                  final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
                  final price = (item['unitPrice'] as num?)?.toDouble() ?? 0;
                  if (bookId.isNotEmpty) {
                    salesByBook.update(
                      bookId,
                          (quantityTotal) => quantityTotal + quantity,
                      ifAbsent: () => quantity,
                    );
                    final categoryId = bookCategories[bookId] ?? 'Other';
                    salesByCategory.update(
                      categoryId,
                          (total) => total + price * quantity,
                      ifAbsent: () => price * quantity,
                    );
                  }
                }
              }
              final topBooks = salesByBook.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final topCategories = salesByCategory.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final overdue = orders.where((order) {
                final data = order.data();
                final status = data['status'] as String? ?? 'placed';
                final createdAt = data['createdAt'];
                if (status == 'delivered' ||
                    status == 'cancelled' ||
                    createdAt is! Timestamp) {
                  return false;
                }
                return now.difference(createdAt.toDate()).inDays >= 3;
              }).length;
              final dailySales = List<double>.filled(7, 0);
              final dailyOrderCounts = List<int>.filled(7, 0);
              for (final order in orders) {
                final createdAt = order.data()['createdAt'];
                if (createdAt is! Timestamp ||
                    order.data()['status'] == 'cancelled') {
                  continue;
                }
                final date = createdAt.toDate();
                final daysAgo = DateTime(
                  now.year,
                  now.month,
                  now.day,
                ).difference(DateTime(date.year, date.month, date.day)).inDays;
                if (daysAgo >= 0 && daysAgo < dailySales.length) {
                  dailySales[dailySales.length - 1 - daysAgo] +=
                      (order.data()['total'] as num?)?.toDouble() ?? 0;
                  dailyOrderCounts[dailyOrderCounts.length - 1 - daysAgo]++;
                }
              }
              final lowStock = books
                  .where(
                    (book) =>
                ((book.data()['stock'] as num?)?.toInt() ?? 0) <=
                    _lowStockLimit,
              )
                  .length;
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  const Text(
                    'Store overview',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<String>(
                    initialValue: _period,
                    decoration: const InputDecoration(
                      labelText: 'Reporting period',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'day', child: Text('Today')),
                      DropdownMenuItem(
                        value: 'month',
                        child: Text('This month'),
                      ),
                      DropdownMenuItem(value: 'year', child: Text('This year')),
                      DropdownMenuItem(value: 'all', child: Text('All time')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _period = value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: [
                      _MetricCard(
                        icon: Icons.payments_outlined,
                        label: 'Sales',
                        value: 'EGP ${revenue.toStringAsFixed(0)}',
                        color: AppColors.teal,
                      ),
                      _MetricCard(
                        icon: Icons.receipt_long_outlined,
                        label: 'Orders',
                        value: '${currentOrders.length}',
                        color: AppColors.actionBlue,
                      ),
                      _MetricCard(
                        icon: Icons.menu_book_outlined,
                        label: 'Books',
                        value: '${books.length}',
                        color: AppColors.navy,
                      ),
                      _MetricCard(
                        icon: Icons.warning_amber_rounded,
                        label: 'Low stock',
                        value: '$lowStock',
                        color: AppColors.error,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: ListTile(
                      leading: Icon(
                        growth >= 0 ? Icons.trending_up : Icons.trending_down,
                        color: growth >= 0 ? AppColors.teal : AppColors.error,
                      ),
                      title: Text(
                        'Sales ${growth >= 0 ? 'up' : 'down'} ${growth.abs().toStringAsFixed(1)}% vs previous period',
                      ),
                      subtitle: Text(
                        'Previous period: EGP ${previousRevenue.toStringAsFixed(0)}',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Revenue over the last 7 days',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SizedBox(
                            height: 115,
                            child: _SalesBars(values: dailySales),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const Text(
                            'Orders over the last 7 days',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                          SizedBox(
                            height: 100,
                            child: _SalesBars(
                              values: dailyOrderCounts
                                  .map((orderCount) => orderCount.toDouble())
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Top 5 books by units sold',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (topBooks.isEmpty)
                            const Text('No sales in this period.')
                          else
                            ...topBooks
                                .take(5)
                                .map(
                                  (entry) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  bookTitles[entry.key] ?? entry.key,
                                ),
                                trailing: Text('${entry.value} sold'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Revenue by category',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (topCategories.isEmpty)
                            const Text('No category sales in this period.')
                          else
                            ...topCategories
                                .take(5)
                                .map(
                                  (entry) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(entry.key),
                                trailing: Text(
                                  'EGP ${entry.value.toStringAsFixed(0)}',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (overdue > 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    Card(
                      color: AppColors.error.withValues(alpha: .08),
                      child: ListTile(
                        leading: const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.error,
                        ),
                        title: Text('$overdue overdue order(s)'),
                        subtitle: const Text(
                          'Placed or processing for 3 days or more.',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  const Text(
                    'Low-stock books',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (lowStock == 0)
                    const Text(
                      'All books have more than 5 copies in stock.',
                      style: TextStyle(color: AppColors.textSecondary),
                    )
                  else
                    ...books
                        .where(
                          (book) =>
                      ((book.data()['stock'] as num?)?.toInt() ?? 0) <=
                          _lowStockLimit,
                    )
                        .map(
                          (book) => Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.error,
                          ),
                          title: Text(
                            book.data()['title'] as String? ?? 'Untitled',
                          ),
                          trailing: Text(
                            '${(book.data()['stock'] as num?)?.toInt() ?? 0} left',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
    );
  }
}

class _SalesBars extends StatelessWidget {
  const _SalesBars({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final maxValue = values.fold<double>(
      0,
          (maximum, value) => value > maximum ? value : maximum,
    );
    final today = DateTime.now();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(values.length, (index) {
        final date = today.subtract(Duration(days: values.length - index - 1));
        final height = maxValue == 0
            ? 6.0
            : (58 * values[index] / maxValue).clamp(6, 58).toDouble();
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (values[index] > 0)
                  Text(
                    values[index].toStringAsFixed(0),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 4),
                Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: index == values.length - 1
                        ? AppColors.actionBlue
                        : AppColors.actionBlue.withValues(alpha: .4),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${date.month}/${date.day}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 250,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: .12),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _OrdersTab extends StatefulWidget {
  const _OrdersTab();

  @override
  State<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<_OrdersTab> {
  String _query = '';
  String _statusFilter = 'all';
  DateTimeRange? _dateRange;
  final Set<String> _selectedOrders = {};

  static const _statuses = [
    'placed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  @override
  Widget build(
      BuildContext context,
      ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Could not load orders: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final allOrders = snapshot.data!.docs;
      final query = _query.trim().toLowerCase();
      final orders = allOrders.where((order) {
        final data = order.data();
        final status = data['status'] as String? ?? 'placed';
        final name = (data['customerName'] as String? ?? '').toLowerCase();
        final email = (data['customerEmail'] as String? ?? '').toLowerCase();
        final dateValue = data['createdAt'];
        final date = dateValue is Timestamp ? dateValue.toDate() : null;
        if (_statusFilter != 'all' && status != _statusFilter) return false;
        if (query.isNotEmpty &&
            !name.contains(query) &&
            !email.contains(query) &&
            !order.id.toLowerCase().contains(query)) {
          return false;
        }
        if (_dateRange != null &&
            (date == null ||
                date.isBefore(_dateRange!.start) ||
                !date.isBefore(_dateRange!.end.add(const Duration(days: 1))))) {
          return false;
        }
        return true;
      }).toList();
      if (allOrders.isEmpty) return const Center(child: Text('No orders yet.'));
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 360,
                  child: TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search ID, customer, email',
                    ),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: _statusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Order status',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text('All statuses'),
                      ),
                      ..._statuses.map(
                            (status) => DropdownMenuItem(
                          value: status,
                          child: Text(_statusLabel(status)),
                        ),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _statusFilter = value ?? 'all'),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      initialDateRange: _dateRange,
                    );
                    if (range != null) setState(() => _dateRange = range);
                  },
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    _dateRange == null
                        ? 'Date range'
                        : '${_dateRange!.start.month}/${_dateRange!.start.day} - ${_dateRange!.end.month}/${_dateRange!.end.day}',
                  ),
                ),
                if (_dateRange != null)
                  IconButton(
                    tooltip: 'Clear date filter',
                    onPressed: () => setState(() => _dateRange = null),
                    icon: const Icon(Icons.clear),
                  ),
                if (_selectedOrders.isNotEmpty)
                  SizedBox(
                    width: 200,
                    child: DropdownButtonFormField<String>(
                      initialValue: null,
                      decoration: InputDecoration(
                        labelText: 'Update ${_selectedOrders.length} selected',
                        border: const OutlineInputBorder(),
                      ),
                      items: _statuses
                          .map(
                            (status) => DropdownMenuItem(
                          value: status,
                          child: Text(_statusLabel(status)),
                        ),
                      )
                          .toList(),
                      onChanged: _applyBulkStatus,
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: orders.isEmpty
                      ? null
                      : () => _showOrdersCsv(context, orders),
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Export CSV'),
                ),
              ],
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? const Center(child: Text('No orders match these filters.'))
                : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              itemCount: orders.length,
              separatorBuilder: (_, _) =>
              const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final order = orders[index];
                final data = order.data();
                final status = data['status'] as String? ?? 'placed';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Checkbox(
                        value: _selectedOrders.contains(order.id),
                        onChanged: (selected) => setState(() {
                          if (selected == true) {
                            _selectedOrders.add(order.id);
                          } else {
                            _selectedOrders.remove(order.id);
                          }
                        }),
                      ),
                      onTap: () => _showOrderDetails(context, order),
                      title: Text(
                        data['customerName'] as String? ?? 'Customer',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length)} â€¢ EGP ${((data['total'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}\n${data['address'] as String? ?? ''}',
                      ),
                      isThreeLine: true,
                      trailing: DropdownButton<String>(
                        value: _statuses.contains(status)
                            ? status
                            : 'placed',
                        items: _statuses
                            .map(
                              (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          ),
                        )
                            .toList(),
                        onChanged: (value) => _updateOrderStatus(
                          context,
                          order,
                          data,
                          value,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );

  Future<void> _applyBulkStatus(String? status) async {
    if (status == null || _selectedOrders.isEmpty) return;
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    final selectedCount = _selectedOrders.length;
    final timestamp = FieldValue.serverTimestamp();
    for (final orderId in _selectedOrders) {
      final reference = firestore.collection('orders').doc(orderId);
      batch.update(reference, {'status': status, 'updatedAt': timestamp});
      batch.set(reference.collection('statusHistory').doc(), {
        'status': status,
        'changedAt': timestamp,
        'changedBy': FirebaseAuth.instance.currentUser?.email ?? '',
      });
      batch.set(firestore.collection('admin_activity').doc(), {
        'action': 'Bulk order status updated',
        'targetId': orderId,
        'status': status,
        'actorEmail': FirebaseAuth.instance.currentUser?.email ?? '',
        'actorId': FirebaseAuth.instance.currentUser?.uid ?? '',
        'createdAt': timestamp,
      });
    }
    try {
      await batch.commit();
      if (!mounted) return;
      setState(() => _selectedOrders.clear());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Updated $selectedCount orders.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update orders: $error')),
      );
    }
  }
}

Future<void> _showOrdersCsv(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> orders,
    ) async {
  String cell(Object? value) =>
      '"${(value?.toString() ?? '').replaceAll('"', '""')}"';
  final rows = <List<String>>[
    ['Order ID', 'Customer', 'Email', 'Phone', 'Address', 'Status', 'Total'],
    ...orders.map((order) {
      final data = order.data();
      return [
        cell(order.id),
        cell(data['customerName']),
        cell(data['customerEmail']),
        cell(data['phone']),
        cell(data['address']),
        cell(data['status']),
        cell(data['total']),
      ];
    }),
  ];
  final csv = rows.map((row) => row.join(',')).join('\n');
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Export ${orders.length} orders'),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(child: SelectableText(csv)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: csv));
            if (!dialogContext.mounted || !context.mounted) return;
            Navigator.pop(dialogContext);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('CSV copied to clipboard.')),
            );
          },
          icon: const Icon(Icons.copy),
          label: const Text('Copy CSV'),
        ),
      ],
    ),
  );
}

Future<void> _updateOrderStatus(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> order,
    Map<String, dynamic> data,
    String? value,
    ) async {
  if (value == null) return;
  final batch = FirebaseFirestore.instance.batch();
  final timestamp = FieldValue.serverTimestamp();
  batch.update(order.reference, {'status': value, 'updatedAt': timestamp});
  batch.set(order.reference.collection('statusHistory').doc(), {
    'status': value,
    'changedAt': timestamp,
    'changedBy': FirebaseAuth.instance.currentUser?.email ?? '',
  });
  batch.set(FirebaseFirestore.instance.collection('admin_activity').doc(), {
    'action': 'Order status updated',
    'targetId': order.id,
    'status': value,
    'actorEmail': FirebaseAuth.instance.currentUser?.email ?? '',
    'actorId': FirebaseAuth.instance.currentUser?.uid ?? '',
    'createdAt': timestamp,
  });
  final userId = data['userId'] as String?;
  if (userId != null && userId.isNotEmpty) {
    batch.update(
      FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('orders')
          .doc(order.id),
      {'status': value, 'updatedAt': timestamp},
    );
  }
  try {
    await batch.commit();
  } on FirebaseException catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not update order: ${error.message}')),
    );
  }
}

Future<void> _showOrderDetails(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> order,
    ) async {
  final data = order.data();
  final itemList = data['items'];
  QuerySnapshot<Map<String, dynamic>>? history;
  String? historyError;
  try {
    history = await order.reference
        .collection('statusHistory')
        .orderBy('changedAt', descending: true)
        .limit(10)
        .get();
  } on FirebaseException catch (error) {
    historyError = error.message ?? error.code;
  }
  if (!context.mounted) return;
  final note = TextEditingController(text: data['adminNote'] as String? ?? '');
  var savingNote = false;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(
          'Order ${order.id.substring(0, order.id.length > 10 ? 10 : order.id.length)}',
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _orderDetail(
                  'Customer',
                  data['customerName'] as String? ?? 'Customer',
                ),
                _orderDetail('Email', data['customerEmail'] as String? ?? ''),
                _orderDetail('Phone', data['phone'] as String? ?? ''),
                _orderDetail('Address', data['address'] as String? ?? ''),
                _orderDetail('Status', data['status'] as String? ?? 'placed'),
                _orderDetail(
                  'Total',
                  'EGP ${((data['total'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)}',
                ),
                const Divider(),
                const Text(
                  'Items',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                if (itemList is List)
                  ...itemList.whereType<Map>().map((item) {
                    final title = item['titleSnapshot'] as String? ?? 'Book';
                    final quantity = (item['quantity'] as num?)?.toInt() ?? 1;
                    final price = (item['unitPrice'] as num?)?.toDouble() ?? 0;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(title),
                      subtitle: Text('Quantity: $quantity'),
                      trailing: Text(
                        'EGP ${(price * quantity).toStringAsFixed(2)}',
                      ),
                    );
                  })
                else
                  const Text('No item details available.'),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: note,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Internal note (admins only)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const Divider(),
                const Text(
                  'Status history',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                if (historyError != null)
                  Text('Status history unavailable: $historyError')
                else if (history!.docs.isEmpty)
                  const Text('No status changes recorded yet.')
                else
                  ...history.docs.map((entry) {
                    final status =
                        entry.data()['status'] as String? ?? 'updated';
                    final changedBy =
                        entry.data()['changedBy'] as String? ?? 'Admin';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(status),
                      subtitle: Text(changedBy),
                    );
                  }),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: savingNote
                ? null
                : () async {
              setDialogState(() => savingNote = true);
              final saved = await _writeAdminData(
                dialogContext,
                    () async {
                  await order.reference.update({
                    'adminNote': note.text.trim(),
                    'adminNoteUpdatedAt': FieldValue.serverTimestamp(),
                    'adminNoteUpdatedBy':
                    FirebaseAuth.instance.currentUser?.email ?? '',
                  });
                },
                action: 'save internal note',
              );
              if (dialogContext.mounted) {
                setDialogState(() => savingNote = false);
                if (saved) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Internal note saved.')),
                  );
                }
              }
            },
            child: Text(savingNote ? 'Saving...' : 'Save note'),
          ),
        ],
      ),
    ),
  );
  note.dispose();
}

Widget _orderDetail(String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 90,
        child: Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ),
      Expanded(
        child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    ],
  ),
);

String _statusLabel(String status) => switch (status) {
  'placed' => 'Placed',
  'processing' => 'Processing',
  'shipped' => 'Shipped',
  'delivered' => 'Delivered',
  'cancelled' => 'Cancelled',
  _ => status,
};

class _BooksTab extends StatefulWidget {
  const _BooksTab();

  @override
  State<_BooksTab> createState() => _BooksTabState();
}

class _BooksTabState extends State<_BooksTab> {
  String _query = '';
  String _sort = 'title';
  String _categoryFilter = 'all';
  String _stockFilter = 'all';

  @override
  Widget build(
      BuildContext context,
      ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('books')
        .orderBy('titleLower')
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Could not load books: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final allBooks = snapshot.data!.docs;
      final categoryIds =
      allBooks
          .map((book) => book.data()['categoryId'] as String? ?? '')
          .where((categoryId) => categoryId.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      final query = _query.trim().toLowerCase();
      final books =
      allBooks.where((book) {
        final data = book.data();
        final stock = (data['stock'] as num?)?.toInt() ?? 0;
        final matchesQuery =
            query.isEmpty ||
                (data['title'] as String? ?? '').toLowerCase().contains(
                  query,
                ) ||
                (data['author'] as String? ?? '').toLowerCase().contains(
                  query,
                ) ||
                (data['categoryId'] as String? ?? '').toLowerCase().contains(
                  query,
                );
        final matchesCategory =
            _categoryFilter == 'all' ||
                data['categoryId'] == _categoryFilter;
        final matchesStock = switch (_stockFilter) {
          'low' => stock > 0 && stock <= _lowStockLimit,
          'out' => stock == 0,
          'available' => stock > _lowStockLimit,
          _ => true,
        };
        return matchesQuery && matchesCategory && matchesStock;
      }).toList()..sort((first, second) {
        final firstData = first.data();
        final secondData = second.data();
        switch (_sort) {
          case 'price':
            return ((firstData['price'] as num?)?.toDouble() ?? 0)
                .compareTo((secondData['price'] as num?)?.toDouble() ?? 0);
          case 'stock':
            return ((firstData['stock'] as num?)?.toInt() ?? 0).compareTo(
              (secondData['stock'] as num?)?.toInt() ?? 0,
            );
          default:
            return (firstData['titleLower'] as String? ?? '').compareTo(
              secondData['titleLower'] as String? ?? '',
            );
        }
      });
      return Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showBookEditor(context),
          icon: const Icon(Icons.add),
          label: const Text('Add book'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: 360,
                    child: TextField(
                      onChanged: (value) => setState(() => _query = value),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search title, author or category',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: DropdownButtonFormField<String>(
                      initialValue: _sort,
                      decoration: const InputDecoration(
                        labelText: 'Sort books',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'title', child: Text('Title')),
                        DropdownMenuItem(
                          value: 'price',
                          child: Text('Price: low first'),
                        ),
                        DropdownMenuItem(
                          value: 'stock',
                          child: Text('Stock: low first'),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _sort = value ?? 'title'),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: DropdownButtonFormField<String>(
                      initialValue: _categoryFilter,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('All categories'),
                        ),
                        ...categoryIds.map(
                              (id) => DropdownMenuItem(value: id, child: Text(id)),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _categoryFilter = value ?? 'all'),
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<String>(
                      initialValue: _stockFilter,
                      decoration: const InputDecoration(
                        labelText: 'Stock',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text('All stock'),
                        ),
                        DropdownMenuItem(
                          value: 'low',
                          child: Text('Low stock'),
                        ),
                        DropdownMenuItem(
                          value: 'out',
                          child: Text('Out of stock'),
                        ),
                        DropdownMenuItem(
                          value: 'available',
                          child: Text('In stock'),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _stockFilter = value ?? 'all'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: books.isEmpty
                  ? Center(
                child: Text(
                  allBooks.isEmpty
                      ? 'No books yet.'
                      : 'No books match your search.',
                ),
              )
                  : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: books.length,
                separatorBuilder: (_, _) =>
                const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final book = books[index];
                  final data = book.data();
                  final stock = (data['stock'] as num?)?.toInt() ?? 0;
                  final archived = data['isArchived'] == true;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: stock <= _lowStockLimit
                            ? AppColors.error.withValues(alpha: .12)
                            : AppColors.actionBlue.withValues(alpha: .12),
                        foregroundColor: stock <= _lowStockLimit
                            ? AppColors.error
                            : AppColors.actionBlue,
                        child: const Icon(Icons.menu_book),
                      ),
                      title: Text(
                        '${data['title'] as String? ?? 'Untitled'}${archived ? ' (Archived)' : ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${data['author'] as String? ?? ''} â€¢ EGP ${((data['price'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} â€¢ Stock: $stock',
                      ),
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Book actions',
                        onSelected: (action) async {
                          switch (action) {
                            case 'decrease':
                              if (stock > 0) {
                                await _writeAdminData(
                                  context,
                                      () => book.reference.update({
                                    'stock': stock - 1,
                                    'updatedAt':
                                    FieldValue.serverTimestamp(),
                                  }),
                                  action: 'update stock',
                                );
                              }
                              break;
                            case 'increase':
                              await _writeAdminData(
                                context,
                                    () => book.reference.update({
                                  'stock': stock + 1,
                                  'updatedAt':
                                  FieldValue.serverTimestamp(),
                                }),
                                action: 'update stock',
                              );
                              break;
                            case 'edit':
                              await _showBookEditor(
                                context,
                                document: book,
                              );
                              break;
                            case 'archive':
                              await _confirmArchiveBook(
                                context,
                                book,
                                archived,
                              );
                              break;
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'decrease',
                            enabled: stock > 0,
                            child: Text('Decrease stock ($stock)'),
                          ),
                          PopupMenuItem(
                            value: 'increase',
                            child: Text('Increase stock (${stock + 1})'),
                          ),
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit book'),
                          ),
                          PopupMenuItem(
                            value: 'archive',
                            child: Text(
                              archived ? 'Restore book' : 'Archive book',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> _showBookEditor(
    BuildContext context, {
      DocumentSnapshot<Map<String, dynamic>>? document,
    }) async {
  final categorySnapshot = await FirebaseFirestore.instance
      .collection('categories')
      .orderBy('sortOrder')
      .get();
  if (!context.mounted) return;
  final categories = categorySnapshot.docs
      .where(
        (category) =>
    category.data()['isActive'] == true ||
        category.id == (document?.data()?['categoryId'] as String?),
  )
      .toList();
  final data = document?.data() ?? const <String, dynamic>{};
  final title = TextEditingController(text: data['title'] as String? ?? '');
  final author = TextEditingController(text: data['author'] as String? ?? '');
  final price = TextEditingController(
    text: (data['price'] as num?)?.toString() ?? '',
  );
  final stock = TextEditingController(
    text: (data['stock'] as num?)?.toString() ?? '0',
  );
  final category = TextEditingController(
    text: data['categoryId'] as String? ?? '',
  );
  final description = TextEditingController(
    text: data['description'] as String? ?? '',
  );
  final coverUrl = TextEditingController(
    text: data['coverUrl'] as String? ?? '',
  );
  final featured = ValueNotifier<bool>(data['isFeatured'] as bool? ?? false);
  final formKey = GlobalKey<FormState>();
  var isUploadingCover = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(document == null ? 'Add book' : 'Edit book'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(title, 'Title', isRequired: true),
                  _field(author, 'Author', isRequired: true),
                  _field(price, 'Price', number: true, isRequired: true),
                  _field(stock, 'Stock', integer: true, isRequired: true),
                  DropdownButtonFormField<String>(
                    initialValue:
                    categories.any((item) => item.id == category.text)
                        ? category.text
                        : null,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: categories
                        .map(
                          (item) => DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.data()['name'] as String? ?? item.id,
                        ),
                      ),
                    )
                        .toList(),
                    validator: (value) =>
                    value == null ? 'Select a category' : null,
                    onChanged: (value) => category.text = value ?? '',
                  ),
                  _field(description, 'Description'),
                  const SizedBox(height: AppSpacing.sm),
                  if (coverUrl.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Image.network(
                        coverUrl.text,
                        height: 130,
                        errorBuilder: (_, _, _) =>
                        const Icon(Icons.broken_image_outlined, size: 48),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final image = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1600,
                          imageQuality: 85,
                        );
                        if (image == null) return;
                        final contentType = image.mimeType;
                        if (contentType == null ||
                            !contentType.startsWith('image/')) {
                          throw StateError('Choose a valid image file.');
                        }
                        setDialogState(() => isUploadingCover = true);
                        final bytes = await image.readAsBytes();
                        if (bytes.length > 5 * 1024 * 1024) {
                          throw StateError('Cover images must be under 5 MB.');
                        }
                        final safeFileName = image.name.replaceAll(
                          RegExp(r'[^a-zA-Z0-9._-]'),
                          '_',
                        );
                        final reference = FirebaseStorage.instance.ref().child(
                          'book_covers/${DateTime.now().microsecondsSinceEpoch}_$safeFileName',
                        );
                        final upload = await reference.putData(
                          bytes,
                          SettableMetadata(contentType: contentType),
                        );
                        coverUrl.text = await upload.ref.getDownloadURL();
                        if (dialogContext.mounted) {
                          setDialogState(() => isUploadingCover = false);
                        }
                      } catch (error) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() => isUploadingCover = false);
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text('Cover upload failed: $error'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      isUploadingCover
                          ? 'Uploading cover...'
                          : 'Upload cover image',
                    ),
                  ),
                  if (isUploadingCover)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: LinearProgressIndicator(),
                    ),
                  ValueListenableBuilder<bool>(
                    valueListenable: featured,
                    builder: (_, value, _) => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Featured book'),
                      value: value,
                      onChanged: (newValue) => featured.value = newValue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: isUploadingCover
                ? null
                : () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final values = <String, dynamic>{
                'title': title.text.trim(),
                'titleLower': title.text.trim().toLowerCase(),
                'author': author.text.trim(),
                'authorLower': author.text.trim().toLowerCase(),
                'price': double.parse(price.text.trim()),
                'stock': int.parse(stock.text.trim()),
                'categoryId': category.text.trim(),
                'coverUrl': coverUrl.text.trim(),
                'description': description.text.trim(),
                'isFeatured': featured.value,
                'updatedAt': FieldValue.serverTimestamp(),
              };
              final saved = await _writeAdminData(
                dialogContext,
                    () async {
                  if (document == null) {
                    values['rating'] = 0.0;
                    values['createdAt'] = FieldValue.serverTimestamp();
                    await FirebaseFirestore.instance
                        .collection('books')
                        .add(values);
                  } else {
                    await document.reference.update(values);
                  }
                },
                action: 'save book',
              );
              if (saved && dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );

  title.dispose();
  author.dispose();
  price.dispose();
  stock.dispose();
  category.dispose();
  description.dispose();
  coverUrl.dispose();
  featured.dispose();
}

Future<void> _confirmArchiveBook(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> document,
    bool isArchived,
    ) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(isArchived ? 'Restore book?' : 'Archive book?'),
      content: Text(
        isArchived
            ? 'Restore "${document.data()?['title'] ?? 'this book'}" to the catalog?'
            : 'Hide "${document.data()?['title'] ?? 'this book'}" from the catalog? You can restore it later.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: isArchived
                ? AppColors.actionBlue
                : AppColors.error,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(isArchived ? 'Restore' : 'Archive'),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  if (confirmed == true) {
    await _writeAdminData(
      context,
          () => document.reference.update({
        'isArchived': !isArchived,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
      action: isArchived ? 'restore book' : 'archive book',
    );
  }
}

Widget _field(
    TextEditingController controller,
    String label, {
      bool isRequired = false,
      bool number = false,
      bool integer = false,
    }) => Padding(
  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
  child: TextFormField(
    controller: controller,
    keyboardType: (number || integer)
        ? TextInputType.numberWithOptions(decimal: number)
        : null,
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      if (isRequired && (value == null || value.trim().isEmpty)) {
        return '$label is required';
      }
      if (number && num.tryParse(value?.trim() ?? '') == null) {
        return 'Enter a valid number';
      }
      if (integer && int.tryParse(value?.trim() ?? '') == null) {
        return 'Enter a whole number';
      }
      return null;
    },
  ),
);

Future<bool> _writeAdminData(
    BuildContext context,
    Future<void> Function() write, {
      required String action,
    }) async {
  try {
    await write();
  } on FirebaseException catch (error) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not $action: ${error.message}')),
    );
    return false;
  }
  try {
    final user = FirebaseAuth.instance.currentUser;
    await FirebaseFirestore.instance.collection('admin_activity').add({
      'action': action,
      'actorEmail': user?.email ?? '',
      'actorId': user?.uid ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  } on FirebaseException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved, but the activity log could not be updated: ${error.message}',
          ),
        ),
      );
    }
  }
  return true;
}

class _CustomersTab extends StatefulWidget {
  const _CustomersTab();

  @override
  State<_CustomersTab> createState() => _CustomersTabState();
}

class _CustomersTabState extends State<_CustomersTab> {
  String _query = '';

  @override
  Widget build(
      BuildContext context,
      ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('users').snapshots(),
    builder: (context, usersSnapshot) {
      if (usersSnapshot.hasError) {
        return Center(
          child: Text('Could not load users: ${usersSnapshot.error}'),
        );
      }
      if (!usersSnapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('orders').snapshots(),
        builder: (context, ordersSnapshot) {
          if (ordersSnapshot.hasError) {
            return const Center(child: Text('Could not load user orders.'));
          }
          if (!ordersSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orderStats = <String, (int, double)>{};
          for (final order in ordersSnapshot.data!.docs) {
            final userId = order.data()['userId'] as String?;
            if (userId == null || order.data()['status'] == 'cancelled') {
              continue;
            }
            final current = orderStats[userId] ?? (0, 0.0);
            orderStats[userId] = (
            current.$1 + 1,
            current.$2 + ((order.data()['total'] as num?)?.toDouble() ?? 0),
            );
          }
          final query = _query.trim().toLowerCase();
          final users =
          usersSnapshot.data!.docs.where((user) {
            final data = user.data();
            final name = (data['fullName'] as String? ?? '').toLowerCase();
            final email = (data['email'] as String? ?? '').toLowerCase();
            return query.isEmpty ||
                name.contains(query) ||
                email.contains(query);
          }).toList()..sort(
                (a, b) => (a.data()['fullName'] as String? ?? '')
                .toLowerCase()
                .compareTo(
              (b.data()['fullName'] as String? ?? '').toLowerCase(),
            ),
          );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Search users by name or email',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: users.isEmpty
                    ? const Center(child: Text('No users found.'))
                    : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: users.length,
                  separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final data = user.data();
                    final name =
                        data['fullName'] as String? ?? 'Customer';
                    final email = data['email'] as String? ?? '';
                    final phone = data['phone'] as String? ?? '';
                    final role = data['role'] as String? ?? 'customer';
                    final isDisabled = data['isDisabled'] == true;
                    final isCurrentUser =
                        user.id == FirebaseAuth.instance.currentUser?.uid;
                    final stats = orderStats[user.id] ?? (0, 0.0);
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            name.isEmpty
                                ? '?'
                                : name.trim()[0].toUpperCase(),
                          ),
                        ),
                        title: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          children: [
                            Text(name),
                            Chip(
                              label: Text(role),
                              visualDensity: VisualDensity.compact,
                            ),
                            if (isDisabled)
                              const Chip(
                                label: Text('Disabled'),
                                visualDensity: VisualDensity.compact,
                                backgroundColor: AppColors.error,
                                labelStyle: TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                          ],
                        ),
                        subtitle: Text(
                          '$email${phone.isEmpty ? '' : ' â€¢ $phone'}\n'
                              '${stats.$1} orders â€¢ EGP ${stats.$2.toStringAsFixed(0)}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Manage user',
                          onSelected: (action) => _manageUser(
                            context,
                            uid: user.id,
                            name: name,
                            email: email,
                            action: action,
                          ),
                          itemBuilder: (context) => [
                            if (!isCurrentUser)
                              PopupMenuItem(
                                value: role == 'admin'
                                    ? 'makeCustomer'
                                    : 'makeAdmin',
                                child: Text(
                                  role == 'admin'
                                      ? 'Change to customer'
                                      : 'Make admin',
                                ),
                              ),
                            if (!isCurrentUser)
                              PopupMenuItem(
                                value: isDisabled ? 'enable' : 'disable',
                                child: Text(
                                  isDisabled
                                      ? 'Enable account'
                                      : 'Disable account',
                                ),
                              ),
                            if (email.isNotEmpty) ...[
                              const PopupMenuItem(
                                value: 'passwordReset',
                                child: Text('Send password reset'),
                              ),
                              const PopupMenuItem(
                                value: 'email',
                                child: Text('Compose email'),
                              ),
                            ],
                            if (!isCurrentUser)
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete account'),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> _manageUser(
    BuildContext context, {
      required String uid,
      required String name,
      required String email,
      required String action,
    }) async {
  final nextRole = action == 'makeAdmin'
      ? 'admin'
      : action == 'makeCustomer'
      ? 'customer'
      : null;
  final needsConfirmation =
      nextRole != null ||
          action == 'disable' ||
          action == 'enable' ||
          action == 'delete' ||
          action == 'passwordReset';
  if (needsConfirmation) {
    final title = switch (action) {
      'makeAdmin' => 'Grant administrator access?',
      'makeCustomer' => 'Remove administrator access?',
      'disable' => 'Disable this account?',
      'enable' => 'Enable this account?',
      'delete' => 'Delete this account?',
      _ => 'Send password reset email?',
    };
    final message = switch (action) {
      'makeAdmin' =>
      '$name will be able to manage users, orders, books, and settings.',
      'makeCustomer' => '$name will lose administrator access.',
      'disable' =>
      '$name will no longer be able to sign in or access private account data.',
      'enable' => '$name will be able to sign in again.',
      'delete' =>
      'This permanently deletes the Auth account and its private profile data. '
          'Order records will be retained.',
      _ => 'Send a password reset link to $email?',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
  }

  try {
    switch (action) {
      case 'makeAdmin':
      case 'makeCustomer':
        await FirebaseFunctions.instance
            .httpsCallable('manageBookhubUser')
            .call({'action': 'setRole', 'uid': uid, 'role': nextRole});
      case 'disable':
      case 'enable':
        await FirebaseFunctions.instance
            .httpsCallable('manageBookhubUser')
            .call({
          'action': 'setDisabled',
          'uid': uid,
          'disabled': action == 'disable',
        });
      case 'delete':
        await FirebaseFunctions.instance
            .httpsCallable('manageBookhubUser')
            .call({'action': 'delete', 'uid': uid});
      case 'passwordReset':
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      case 'email':
        final launched = await launchUrl(
          Uri(scheme: 'mailto', path: email),
          mode: LaunchMode.externalApplication,
        );
        if (!launched) {
          throw StateError('Could not open an email application.');
        }
    }
    if (context.mounted) {
      final message = switch (action) {
        'makeAdmin' => 'Administrator access granted.',
        'makeCustomer' => 'Administrator access removed.',
        'disable' => 'Account disabled.',
        'enable' => 'Account enabled.',
        'delete' => 'Account deleted.',
        'passwordReset' => 'Password reset email sent.',
        _ => 'Email draft opened.',
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  } on FirebaseFunctionsException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('User action failed: ${error.message ?? error.code}'),
        ),
      );
    }
  } on FirebaseAuthException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Email action failed: ${error.message ?? error.code}'),
        ),
      );
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('User action failed: $error')));
    }
  }
}

class _CategoriesTab extends StatelessWidget {
  const _CategoriesTab();

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('categories')
            .orderBy('sortOrder')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load categories: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final categories = snapshot.data!.docs;
          return Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _editCategory(context, categories),
              icon: const Icon(Icons.add),
              label: const Text('Add category'),
            ),
            body: categories.isEmpty
                ? const Center(child: Text('No categories yet.'))
                : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: categories.length,
              separatorBuilder: (_, _) =>
              const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final category = categories[index];
                final data = category.data();
                final active = data['isActive'] as bool? ?? true;
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        (data['name'] as String? ?? '?').characters.first
                            .toUpperCase(),
                      ),
                    ),
                    title: Text(data['name'] as String? ?? category.id),
                    subtitle: Text('ID: ${category.id}'),
                    trailing: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(active ? 'Active' : 'Hidden'),
                        Switch(
                          value: active,
                          onChanged: (value) => _writeAdminData(
                            context,
                                () => category.reference.update({
                              'isActive': value,
                            }),
                            action: 'update category',
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit category',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editCategory(
                            context,
                            categories,
                            document: category,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      );
}

Future<void> _editCategory(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> categories, {
      QueryDocumentSnapshot<Map<String, dynamic>>? document,
    }) async {
  final name = TextEditingController(
    text: document?.data()['name'] as String? ?? '',
  );
  final sortOrder = TextEditingController(
    text:
    (document?.data()['sortOrder'] as num?)?.toInt().toString() ??
        '${categories.length + 1}',
  );
  final formKey = GlobalKey<FormState>();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(document == null ? 'Add category' : 'Edit category'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Category name'),
              validator: (value) =>
              value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            TextFormField(
              controller: sortOrder,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Display order'),
              validator: (value) => int.tryParse(value ?? '') == null
                  ? 'Enter a whole number'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            if (!(formKey.currentState?.validate() ?? false)) return;
            final label = name.text.trim();
            final id = label
                .toLowerCase()
                .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
                .replaceAll(RegExp(r'^-|-$'), '');
            if (id.isEmpty) {
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                const SnackBar(
                  content: Text('Use an English category name for its ID.'),
                ),
              );
              return;
            }
            if (document == null &&
                categories.any((category) => category.id == id)) {
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                const SnackBar(content: Text('That category already exists.')),
              );
              return;
            }
            final values = <String, dynamic>{
              'name': label,
              'isActive': document?.data()['isActive'] as bool? ?? true,
              'sortOrder': int.parse(sortOrder.text),
            };
            final saved = await _writeAdminData(dialogContext, () async {
              if (document == null) {
                await FirebaseFirestore.instance
                    .collection('categories')
                    .doc(id)
                    .set(values);
              } else {
                await document.reference.update(values);
              }
            }, action: 'save category');
            if (saved && dialogContext.mounted) {
              Navigator.pop(dialogContext);
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  name.dispose();
  sortOrder.dispose();
}

class _ActivityTab extends StatelessWidget {
  const _ActivityTab();

  @override
  Widget build(
      BuildContext context,
      ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('admin_activity')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text('Could not load activity log: ${snapshot.error}'),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final events = snapshot.data!.docs;
      if (events.isEmpty) {
        return const Center(child: Text('No admin activity recorded yet.'));
      }
      return ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: events.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final data = events[index].data();
          final createdAt = data['createdAt'];
          final date = createdAt is Timestamp ? createdAt.toDate() : null;
          final target = data['targetId'] as String?;
          final status = data['status'] as String?;
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.history)),
              title: Text(data['action'] as String? ?? 'Admin activity'),
              subtitle: Text(
                [
                  data['actorEmail'] as String? ?? 'Administrator',
                  if (target != null) 'Target: $target',
                  if (status != null) 'Status: ${_statusLabel(status)}',
                ].join(' â€¢ '),
              ),
              trailing: date == null
                  ? null
                  : Text(
                '${date.month}/${date.day}/${date.year}\n${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
                textAlign: TextAlign.end,
              ),
            ),
          );
        },
      );
    },
  );
}
