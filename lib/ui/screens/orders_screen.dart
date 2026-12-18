import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../session.dart';
import '../widgets/common.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, required this.store, required this.session});

  final AppStore store;
  final Session session;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  OrderType? _filter;

  @override
  Widget build(BuildContext context) {
    final orders = widget.store.orders
        .where((order) => _filter == null || order.type == _filter)
        .toList();
    final summary = widget.store.currentShift;
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلبات الوردية', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Center(
              child: Pill(
                '${summary.orderCount} طلب • ${Money.format(summary.net)}',
                background: AppColors.primarySoft,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Row(
              children: [
                _FilterChip(
                  label: 'الكل',
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                const SizedBox(width: 8),
                for (final type in OrderType.values) ...[
                  _FilterChip(
                    label: type.label,
                    selected: _filter == type,
                    onTap: () => setState(() => _filter = type),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: orders.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'مفيش طلبات في الوردية دي',
                    body: 'أول ما تحصّل طلب هيظهر هنا',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _OrderTile(
                      order: orders[index],
                      onTap: () => _showOrder(orders[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrder(Order order) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('فاتورة #${order.number}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Pill(order.type.label),
                const SizedBox(width: 6),
                Pill(order.method.label, color: AppColors.accent),
                const Spacer(),
                Text(formatTime(order.createdAt),
                    style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(),
            for (final line in order.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Text('${line.quantity}×', style: const TextStyle(color: AppColors.inkSoft)),
                    const SizedBox(width: 6),
                    Expanded(child: Text(line.name, style: const TextStyle(fontSize: 13))),
                    Text(Money.format(line.total), style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            const Divider(),
            const SizedBox(height: 8),
            _kv('الإجمالي الفرعي', Money.format(order.subtotal)),
            if (order.discountAmount > 0)
              _kv('الخصم ${order.discountLabel}', '-${Money.format(order.discountAmount)}'),
            if (order.deliveryFee > 0) _kv('التوصيل ${order.zoneName}', Money.format(order.deliveryFee)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                Text(Money.format(order.total),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ],
            ),
            if (order.note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sticky_note_2_outlined, size: 16, color: AppColors.accent),
                    const SizedBox(width: 8),
                    Expanded(child: Text(order.note, style: const TextStyle(fontSize: 12))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text('الكاشير: ${order.cashierName}',
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
            const SizedBox(height: 14),
            if (order.settled)
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop('void'),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4)),
                  minimumSize: const Size(0, 46),
                ),
                label: const Text('إلغاء الطلب واستبعاده من الوردية'),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.block_rounded, size: 16, color: AppColors.danger),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الطلب ده ملغي ومش داخل في حسابات الوردية',
                        style: TextStyle(fontSize: 12, color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action != 'void') return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: Text(
          'فاتورة #${order.number} بـ ${Money.format(order.total)} هتتشال من حسابات الوردية '
          'وهتفضل في السجل كملغية. مش هينفع ترجعها تاني.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('الغي الطلب'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.store.voidOrder(order.id);
    if (mounted) setState(() {});
  }

  Widget _kv(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.primary : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  '#${order.number}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.lines.map((line) => '${line.quantity}× ${line.name}').join('، '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${order.type.label} • ${formatTime(order.createdAt)} • ${order.cashierName}',
                    style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Money.format(order.total),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: order.settled ? AppColors.primary : AppColors.inkSoft,
                    decoration: order.settled ? null : TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(height: 4),
                order.settled
                    ? Pill(order.method.label, color: AppColors.accent)
                    : const Pill('ملغي', color: AppColors.danger),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
