import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة المطعم', style: TextStyle(fontWeight: FontWeight.w700)),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelStyle: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600),
            tabs: [
              Tab(text: 'الأصناف'),
              Tab(text: 'الأقسام'),
              Tab(text: 'التوصيل'),
              Tab(text: 'أكواد الخصم'),
              Tab(text: 'الإعدادات'),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => TabBarView(
            children: [
              _ItemsTab(store: store),
              _CategoriesTab(store: store),
              _ZonesTab(store: store),
              _PromosTab(store: store),
              _SettingsTab(store: store),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemsTab extends StatelessWidget {
  const _ItemsTab({required this.store});

  final AppStore store;

  Future<void> _edit(BuildContext context, {MenuItem? item}) async {
    final nameController = TextEditingController(text: item?.name ?? '');
    final priceController = TextEditingController(text: item == null ? '' : Money.plain(item.price));
    final descriptionController = TextEditingController(text: item?.description ?? '');
    var categoryId = item?.categoryId ?? store.categories.first.id;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(item == null ? 'صنف جديد' : 'تعديل صنف'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'اسم الصنف'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'السعر (${Money.currency})'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: categoryId,
                  decoration: const InputDecoration(labelText: 'القسم'),
                  items: [
                    for (final category in store.categories)
                      DropdownMenuItem(value: category.id, child: Text(category.name)),
                  ],
                  onChanged: (value) => setDialogState(() => categoryId = value ?? categoryId),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'وصف قصير (اختياري)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final price = Money.parse(priceController.text);
                if (nameController.text.trim().isEmpty || price == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('الاسم والسعر مطلوبين وبشكل صحيح')),
                  );
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await store.saveItem(
        MenuItem(
          id: item?.id ?? AppStore.newId('it'),
          categoryId: categoryId,
          name: nameController.text.trim(),
          price: Money.parse(priceController.text)!,
          description: descriptionController.text.trim(),
          available: item?.available ?? true,
        ),
      );
    }
    nameController.dispose();
    priceController.dispose();
    descriptionController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Row(
          children: [
            Text('${Money.items(store.items.length)} في المنيو',
                style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _edit(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('صنف جديد'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final category in store.categories) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 6),
            child: Text(category.name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          for (final item in store.itemsOf(category.id))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          if (item.description.isNotEmpty)
                            Text(item.description,
                                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
                        ],
                      ),
                    ),
                    Text(Money.format(item.price),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(width: 12),
                    Switch(
                      value: item.available,
                      onChanged: (_) => store.toggleItemAvailability(item.id),
                    ),
                    IconButton(
                      tooltip: 'تعديل',
                      onPressed: () => _edit(context, item: item),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                    IconButton(
                      tooltip: 'حذف',
                      onPressed: () => store.deleteItem(item.id),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _CategoriesTab extends StatelessWidget {
  const _CategoriesTab({required this.store});

  final AppStore store;

  Future<void> _add(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('قسم جديد'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'اسم القسم')),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await store.saveCategory(MenuCategory(id: AppStore.newId('cat'), name: name));
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Row(
          children: [
            Text('${store.categories.length} قسم',
                style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('قسم جديد'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final category in store.categories)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Text(category.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 10),
                  Pill('${store.itemsOf(category.id).length} صنف'),
                  const Spacer(),
                  IconButton(
                    tooltip: 'حذف',
                    onPressed: store.itemsOf(category.id).isEmpty
                        ? () => store.deleteCategory(category.id)
                        : null,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ZonesTab extends StatelessWidget {
  const _ZonesTab({required this.store});

  final AppStore store;

  Future<void> _edit(BuildContext context, {DeliveryZone? zone}) async {
    final nameController = TextEditingController(text: zone?.name ?? '');
    final feeController = TextEditingController(text: zone == null ? '' : Money.plain(zone.fee));
    final etaController = TextEditingController(text: zone?.etaMinutes.toString() ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(zone == null ? 'منطقة جديدة' : 'تعديل منطقة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'اسم المنطقة')),
            const SizedBox(height: 12),
            TextField(
              controller: feeController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'سعر التوصيل (${Money.currency})'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: etaController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'وقت التوصيل (دقيقة)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved == true) {
      final fee = Money.parse(feeController.text);
      final eta = int.tryParse(etaController.text.trim());
      if (nameController.text.trim().isNotEmpty && fee != null && eta != null) {
        await store.saveZone(
          DeliveryZone(
            id: zone?.id ?? AppStore.newId('zone'),
            name: nameController.text.trim(),
            fee: fee,
            etaMinutes: eta,
          ),
        );
      }
    }
    nameController.dispose();
    feeController.dispose();
    etaController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Row(
          children: [
            Text(store.zones.length == 1 ? 'منطقة توصيل واحدة' : '${store.zones.length} مناطق توصيل',
                style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _edit(context),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text('منطقة جديدة'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final zone in store.zones)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text(zone.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 10),
                  Pill('${zone.etaMinutes} دقيقة', color: AppColors.accent),
                  const Spacer(),
                  Text(Money.format(zone.fee), style: const TextStyle(fontWeight: FontWeight.w700)),
                  IconButton(
                    tooltip: 'تعديل المنطقة',
                    onPressed: () => _edit(context, zone: zone),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
                  IconButton(
                    tooltip: 'حذف المنطقة',
                    onPressed: () => store.deleteZone(zone.id),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PromosTab extends StatelessWidget {
  const _PromosTab({required this.store});

  final AppStore store;

  Future<void> _add(BuildContext context) async {
    final codeController = TextEditingController();
    final valueController = TextEditingController();
    var kind = DiscountKind.percent;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('كود خصم جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'الكود'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<DiscountKind>(
                segments: const [
                  ButtonSegment(value: DiscountKind.percent, label: Text('نسبة %')),
                  ButtonSegment(value: DiscountKind.fixed, label: Text('مبلغ')),
                ],
                selected: {kind},
                showSelectedIcon: false,
                onSelectionChanged: (value) => setDialogState(() => kind = value.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: valueController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: kind == DiscountKind.percent ? 'النسبة' : 'المبلغ (${Money.currency})',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final code = codeController.text.trim().toUpperCase();
      final value = kind == DiscountKind.percent
          ? int.tryParse(valueController.text.trim())
          : Money.parse(valueController.text);
      if (code.isNotEmpty && value != null && value > 0) {
        await store.savePromo(PromoCode(code: code, kind: kind, value: value));
      }
    }
    codeController.dispose();
    valueController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Row(
          children: [
            const Text('أكواد الخصم', style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('كود جديد'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final promo in store.promos)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Text(promo.code,
                      style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1)),
                  const SizedBox(width: 10),
                  Pill(promo.description, color: AppColors.accent),
                  const Spacer(),
                  Switch(
                    value: promo.active,
                    onChanged: (_) => store.savePromo(promo.copyWith(active: !promo.active)),
                  ),
                  IconButton(
                    onPressed: () => store.deletePromo(promo.code),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.danger),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SettingsTab extends StatefulWidget {
  const _SettingsTab({required this.store});

  final AppStore store;

  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  late final TextEditingController _name = TextEditingController(text: widget.store.restaurantName);
  late final TextEditingController _phone = TextEditingController(text: widget.store.restaurantPhone);
  final TextEditingController _pin = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const SectionTitle('بيانات المطعم'),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'اسم المطعم'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'تليفون المطعم (بيظهر على الفاتورة)',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _pin,
          keyboardType: TextInputType.number,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'PIN مدير جديد (4 أرقام على الأقل)'),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () async {
            await widget.store.updateSettings(
              restaurantName: _name.text,
              restaurantPhone: _phone.text,
              managerPin: _pin.text.trim().length >= 4 ? _pin.text.trim() : null,
            );
            if (!context.mounted) return;
            _pin.clear();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم حفظ الإعدادات')),
            );
          },
          child: const Text('حفظ الإعدادات'),
        ),
        const SizedBox(height: 32),
        const SectionTitle('منطقة الخطر'),
        const SizedBox(height: 8),
        Text(
          'استعادة البيانات الافتراضية بتمسح المنيو والأوردرات وكل التقارير وترجع للبيانات الأولية.',
          style: TextStyle(fontSize: 13, color: AppColors.inkSoft.withValues(alpha: 0.9)),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('استعادة البيانات؟'),
                content: const Text('كل الأوردرات والتقارير هتتمسح نهائيًا.'),
                actions: [
                  TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('امسح واستعيد'),
                  ),
                ],
              ),
            );
            if (ok == true) {
              await widget.store.resetToSeed();
              if (!context.mounted) return;
              _name.text = widget.store.restaurantName;
            }
          },
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: const Text('استعادة البيانات الافتراضية'),
        ),
      ],
    );
  }
}
