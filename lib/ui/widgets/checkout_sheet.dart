import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../core/print_receipt.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../pos_controller.dart';
import '../session.dart';
import 'common.dart';

Future<Order?> showCheckoutSheet(
  BuildContext context, {
  required PosController controller,
  required AppStore store,
  required Session session,
}) {
  return showModalBottomSheet<Order>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CheckoutSheet(controller: controller, store: store, session: session),
  );
}

class _CheckoutSheet extends StatefulWidget {
  const _CheckoutSheet({required this.controller, required this.store, required this.session});

  final PosController controller;
  final AppStore store;
  final Session session;

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  PaymentMethod _method = PaymentMethod.cash;
  final TextEditingController _paidController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _paidController.dispose();
    super.dispose();
  }

  int get _total => widget.controller.breakdown.total;

  int get _paid => Money.parse(_paidController.text) ?? 0;

  Future<void> _confirm() async {
    if (_method == PaymentMethod.cash && _paid < _total) {
      setState(() => _error = 'المبلغ المدفوع أقل من الإجمالي');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final order = await widget.store.recordOrder(
      lines: widget.controller.lines,
      type: widget.controller.type,
      discount: widget.controller.discount,
      method: _method,
      cashierName: widget.session.name,
      zone: widget.controller.zone,
      paidAmount: _method == PaymentMethod.cash ? _paid : _total,
      note: widget.controller.note,
    );
    if (!mounted) return;
    widget.controller.clear();
    Navigator.of(context).pop(order);
  }

  @override
  Widget build(BuildContext context) {
    final breakdown = widget.controller.breakdown;
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('تحصيل الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const Spacer(),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Pill(widget.controller.type.label),
                const SizedBox(width: 8),
                if (widget.controller.zone != null) Pill(widget.controller.zone!.name, color: AppColors.accent),
                const Spacer(),
                Text(
                  Money.format(_total),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('طريقة الدفع', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final method in PaymentMethod.values) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _method = method;
                        _error = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: _method == method ? AppColors.primarySoft : AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _method == method ? AppColors.primary : AppColors.line,
                            width: _method == method ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              method == PaymentMethod.cash
                                  ? Icons.payments_outlined
                                  : Icons.qr_code_2_rounded,
                              size: 18,
                              color: _method == method ? AppColors.primary : AppColors.inkSoft,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              method.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _method == method ? AppColors.primary : AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (method != PaymentMethod.values.last) const SizedBox(width: 10),
                ],
              ],
            ),
            const SizedBox(height: 16),
            if (_method == PaymentMethod.cash) ...[
              TextField(
                controller: _paidController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  labelText: 'المدفوع (${Money.currency})',
                  errorText: _error,
                  prefixIcon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: Text('المبلغ بالظبط ${Money.format(_total, withCurrency: false)}'),
                    onPressed: () => setState(() {
                      _paidController.text = Money.plain(_total);
                      _error = null;
                    }),
                  ),
                  for (final note in [50, 100, 200, 500])
                    ActionChip(
                      label: Text('$note'),
                      onPressed: () => setState(() {
                        _paidController.text = '$note';
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _paid >= _total ? AppColors.primarySoft : AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Text('الباقي للعميل', style: TextStyle(fontSize: 14)),
                    const Spacer(),
                    Text(
                      Money.format(_paid - _total < 0 ? 0 : _paid - _total),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ] else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.accent),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'اتأكد إن التحويل وصل على رقم إنستاباي المطعم قبل تأكيد الفاتورة.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('الإجمالي الفرعي ${Money.format(breakdown.subtotal)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                if (breakdown.discountAmount > 0) ...[
                  const SizedBox(width: 12),
                  Text('خصم ${Money.format(breakdown.discountAmount)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                ],
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _busy || _error != null ? null : _confirm,
              icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
              label: Text(_busy ? 'جاري الحفظ...' : 'تأكيد الدفع وإصدار الفاتورة'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showReceiptDialog(
  BuildContext context,
  Order order, {
  required AppStore store,
}) {
  final restaurantName = store.restaurantName;
  final phone = store.restaurantPhone;
  final text = _receiptText(order, restaurantName, phone);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('تم التحصيل', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      Text(
                        'فاتورة #${order.number} • ${formatDate(order.createdAt)} • ${formatTime(order.createdAt)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Pill(order.method.label, color: AppColors.accent),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      restaurantName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Pill(order.type.label),
                        if (order.zoneName.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Pill(order.zoneName, color: AppColors.accent),
                        ],
                      ],
                    ),
                    const Divider(height: 20),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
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
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 20),
                    _row('الإجمالي الفرعي', Money.format(order.subtotal)),
                    if (order.discountAmount > 0)
                      _row('الخصم ${order.discountLabel}', '-${Money.format(order.discountAmount)}'),
                    if (order.deliveryFee > 0)
                      _row('التوصيل ${order.zoneName}', Money.format(order.deliveryFee)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Text('الإجمالي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(
                          Money.format(order.total),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ],
                    ),
                    if (order.method == PaymentMethod.cash) ...[
                      const SizedBox(height: 6),
                      _row('المدفوع', Money.format(order.paidAmount)),
                      _row('الباقي', Money.format(order.changeDue)),
                    ],
                    const SizedBox(height: 4),
                    _row('الكاشير', order.cashierName),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: text));
                        if (!dialogContext.mounted) return;
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(content: Text('الفاتورة اتنسخت — تقدر تلصقها في واتساب')),
                        );
                      },
                      icon: const Icon(Icons.copy_all_rounded, size: 18),
                      label: const Text('نسخ الفاتورة'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => printReceipt(text),
                      icon: const Icon(Icons.print_rounded, size: 18),
                      label: const Text('طباعة'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('تم'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _receiptText(Order order, String restaurantName, String phone) {
  final buffer = StringBuffer()
    ..writeln(restaurantName)
    ..writeln(phone.isEmpty ? '' : phone)
    ..writeln('فاتورة #${order.number}')
    ..writeln('${formatDate(order.createdAt)} ${formatTime(order.createdAt)}')
    ..writeln('النوع: ${order.type.label}${order.zoneName.isEmpty ? '' : ' - ${order.zoneName}'}')
    ..writeln('------------------------------');
  for (final line in order.lines) {
    buffer.writeln('${line.quantity}× ${line.name}  ${Money.format(line.total)}');
  }
  buffer
    ..writeln('------------------------------')
    ..writeln('الإجمالي الفرعي  ${Money.format(order.subtotal)}');
  if (order.discountAmount > 0) {
    buffer.writeln('الخصم ${order.discountLabel}  -${Money.format(order.discountAmount)}');
  }
  if (order.deliveryFee > 0) {
    buffer.writeln('التوصيل ${order.zoneName}  ${Money.format(order.deliveryFee)}');
  }
  buffer
    ..writeln('الإجمالي  ${Money.format(order.total)}')
    ..writeln('طريقة الدفع: ${order.method.label}');
  if (order.method == PaymentMethod.cash) {
    buffer
      ..writeln('المدفوع  ${Money.format(order.paidAmount)}')
      ..writeln('الباقي  ${Money.format(order.changeDue)}');
  }
  buffer.writeln('الكاشير: ${order.cashierName}');
  return buffer.toString();
}

Widget _row(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
