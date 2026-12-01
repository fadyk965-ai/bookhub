import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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
    final pages = const [_OverviewTab(), _OrdersTab(), _BooksTab()];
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
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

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
        return const Center(child: CircularProgressIndicator());
      }
      final orders = ordersSnapshot.data!.docs;
      final books = booksSnapshot.data!.docs;
      final revenue = orders.fold<double>(
        0,
            (total, order) =>
        total + ((order.data()?['total'] as num?)?.toDouble() ?? 0),
      );
      final lowStock = books
          .where(
            (book) =>
        ((book.data()? ['stock'] as num?)?.toInt() ?? 0) <=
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
                value: '${orders.length}',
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
              ((book.data()?['stock'] as num?)?.toInt() ?? 0) <=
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
                    style: const TextStyle(fontWeight: FontWeight.w700),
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

class _OrdersTab extends StatelessWidget {
  const _OrdersTab();

  static const _statuses = [
    'placed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load orders: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = snapshot.data!.docs;
        if (orders.isEmpty) return const Center(child: Text('No orders yet.'));
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: orders.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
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
                  title: Text(
                    data['customerName'] as String? ?? 'Customer',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length)} • EGP ${((data['total'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}\n${data['address'] as String? ?? ''}',
                  ),
                  isThreeLine: true,
                  trailing: DropdownButton<String>(
                    value: _statuses.contains(status) ? status : 'placed',
                    items: _statuses
                        .map(
                          (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item),
                      ),
                    )
                        .toList(),
                    onChanged: (value) async {
                      if (value == null) return;
                      final batch = FirebaseFirestore.instance.batch();
                      batch.update(order.reference, {
                        'status': value,
                        'updatedAt': FieldValue.serverTimestamp(),
                      });
                      final userId = data['userId'] as String?;
                      if (userId != null && userId.isNotEmpty) {
                        batch.update(
                          FirebaseFirestore.instance
                              .collection('users')
                              .doc(userId)
                              .collection('orders')
                              .doc(order.id),
                          {
                            'status': value,
                            'updatedAt': FieldValue.serverTimestamp(),
                          },
                        );
                      }
                      await batch.commit();
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
      );
}

class _BooksTab extends StatelessWidget {
  const _BooksTab();

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('books')
          .orderBy('titleLower')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load books: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final books = snapshot.data!.docs;
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showBookEditor(context),
            icon: const Icon(Icons.add),
            label: const Text('Add book'),
          ),
          body: books.isEmpty
              ? const Center(child: Text('No books yet.'))
              : ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: books.length,
            separatorBuilder: (_, _) =>
            const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final book = books[index];
              final data = book.data();
              final stock = (data['stock'] as num?)?.toInt() ?? 0;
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
                    data['title'] as String? ?? 'Untitled',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${data['author'] as String? ?? ''} • EGP ${((data['price'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} • Stock: $stock',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit book',
                        onPressed: () =>
                            _showBookEditor(context, document: book),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                        tooltip: 'Delete book',
                        onPressed: () =>
                            _confirmDeleteBook(context, book),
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

Future<void> _showBookEditor(
    BuildContext context, {
      DocumentSnapshot<Map<String, dynamic>>? document,
    }) async {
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
  final featured = ValueNotifier<bool>(data['isFeatured'] as bool? ?? false);
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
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
                _field(category, 'Category ID', isRequired: true),
                _field(description, 'Description'),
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
          onPressed: () async {
            if (!(formKey.currentState?.validate() ?? false)) return;
            final values = <String, dynamic>{
              'title': title.text.trim(),
              'titleLower': title.text.trim().toLowerCase(),
              'author': author.text.trim(),
              'authorLower': author.text.trim().toLowerCase(),
              'price': double.parse(price.text.trim()),
              'stock': int.parse(stock.text.trim()),
              'categoryId': category.text.trim(),
              'description': description.text.trim(),
              'isFeatured': featured.value,
              'updatedAt': FieldValue.serverTimestamp(),
            };
            if (document == null) {
              values['coverUrl'] = '';
              values['rating'] = 0.0;
              values['createdAt'] = FieldValue.serverTimestamp();
              await FirebaseFirestore.instance.collection('books').add(values);
            } else {
              await document.reference.update(values);
            }
            if (dialogContext.mounted) Navigator.pop(dialogContext);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );

  title.dispose();
  author.dispose();
  price.dispose();
  stock.dispose();
  category.dispose();
  description.dispose();
  featured.dispose();
}

Future<void> _confirmDeleteBook(
BuildContext context,
DocumentSnapshot<Map<String, dynamic>> document,
) async {
final confirmed = await showDialog<bool>(
context: context,
builder: (dialogContext) => AlertDialog(
title: const Text('Delete book?'),
content: Text(
'Delete "${document.data()?['title'] ?? 'this book'}" from the catalog?',
),
actions: [
TextButton(
onPressed: () => Navigator.pop(dialogContext, false),
child: const Text('Cancel'),
),
FilledButton(
style: FilledButton.styleFrom(backgroundColor: AppColors.error),
onPressed: () => Navigator.pop(dialogContext, true),
child: const Text('Delete'),
),
],
),
);
if (confirmed == true) await document.reference.delete();
}

Widget _field(
TextEditingController controller,
String label, {
bool isRequired = false,
bool number = false,
bool integer = false,
}) =>
Padding(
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
