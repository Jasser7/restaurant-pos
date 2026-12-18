import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../pos_controller.dart';
import '../session.dart';
import '../widgets/cart_panel.dart';
import '../widgets/checkout_sheet.dart';
import '../widgets/common.dart';
import 'admin_screen.dart';
import 'orders_screen.dart';
import 'shift_screen.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key, required this.store, required this.session, this.controller});

  final AppStore store;
  final Session session;

  /// Optional injected cart state. Used by tests and by the screenshot
  /// harness; the till creates its own when this is null.
  final PosController? controller;

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  late final PosController _controller = widget.controller ?? PosController();
  final TextEditingController _search = TextEditingController();
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.store.categories.isEmpty ? null : widget.store.categories.first.id;
  }

  @override
  void dispose() {
    _search.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  String get _query => _search.text.trim();

  List<MenuItem> _visibleItems() {
    final items = widget.store.items.where((item) {
      final inCategory = _categoryId == null || item.categoryId == _categoryId;
      final matches = _query.isEmpty || item.name.contains(_query);
      return inCategory && matches;
    }).toList();
    return items;
  }

  Future<void> _pay() async {
    final order = await showCheckoutSheet(
      context,
      controller: _controller,
      store: widget.store,
      session: widget.session,
    );
    if (order != null && mounted) {
      await showReceiptDialog(context, order, store: widget.store);
    }
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return Column(
              children: [
                _Header(
                  store: widget.store,
                  session: widget.session,
                  orderCount: widget.store.orders.length,
                  onOrders: () => _open(OrdersScreen(store: widget.store, session: widget.session)),
                  onShift: () => _open(ShiftScreen(store: widget.store, session: widget.session)),
                  onAdmin: widget.session.isManager
                      ? () => _open(AdminScreen(store: widget.store))
                      : null,
                  onLogout: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 1040) {
                        return _buildCompact();
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _CategoryRail(
                            store: widget.store,
                            selectedId: _categoryId,
                            onSelect: (id) => setState(() {
                              _categoryId = id;
                              _search.clear();
                            }),
                          ),
                          Expanded(child: _buildItemsArea()),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 16, 0, 16),
                            child: SizedBox(
                              width: 396,
                              child: CartPanel(
                                controller: _controller,
                                store: widget.store,
                                onPay: _pay,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCompact() {
    final breakdown = _controller.breakdown;
    return Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CategoryRail(
                store: widget.store,
                selectedId: _categoryId,
                onSelect: (id) => setState(() {
                  _categoryId = id;
                  _search.clear();
                }),
                compact: true,
              ),
              Expanded(child: _buildItemsArea()),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_controller.itemCount} صنف', style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                  Text(
                    Money.format(breakdown.total),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                ],
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _controller.isEmpty
                    ? null
                    : () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => Padding(
                            padding: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.1),
                            child: CartPanel(controller: _controller, store: widget.store, onPay: _pay),
                          ),
                        ),
                icon: const Icon(Icons.shopping_basket_rounded, size: 20),
                label: const Text('السلة والدفع'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemsArea() {
    final items = _visibleItems();
    final categoryName = widget.store.categories
        .where((category) => category.id == _categoryId)
        .map((category) => category.name)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'ابحث في المنيو...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Pill('${items.length} صنف', background: AppColors.primarySoft),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                _query.isEmpty ? (categoryName ?? 'كل المنيو') : 'نتيجة البحث',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              if (_query.isNotEmpty)
                Text('«$_query»', style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'مفيش أصناف هنا',
                    body: 'جرّب قسم تاني أو غيّر كلمة البحث',
                  )
                : GridView.builder(
                    padding: const EdgeInsets.only(bottom: 8),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 232,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 132,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _ItemCard(
                        item: item,
                        quantity: _controller.lines
                            .where((line) => line.itemId == item.id)
                            .fold(0, (sum, line) => sum + line.quantity),
                        onTap: () => _controller.addItem(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.store,
    required this.session,
    required this.orderCount,
    required this.onOrders,
    required this.onShift,
    required this.onLogout,
    this.onAdmin,
  });

  final AppStore store;
  final Session session;
  final int orderCount;
  final VoidCallback onOrders;
  final VoidCallback onShift;
  final VoidCallback onLogout;
  final VoidCallback? onAdmin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(store.restaurantName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Row(
                children: [
                  Text(
                    '${session.roleLabel} • ${session.name}',
                    style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                  ),
                  const SizedBox(width: 8),
                  Pill('وردية ${store.shifts.length + 1}', background: AppColors.accentSoft, color: AppColors.accent),
                ],
              ),
            ],
          ),
          const Spacer(),
          _HeaderAction(
            icon: Icons.receipt_long_rounded,
            label: 'الطلبات',
            badge: orderCount,
            onTap: onOrders,
          ),
          const SizedBox(width: 8),
          _HeaderAction(icon: Icons.query_stats_rounded, label: 'الوردية', onTap: onShift),
          if (onAdmin != null) ...[
            const SizedBox(width: 8),
            _HeaderAction(icon: Icons.settings_suggest_rounded, label: 'الإدارة', onTap: onAdmin!),
          ],
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'خروج',
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryRail extends StatelessWidget {
  const _CategoryRail({
    required this.store,
    required this.selectedId,
    required this.onSelect,
    this.compact = false,
  });

  final AppStore store;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 118 : 176,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.line)),
      ),
      child: ListView(
        children: [
          if (!compact)
            const Padding(
              padding: EdgeInsets.only(right: 6, bottom: 10),
              child: Text('الأقسام', style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
            ),
          for (final category in store.categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => onSelect(category.id),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: selectedId == category.id ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selectedId == category.id ? Colors.white : AppColors.ink,
                          ),
                        ),
                      ),
                      if (!compact)
                        Text(
                          '${store.itemsOf(category.id).length}',
                          style: TextStyle(
                            fontSize: 11,
                            color: selectedId == category.id
                                ? Colors.white.withValues(alpha: 0.8)
                                : AppColors.inkSoft,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onTap, required this.quantity});

  final MenuItem item;
  final VoidCallback onTap;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final enabled = item.available;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: quantity > 0 ? AppColors.primary : AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (quantity > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$quantity',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  item.description.isEmpty ? (enabled ? 'جاهز للتحضير' : 'غير متوفر حاليًا') : item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.inkSoft, height: 1.5),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Money.format(item.price),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: enabled ? AppColors.primarySoft : AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      enabled ? Icons.add_rounded : Icons.block_rounded,
                      size: 16,
                      color: enabled ? AppColors.primary : AppColors.inkSoft,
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
}
