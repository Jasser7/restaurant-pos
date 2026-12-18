import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../session.dart';
import '../widgets/common.dart';

class ShiftScreen extends StatelessWidget {
  const ShiftScreen({super.key, required this.store, required this.session});

  final AppStore store;
  final Session session;

  Future<void> _close(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تقفيل الوردية'),
        content: Text(
          'هيتحفظ تقرير الوردية الحالية (${store.orders.length} طلب) وتبدأ وردية جديدة فاضية. '
          'الطلبات المقفولة بتفضل في أرشيف التقارير.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('اقفل الوردية')),
        ],
      ),
    );
    if (confirmed != true) return;
    final record = await store.closeShift();
    if (!context.mounted) return;
    if (record == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مفيش طلبات تتقفل في الوردية دي')),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('تقفيل وردية #${record.index}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _kv('عدد الطلبات', '${record.orderCount}'),
            _kv('إجمالي قبل الخصم', Money.format(record.gross)),
            _kv('الخصومات',
                record.discounts == 0 ? Money.format(0) : '-${Money.format(record.discounts)}'),
            _kv('رسوم التوصيل', Money.format(record.deliveryFees)),
            _kv('الصافي', Money.format(record.net)),
            _kv('كاش', Money.format(record.byMethod[PaymentMethod.cash] ?? 0)),
          ],
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('تمام')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الوردية والتقفيل', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final summary = store.currentShift;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              Row(
                children: [
                  const Text('الوردية الحالية',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Pill('مفتوحة', background: AppColors.primarySoft),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 210,
                    child: StatCard(
                      label: 'صافي الوردية',
                      value: Money.format(summary.net),
                      icon: Icons.savings_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: StatCard(
                      label: 'عدد الطلبات',
                      value: '${summary.orderCount}',
                      caption: '${Money.items(summary.itemCount)} اتباع',
                      icon: Icons.receipt_long_rounded,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: StatCard(
                      label: 'كاش',
                      value: Money.format(summary.cashTotal),
                      icon: Icons.payments_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: StatCard(
                      label: 'إنستاباي',
                      value: Money.format(summary.instapayTotal),
                      icon: Icons.qr_code_2_rounded,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    _kv('إجمالي قبل الخصم', Money.format(summary.gross)),
                    _kv('إجمالي الخصومات',
                        summary.discounts == 0 ? Money.format(0) : '-${Money.format(summary.discounts)}'),
                    _kv('رسوم التوصيل', Money.format(summary.deliveryFees)),
                    const Divider(height: 24),
                    _kv('الصافي اللي لازم يكون في الدرج + المحفظة', Money.format(summary.net), bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (session.isManager)
                FilledButton.icon(
                  onPressed: summary.orderCount == 0 ? null : () => _close(context),
                  icon: const Icon(Icons.lock_clock_rounded, size: 20),
                  label: const Text('تقفيل الوردية وحفظ التقرير'),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.accent),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'تقفيل الوردية متاح للمدير فقط. الكاشير يقدر يشوف الأرقام قبل ما ينده المدير.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 28),
              const SectionTitle('تقارير الورديات المقفولة'),
              const SizedBox(height: 12),
              if (store.shifts.isEmpty)
                const EmptyState(
                  icon: Icons.history_rounded,
                  title: 'مفيش ورديات مقفولة',
                  body: 'أول تقفيل هيظهر هنا مع كل أرقامه',
                )
              else
                for (final shift in store.shifts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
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
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text('#${shift.index}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${shift.orderCount} طلب • ${formatDate(shift.closedAt)}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'كاش ${Money.format(shift.byMethod[PaymentMethod.cash] ?? 0)} • '
                                  'إنستاباي ${Money.format(shift.byMethod[PaymentMethod.instapay] ?? 0)} • '
                                  'خصومات ${Money.format(shift.discounts)}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            Money.format(shift.net),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget _kv(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: bold ? 14 : 13, color: AppColors.inkSoft)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 16 : 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: bold ? AppColors.primary : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
