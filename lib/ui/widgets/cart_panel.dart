import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../pos_controller.dart';
import 'common.dart';
import 'discount_sheet.dart';

class CartPanel extends StatelessWidget {
  const CartPanel({
    super.key,
    required this.controller,
    required this.store,
    required this.onPay,
  });

  final PosController controller;
  final AppStore store;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final breakdown = controller.breakdown;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.shopping_basket_rounded, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                const Text('الطلب', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                if (!controller.isEmpty)
                  Pill(Money.items(controller.itemCount), background: AppColors.primarySoft),
                const Spacer(),
                if (!controller.isEmpty)
                  IconButton(
                    tooltip: 'تفريغ الطلب',
                    onPressed: controller.clear,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _TypeSelector(
              value: controller.type,
              onChanged: controller.setType,
            ),
          ),
          if (controller.type == OrderType.delivery)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: DropdownButtonFormField<String>(
                initialValue: controller.zone?.id,
                isDense: true,
                decoration: const InputDecoration(labelText: 'منطقة التوصيل'),
                items: [
                  for (final zone in store.zones)
                    DropdownMenuItem(
                      value: zone.id,
                      child: Text(
                        '${zone.name} • ${Money.format(zone.fee)} • ${zone.etaMinutes} د',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                ],
                onChanged: (id) => controller.setZone(store.zoneById(id)),
              ),
            ),
          const SizedBox(height: 8),
          const Divider(),
          Expanded(
            child: controller.isEmpty
                ? const EmptyState(
                    icon: Icons.tap_and_play_rounded,
                    title: 'السلة فاضية',
                    body: 'دوس على أي صنف من المنيو يضاف هنا',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: controller.lines.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final line = controller.lines[index];
                      return _CartLineTile(
                        line: line,
                        onIncrement: () => controller.increment(line.itemId),
                        onDecrement: () => controller.decrement(line.itemId),
                        onRemove: () => controller.removeLine(line.itemId),
                      );
                    },
                  ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _DiscountRow(controller: controller, store: store),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'ملاحظة على الطلب',
                isDense: true,
                prefixIcon: Icon(Icons.sticky_note_2_outlined, size: 18),
              ),
              onChanged: controller.setNote,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                _TotalRow(label: 'الإجمالي الفرعي', value: breakdown.subtotal),
                if (breakdown.discountAmount > 0)
                  _TotalRow(
                    label: 'الخصم (${breakdown.discount.label.isEmpty ? breakdown.discount.kind.label : breakdown.discount.label})',
                    value: -breakdown.discountAmount,
                  ),
                if (controller.type == OrderType.delivery)
                  _TotalRow(label: 'التوصيل', value: breakdown.deliveryFee),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('الإجمالي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(
                      Money.format(breakdown.total),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (controller.type == OrderType.delivery && controller.zone == null)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, size: 16, color: AppColors.accent),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'اختار منطقة التوصيل الأول عشان رسوم التوصيل تتضاف',
                            style: TextStyle(fontSize: 12, color: AppColors.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.isEmpty ||
                            (controller.type == OrderType.delivery && controller.zone == null)
                        ? null
                        : onPay,
                    icon: const Icon(Icons.payments_rounded, size: 20),
                    label: Text(
                      controller.isEmpty
                          ? 'ابدأ بإضافة أصناف'
                          : controller.type == OrderType.delivery && controller.zone == null
                              ? 'اختار منطقة التوصيل'
                              : 'تحصيل ${Money.format(breakdown.total)}',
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
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.value, required this.onChanged});

  final OrderType value;
  final ValueChanged<OrderType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          for (final type in OrderType.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: value == type ? AppColors.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: value == type
                        ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6)]
                        : null,
                  ),
                  child: Text(
                    type.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: value == type ? AppColors.primary : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({
    required this.line,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final OrderLine line;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Money.format(line.unitPrice, withCurrency: false)} × ${line.quantity}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _QtyButton(icon: Icons.remove_rounded, label: 'تقليل الكمية', onTap: onDecrement),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          _QtyButton(icon: Icons.add_rounded, label: 'زيادة الكمية', onTap: onIncrement),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              Money.format(line.total, withCurrency: false),
              maxLines: 1,
              textAlign: TextAlign.left,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap, required this.label});

  final IconData icon;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.line),
            ),
            child: Icon(icon, size: 18),
          ),
        ),
      ),
    );
  }
}

class _DiscountRow extends StatelessWidget {
  const _DiscountRow({required this.controller, required this.store});

  final PosController controller;
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final discount = controller.discount;
    if (discount.isNone) {
      return Row(
        children: [
          const Icon(Icons.local_offer_outlined, size: 18, color: AppColors.inkSoft),
          const SizedBox(width: 8),
          const Flexible(
            child: Text(
              'مفيش خصم على الطلب',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => showDiscountSheet(context, controller: controller, store: store),
            child: const Text('إضافة خصم'),
          ),
        ],
      );
    }
    return Row(
      children: [
        const Icon(Icons.local_offer_rounded, size: 18, color: AppColors.accent),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            discount.label.isEmpty ? discount.kind.label : discount.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: controller.clearDiscount,
          child: const Text('إلغاء الخصم', style: TextStyle(color: AppColors.danger)),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
          const Spacer(),
          Text(
            Money.format(value),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}
