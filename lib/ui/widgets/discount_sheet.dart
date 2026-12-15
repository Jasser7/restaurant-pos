import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../domain/pricing.dart';
import '../pos_controller.dart';

Future<void> showDiscountSheet(
  BuildContext context, {
  required PosController controller,
  required AppStore store,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _DiscountSheet(controller: controller, store: store),
  );
}

class _DiscountSheet extends StatefulWidget {
  const _DiscountSheet({required this.controller, required this.store});

  final PosController controller;
  final AppStore store;

  @override
  State<_DiscountSheet> createState() => _DiscountSheetState();
}

class _DiscountSheetState extends State<_DiscountSheet> {
  DiscountKind _kind = DiscountKind.percent;
  final TextEditingController _valueController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _valueController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _apply() {
    final subtotal = widget.controller.breakdown.subtotal;
    if (subtotal <= 0) {
      setState(() => _error = 'ضيف أصناف الأول');
      return;
    }
    if (_kind == DiscountKind.promo) {
      final ok = widget.controller.applyPromo(_codeController.text, widget.store.promos);
      if (!ok) {
        setState(() => _error = 'الكود مش موجود أو موقوف');
        return;
      }
      Navigator.of(context).pop();
      return;
    }
    final parsed = _kind == DiscountKind.percent
        ? int.tryParse(_valueController.text.trim())
        : Money.parse(_valueController.text);
    if (parsed == null || parsed <= 0) {
      setState(() => _error = _kind == DiscountKind.percent ? 'اكتب نسبة من 1 لـ 100' : 'اكتب مبلغ صحيح');
      return;
    }
    if (_kind == DiscountKind.percent && parsed > 100) {
      setState(() => _error = 'النسبة مينفعش تزيد عن 100%');
      return;
    }
    if (_kind == DiscountKind.fixed && parsed > subtotal) {
      setState(() => _error = 'المبلغ أكبر من إجمالي الطلب');
      return;
    }
    widget.controller.applyDiscount(
      Discount(
        kind: _kind,
        value: parsed,
        label: _kind == DiscountKind.percent ? 'خصم $parsed%' : 'خصم يدوي',
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('خصم على الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<DiscountKind>(
            segments: const [
              ButtonSegment(value: DiscountKind.percent, label: Text('نسبة %')),
              ButtonSegment(value: DiscountKind.fixed, label: Text('مبلغ')),
              ButtonSegment(value: DiscountKind.promo, label: Text('كود')),
            ],
            selected: {_kind},
            showSelectedIcon: false,
            onSelectionChanged: (value) => setState(() {
              _kind = value.first;
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
          if (_kind == DiscountKind.promo) ...[
            TextField(
              controller: _codeController,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(labelText: 'كود الخصم', errorText: _error, hintText: 'SAVE10'),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final promo in widget.store.promos.where((p) => p.active))
                  ActionChip(
                    label: Text('${promo.code} • ${promo.description}'),
                    onPressed: () {
                      _codeController.text = promo.code;
                      _apply();
                    },
                  ),
              ],
            ),
          ] else
            TextField(
              controller: _valueController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _kind == DiscountKind.percent ? 'النسبة' : 'المبلغ (${Money.currency})',
                errorText: _error,
                hintText: _kind == DiscountKind.percent ? '10' : '15.00',
              ),
            ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _apply, child: const Text('تطبيق الخصم')),
        ],
      ),
    );
  }
}
