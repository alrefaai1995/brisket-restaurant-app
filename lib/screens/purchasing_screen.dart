import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/branch.dart';
import '../models/purchase_order.dart';
import '../services/pdf_report_service.dart';
import '../state/brisket_provider.dart';
import '../widgets/status_badge.dart';

class PurchasingScreen extends StatefulWidget {
  const PurchasingScreen({super.key});

  @override
  State<PurchasingScreen> createState() => _PurchasingScreenState();
}

class _PurchasingScreenState extends State<PurchasingScreen> {
  PurchaseOrderStatus? _statusFilter;
  String _search = '';

  Color _statusColor(PurchaseOrderStatus s) => switch (s) {
        PurchaseOrderStatus.pendingApproval => BrisketColors.warning,
        PurchaseOrderStatus.approved => BrisketColors.info,
        PurchaseOrderStatus.received => BrisketColors.success,
        PurchaseOrderStatus.rejected => BrisketColors.danger,
      };

  Future<void> _openCreatePoSheet() async {
    final p = context.read<BrisketProvider>();
    if (p.materials.isEmpty) return;

    String selectedMatId = p.materials.first.id;
    final qtyCtrl = TextEditingController(
      text: '${p.materials.first.suggestedReorderQty}',
    );
    final costCtrl = TextEditingController(
      text: '${p.materials.first.unitCostLyd}',
    );
    final supCtrl = TextEditingController(
      text: p.materials.first.defaultSupplier,
    );
    final notesCtrl = TextEditingController();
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
          final mat = p.materials.firstWhere((m) => m.id == selectedMatId);
          final total = (double.tryParse(qtyCtrl.text) ?? 0) *
              (double.tryParse(costCtrl.text) ?? 0);

          return Padding(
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
                  const Text(
                    'إنشاء طلب شراء جديد',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (error != null) ...[
                    Text(error!,
                        style: const TextStyle(
                            color: BrisketColors.danger, fontSize: 12.5)),
                    const SizedBox(height: 8),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: selectedMatId,
                    decoration: const InputDecoration(labelText: 'المادة الخام'),
                    dropdownColor: BrisketColors.charcoalElevated,
                    items: p.materials
                        .map(
                          (m) => DropdownMenuItem(
                            value: m.id,
                            child: Text('${m.name} (${m.currentQty} ${m.unit})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final next = p.materials.firstWhere((m) => m.id == v);
                      setSheetState(() {
                        selectedMatId = v;
                        qtyCtrl.text = '${next.suggestedReorderQty}';
                        costCtrl.text = '${next.unitCostLyd}';
                        supCtrl.text = next.defaultSupplier;
                      });
                    },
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
                          onChanged: (_) => setSheetState(() {}),
                          decoration:
                              InputDecoration(labelText: 'الكمية (${mat.unit})'),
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
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات للمدير / التوريد',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('الإجمالي:',
                          style: TextStyle(color: BrisketColors.stoneText)),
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
                  ElevatedButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final err = await p.createPurchaseOrder(
                        materialId: selectedMatId,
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
                                  ? 'تم إنشاء واعتماد طلب الشراء مباشرة'
                                  : 'تم رفع طلب الشراء للمدير للموافقة',
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('حفظ وإرسال الطلب'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openRejectDialog(PurchaseOrder po) async {
    final reasonCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BrisketColors.charcoalSurface,
        title: Text('رفض الطلب ${po.poNumber}'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'سبب الرفض',
            hintText: 'مثال: السعر مرتفع أو الكمية متوفرة حالياً',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: BrisketColors.danger),
            onPressed: () async {
              await context
                  .read<BrisketProvider>()
                  .rejectPurchaseOrder(po.id, reasonCtrl.text);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('تأكيد الرفض'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BrisketProvider>();
    final q = _search.trim().toLowerCase();

    final list = p.purchaseOrders.where((po) {
      if (_statusFilter != null && po.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      return po.poNumber.toLowerCase().contains(q) ||
          po.materialName.toLowerCase().contains(q) ||
          po.supplierName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BrisketColors.ember,
        foregroundColor: Colors.white,
        onPressed: _openCreatePoSheet,
        icon: const Icon(Icons.add_shopping_cart_rounded),
        label: const Text('طلب شراء'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'ابحث برقم الطلب أو المادة أو المورّد...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final bytes =
                        await PdfReportService.buildPurchasingReportPdf(
                      purchaseOrders: p.purchaseOrders,
                      lowStockMaterials: p.lowStockMaterials,
                      branchLabel: p.activeBranch.labelAr,
                    );
                    await PdfReportService.sharePdf(
                      bytes,
                      filename: 'brisket_purchasing_report.pdf',
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded,
                      size: 18, color: BrisketColors.emberLight),
                  label: const Text('PDF'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                ChoiceChip(
                  label: Text('الكل (${p.purchaseOrders.length})'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                for (final st in PurchaseOrderStatus.values) ...[
                  ChoiceChip(
                    label: Text(st.labelAr),
                    selected: _statusFilter == st,
                    onSelected: (_) => setState(() => _statusFilter = st),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد طلبات شراء مطابقة.',
                      style: TextStyle(color: BrisketColors.stoneText),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 86),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final po = list[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    po.poNumber,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const Spacer(),
                                  StatusBadge(
                                    label: po.status.labelAr,
                                    color: _statusColor(po.status),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                po.materialName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'الكمية: ${po.quantity} ${po.unit} × ${formatLyd(po.unitCostLyd)} = ${formatLyd(po.totalCostLyd)}',
                                style: const TextStyle(
                                  color: BrisketColors.emberLight,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'المورّد: ${po.supplierName} · مقدّم الطلب: ${po.requestedByName}',
                                style: const TextStyle(
                                  color: BrisketColors.stoneText,
                                  fontSize: 12,
                                ),
                              ),
                              if (po.approvedByName != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'بواسطة الإدارة: ${po.approvedByName}',
                                  style: const TextStyle(
                                    color: BrisketColors.mutedText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              if (po.notes.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'ملاحظة: ${po.notes}',
                                  style: const TextStyle(
                                    color: BrisketColors.stoneText,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                              if (po.rejectionReason != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'سبب الرفض: ${po.rejectionReason}',
                                  style: const TextStyle(
                                    color: BrisketColors.danger,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],

                              // أزرار دورة العمل حسب الصلاحية والحالة
                              if (po.status ==
                                      PurchaseOrderStatus.pendingApproval &&
                                  p.isManager) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          await p.approvePurchaseOrder(po.id);
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'تم اعتماد ${po.poNumber} بنجاح',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.check_rounded,
                                            size: 17),
                                        label: const Text('اعتماد المدير'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      onPressed: () => _openRejectDialog(po),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: BrisketColors.danger,
                                      ),
                                      child: const Text('رفض'),
                                    ),
                                  ],
                                ),
                              ],

                              if (po.status == PurchaseOrderStatus.approved) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: BrisketColors.success,
                                    ),
                                    onPressed: () async {
                                      final err = await p
                                          .receivePurchaseOrderIntoStock(po.id);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            err ??
                                                'تم استلام ${po.poNumber} وإضافة +${po.quantity} ${po.unit} إلى المخزون تلقائياً',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                        Icons.inventory_rounded,
                                        size: 18),
                                    label: const Text(
                                      'تأكيد الاستلام وإضافة تلقائية للمخزون',
                                    ),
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
