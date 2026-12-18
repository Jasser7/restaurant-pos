import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/seed.dart';
import '../../data/store.dart';
import '../session.dart';
import 'pos_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});

  final AppStore store;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController(text: 'الكاشير');

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String get _cashierName {
    final name = _nameController.text.trim();
    return name.isEmpty ? 'الكاشير' : name;
  }

  void _enter({required bool isManager}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PosScreen(
          store: widget.store,
          session: Session(isManager: isManager, name: isManager ? 'المدير' : _cashierName),
        ),
      ),
    );
  }

  Future<void> _askPin() async {
    final pin = await showDialog<String>(
      context: context,
      builder: (_) => _PinDialog(expected: widget.store.managerPin),
    );
    if (pin == 'ok' && mounted) _enter(isManager: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final panel = _LoginCard(
            store: widget.store,
            nameController: _nameController,
            onCashier: () => _enter(isManager: false),
            onManager: _askPin,
          );
          if (!wide) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  const _BrandHero(compact: true),
                  Padding(padding: const EdgeInsets.all(24), child: panel),
                ],
              ),
            );
          }
          return Row(
            children: [
              const Expanded(flex: 5, child: _BrandHero()),
              Expanded(flex: 4, child: Center(child: SingleChildScrollView(child: panel))),
            ],
          );
        },
      ),
    );
  }
}

class _BrandHero extends StatelessWidget {
  const _BrandHero({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 24),
        const Text(
          'نقطة بيع المطعم',
          style: TextStyle(
            color: Colors.white,
            fontSize: 38,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'نقطة بيع المطعم: منيو، خصومات، توصيل، وتقفيل وردية.',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 15, height: 1.7),
        ),
        const SizedBox(height: 28),
        if (!compact) ...[
          const _HeroPoint(icon: Icons.receipt_long_rounded, text: 'فاتورة محسوبة بالقرش، بدون كسور عشوائية'),
          const _HeroPoint(icon: Icons.local_offer_rounded, text: 'خصم بنسبة أو مبلغ أو كود، على الإجمالي قبل التوصيل'),
          const _HeroPoint(icon: Icons.query_stats_rounded, text: 'تقرير وردية لكل طريقة دفع قبل التقفيل'),
        ],
      ],
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: compact ? 24 : 56, vertical: compact ? 24 : 48),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF14532D), Color(0xFF0B3B21)],
        ),
      ),
      child: compact ? content : Center(child: content),
    );
  }
}

class _HeroPoint extends StatelessWidget {
  const _HeroPoint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 20),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              text,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.store,
    required this.nameController,
    required this.onCashier,
    required this.onManager,
  });

  final AppStore store;
  final TextEditingController nameController;
  final VoidCallback onCashier;
  final VoidCallback onManager;

  @override
  Widget build(BuildContext context) {
    final isDefaultPin = store.managerPin == Seed.managerPin;
    return Container(
      width: 380,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(store.restaurantName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('اختار مين داخل على الكاشير', style: TextStyle(color: AppColors.inkSoft, fontSize: 14)),
          const SizedBox(height: 24),
          const Text('اسم الكاشير', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(hintText: 'مثال: كاشير 1'),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onCashier,
            icon: const Icon(Icons.point_of_sale_rounded, size: 20),
            label: const Text('دخول كاشير'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onManager,
            icon: const Icon(Icons.admin_panel_settings_outlined, size: 20),
            label: const Text('دخول مدير (PIN)'),
          ),
          if (isDefaultPin) ...[
            const SizedBox(height: 18),
            Text(
              'نسخة تجريبية ببيانات وهمية — دخول المدير بـ 2468، وغيّره من إعدادات المطعم.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.inkSoft.withValues(alpha: 0.9)),
            ),
          ],
        ],
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.expected});

  final String expected;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.trim() == widget.expected) {
      Navigator.of(context).pop('ok');
    } else {
      setState(() => _error = 'الرقم غلط، جرب تاني');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('PIN المدير'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'أدخل الرقم',
              counterText: '',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
        FilledButton(onPressed: _submit, child: const Text('دخول')),
      ],
    );
  }
}
