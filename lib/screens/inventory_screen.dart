import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/raw_material.dart';
import '../models/staff_member.dart';
import '../state/brisket_provider.dart';
import '../widgets/status_badge.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String _search = '';
  bool _onlyLowStock = false;

  Future<void> _openMaterialForm({RawMaterial? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'لحوم');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'كغ');
    final qtyCtrl = TextEditingController(
      text: existing != null ? '${existing.currentQty}' : '10',
    );
    final minCtrl = TextEditingController(
      text: existing != null ? '${existing.minThreshold}' : '5',
    );
    final costCtrl = TextEditingController(
      text: existing != null ? '${existing.unitCostLyd}' : '',
    );
    final supCtrl = TextEditingController(text: existing?.defaultSupplier ?? '');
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
                  existing == null ? 'إضافة مادة خام جديدة' : 'تعديل المادة الخام',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (error != null) ...[
                  Text(error!,
                      style: const TextStyle(
                          color: BrisketColors.danger, fontSize: 12.5)),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم المادة الخام'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: catCtrl,
                        decoration: const InputDecoration(labelText: 'التصنيف'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(
                          labelText: 'الوحدة (كغ / كيس / قطعة)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'الرصيد الحالي'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'حد التنبيه الأدنى'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'تكلفة الوحدة (د.ل)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: supCtrl,
                        decoration:
                            const InputDecoration(labelText: 'المورّد الافتراضي'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final err = await context
                        .read<BrisketProvider>()
                        .saveRawMaterial(
                          existingId: existing?.id,
                          name: nameCtrl.text,
                          category: catCtrl.text,
                          unit: unitCtrl.text,
                          currentQty: double.tryParse(qtyCtrl.text) ?? 0,
                          minThreshold: double.tryParse(minCtrl.text) ?? 5,
                          unitCostLyd: double.tryParse(costCtrl.text) ?? 0,
                          defaultSupplier: supCtrl.text,
                        );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      setSheetState(() => error = err);
                    } else {
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        const SnackBar(content: Text('تم حفظ بيانات المادة الخام')),
                      );
                    }
                  },
                  child: const Text('حفظ في المخزون'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openQuickPurchaseSheet(RawMaterial m) async {
    final qtyCtrl = TextEditingController(text: '${m.suggestedReorderQty}');
    final costCtrl = TextEditingController(text: '${m.unitCostLyd}');
    final supCtrl = TextEditingController(text: m.defaultSupplier);
    final notesCtrl = TextEditingController(
      text: 'طلب شراء عاجل بسبب نقص الرصيد عن الحد الأدنى',
    );
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: BrisketColors.charcoalSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final qty = double.tryParse(qtyCtrl.text) ?? 0;
          final cost = double.tryParse(costCtrl.text) ?? 0;
          final total = qty * cost;

          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              18,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'إنشاء طلب شراء — ${m.name}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (error != null) ...[
                  Text(error!,
                      style: const TextStyle(
                          color: BrisketColors.danger, fontSize: 12.5)),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setSheetState(() {}),
                        decoration: InputDecoration(
                          labelText: 'الكمية (${m.unit})',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setSheetState(() {}),
                        decoration:
                            const InputDecoration(labelText: 'سعر الوحدة (د.ل)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: supCtrl,
                  decoration: const InputDecoration(labelText: 'اسم المورّد'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'ملاحظات الطلب'),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'التكلفة الإجمالية المتوقعة:',
                      style: TextStyle(color: BrisketColors.stoneText),
                    ),
                    Text(
                      formatLyd(total),
                      style: const TextStyle(
                        color: BrisketColors.emberLight,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final p = context.read<BrisketProvider>();
                    final err = await p.createPurchaseOrder(
                      materialId: m.id,
                      quantity: double.tryParse(qtyCtrl.text) ?? 0,
                      unitCostLyd: double.tryParse(costCtrl.text) ?? 0,
                      supplierName: supCtrl.text,
                      notes: notesCtrl.text,
                    );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      setSheetState(() => error = err);
                    } else {
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            p.isManager
                                ? 'تم إنشاء واعتماد طلب الشراء فوراً'
                                : 'تم إرسال طلب الشراء بانتظار موافقة المدير',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.shopping_cart_checkout_rounded, size: 18),
                  label: const Text('إرسال طلب الشراء'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BrisketProvider>();
    final role = p.currentStaff?.role;
    final canManageCatalog =
        role == StaffRole.manager || role == StaffRole.procurement;
    final lowCount = p.lowStockMaterials.length;

    final q = _search.trim().toLowerCase();
    final items = p.materials.where((m) {
      if (_onlyLowStock && !m.needsReorder) return false;
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q) ||
          m.defaultSupplier.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canManageCatalog
          ? FloatingActionButton.extended(
              backgroundColor: BrisketColors.ember,
              foregroundColor: Colors.white,
              onPressed: () => _openMaterialForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('مادة خام'),
            )
          : null,
      body: Column(
        children: [
          if (lowCount > 0)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: BrisketColors.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: BrisketColors.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: BrisketColors.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تنبيه: يوجد $lowCount مواد خام وصلت للحد الأدنى أو نفدت وتحتاج إعادة طلب.',
                      style: const TextStyle(
                        color: BrisketColors.warning,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'ابحث باسم المادة الخام أو المورّد...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text('النواقص ($lowCount)'),
                  selected: _onlyLowStock,
                  onSelected: (v) => setState(() => _onlyLowStock = v),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 86),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final m = items[index];
                final statusColor = m.isOutOfStock
                    ? BrisketColors.danger
                    : m.isLowStock
                        ? BrisketColors.warning
                        : BrisketColors.success;
                final statusLabel = m.isOutOfStock
                    ? 'نفد من المخزون'
                    : m.isLowStock
                        ? 'مخزون منخفض'
                        : 'متوفر';

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${m.category} · ${formatLyd(m.unitCostLyd)} / ${m.unit}',
                                    style: const TextStyle(
                                      color: BrisketColors.stoneText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(label: statusLabel, color: statusColor),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'الرصيد الحالي: ${m.currentQty} ${m.unit}  (الحد الأدنى: ${m.minThreshold})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'المورّد: ${m.defaultSupplier}',
                                    style: const TextStyle(
                                      color: BrisketColors.mutedText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'خصم استهلاك مطبخ (-1)',
                                  onPressed: m.currentQty > 0
                                      ? () => p.adjustMaterialStock(m.id, -1)
                                      : null,
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: BrisketColors.danger,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'إضافة رصيد (+1)',
                                  onPressed: () => p.adjustMaterialStock(m.id, 1),
                                  icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: BrisketColors.success,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (canManageCatalog)
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _openQuickPurchaseSheet(m),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: m.needsReorder
                                        ? BrisketColors.ember
                                        : BrisketColors.charcoalElevated,
                                  ),
                                  icon: const Icon(
                                    Icons.shopping_cart_checkout_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    m.needsReorder
                                        ? 'إنشاء طلب شراء (${m.suggestedReorderQty} ${m.unit})'
                                        : 'طلب شراء',
                                  ),
                                ),
                              ),
                            if (canManageCatalog) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'تعديل',
                                onPressed: () => _openMaterialForm(existing: m),
                                icon: const Icon(Icons.edit_outlined, size: 19),
                              ),
                              if (p.isManager)
                                IconButton(
                                  tooltip: 'حذف',
                                  onPressed: () => p.deleteRawMaterial(m.id),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: BrisketColors.danger,
                                  ),
                                ),
                            ],
                          ],
                        ),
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
