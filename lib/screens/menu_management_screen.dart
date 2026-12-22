import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/grill_order.dart';
import '../state/brisket_provider.dart';
import '../widgets/status_badge.dart';

/// شاشة إدارة قائمة المشويات والأصناف (إضافة / تعديل / حذف / إيقاف التوفر الفوري).
class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  String _search = '';
  String? _selectedCategory;

  Future<void> _openDishForm({GrillDish? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'مشويات فحم');
    final priceCtrl = TextEditingController(
      text: existing != null ? '${existing.priceLyd}' : '',
    );
    final prepCtrl = TextEditingController(
      text: existing != null ? '${existing.prepMinutes}' : '12',
    );
    bool available = existing?.available ?? true;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: BrisketColors.charcoalSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'إضافة صنف مشويات جديد' : 'تعديل الصنف',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (error != null) ...[
                  Text(
                    error!,
                    style: const TextStyle(color: BrisketColors.danger, fontSize: 12.5),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الطبق',
                    hintText: 'مثال: تكساس بريسكت مدخن',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(
                    labelText: 'التصنيف',
                    hintText: 'مشويات مدخنة / مشويات فحم / مقبلات / مشروبات',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'السعر (د.ل)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: prepCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'مدة التحضير (د)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: available,
                  activeThumbColor: BrisketColors.success,
                  title: const Text(
                    'متوفر للطلب حالياً',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  onChanged: (v) => setSheetState(() => available = v),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final err = await context.read<BrisketProvider>().saveMenuDish(
                          existingId: existing?.id,
                          name: nameCtrl.text,
                          category: catCtrl.text,
                          priceLyd: double.tryParse(priceCtrl.text) ?? 0,
                          prepMinutes: int.tryParse(prepCtrl.text) ?? 12,
                          available: available,
                        );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      setSheetState(() => error = err);
                    } else {
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        const SnackBar(content: Text('تم حفظ الصنف في قائمة المشويات')),
                      );
                    }
                  },
                  child: const Text('حفظ الصنف'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BrisketProvider>();
    final categories = p.menuDishes.map((d) => d.category).toSet().toList();
    final q = _search.trim().toLowerCase();

    final list = p.menuDishes.where((d) {
      if (_selectedCategory != null && d.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return d.name.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة قائمة المشويات'),
      ),
      floatingActionButton: p.isManager
          ? FloatingActionButton.extended(
              backgroundColor: BrisketColors.ember,
              foregroundColor: Colors.white,
              onPressed: () => _openDishForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('صنف جديد'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'ابحث باسم الطبق أو التصنيف...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                ChoiceChip(
                  label: Text('الكل (${p.menuDishes.length})'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                for (final c in categories) ...[
                  ChoiceChip(
                    label: Text(c),
                    selected: _selectedCategory == c,
                    onSelected: (_) => setState(() => _selectedCategory = c),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 86),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final dish = list[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dish.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  decoration: dish.available
                                      ? null
                                      : TextDecoration.lineThrough,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  StatusBadge(
                                    label: formatLyd(dish.priceLyd),
                                    color: BrisketColors.emberLight,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${dish.category} · ${dish.prepMinutes} د',
                                    style: const TextStyle(
                                      color: BrisketColors.stoneText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: dish.available,
                          activeThumbColor: BrisketColors.success,
                          onChanged: (_) => p.toggleDishAvailability(dish.id),
                        ),
                        if (p.isManager) ...[
                          IconButton(
                            tooltip: 'تعديل',
                            onPressed: () => _openDishForm(existing: dish),
                            icon: const Icon(Icons.edit_outlined, size: 19),
                          ),
                          IconButton(
                            tooltip: 'حذف',
                            onPressed: () => p.deleteMenuDish(dish.id),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: BrisketColors.danger,
                            ),
                          ),
                        ],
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
  }
}
