import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../services/pdf_report_service.dart';
import '../models/branch.dart';
import '../state/brisket_provider.dart';
import '../widgets/metric_card.dart';
import '../widgets/status_badge.dart';
import 'menu_management_screen.dart';

class ManagerOverviewScreen extends StatelessWidget {
  const ManagerOverviewScreen({super.key, required this.onJumpToTab});

  final void Function(String tabId) onJumpToTab;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BrisketProvider>();
    final pendingPos = p.pendingApprovalPOs;
    final lowStock = p.lowStockMaterials;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // شبكة المؤشرات الرئيسية
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: MediaQuery.of(context).size.width > 720 ? 4 : 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            MetricCard(
              title: 'مبيعات اليوم',
              value: formatLyd(p.todaySalesLyd),
              subtitle: '${p.activeKitchenOrders.length} طلبات نشطة الآن',
              icon: Icons.trending_up_rounded,
              accent: BrisketColors.emberLight,
            ),
            MetricCard(
              title: 'إشغال الصالة',
              value: '${p.occupiedTablesCount} / ${p.tables.length}',
              subtitle: 'طاولات مشغولة حالياً',
              icon: Icons.table_restaurant_rounded,
              accent: BrisketColors.info,
            ),
            MetricCard(
              title: 'المشتريات المستلمة',
              value: formatLyd(p.receivedPurchasesCostLyd),
              subtitle: '${pendingPos.length} بانتظار موافقتك',
              icon: Icons.shopping_cart_checkout_rounded,
              accent: BrisketColors.warning,
            ),
            MetricCard(
              title: 'صافي رواتب الشهر',
              value: formatLyd(p.totalMonthlyPayrollLyd),
              subtitle: '${p.onShiftStaffCount} موظفين في الوردية',
              icon: Icons.payments_rounded,
              accent: BrisketColors.success,
            ),
          ],
        ),

        const SizedBox(height: 14),

        // أدوات الإدارة السريعة (قائمة المشويات + تقارير PDF)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MenuManagementScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.restaurant_menu_rounded, size: 17),
              label: Text('قائمة المشويات (${p.menuDishes.length})'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final bytes =
                    await PdfReportService.buildPayrollReportPdf(
                  p.staff,
                  branchLabel: p.activeBranch.labelAr,
                );
                await PdfReportService.sharePdf(
                  bytes,
                  filename: 'brisket_payroll_report.pdf',
                );
              },
              icon: const Icon(
                Icons.picture_as_pdf_rounded,
                size: 17,
                color: BrisketColors.emberLight,
              ),
              label: const Text('تقرير الرواتب PDF'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final bytes = await PdfReportService.buildPurchasingReportPdf(
                  purchaseOrders: p.purchaseOrders,
                  lowStockMaterials: p.lowStockMaterials,
                  branchLabel: p.activeBranch.labelAr,
                );
                await PdfReportService.sharePdf(
                  bytes,
                  filename: 'brisket_purchasing_report.pdf',
                );
              },
              icon: const Icon(
                Icons.receipt_long_rounded,
                size: 17,
                color: BrisketColors.emberLight,
              ),
              label: const Text('تقرير المشتريات PDF'),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // طلبات المشتريات التي تنتظر موافقة المدير
        _SectionHeader(
          title: 'طلبات شراء تنتظر موافقتك (${pendingPos.length})',
          actionLabel: 'كل المشتريات',
          onAction: () => onJumpToTab('purchasing'),
        ),
        const SizedBox(height: 8),
        if (pendingPos.isEmpty)
          const _EmptyCard(
            icon: Icons.check_circle_outline_rounded,
            message: 'لا توجد طلبات شراء معلّقة بانتظار الموافقة حالياً.',
            color: BrisketColors.success,
          )
        else
          ...pendingPos.map(
            (po) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${po.poNumber} · ${po.materialName}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          StatusBadge(
                            label: formatLyd(po.totalCostLyd),
                            color: BrisketColors.emberLight,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'الكمية: ${po.quantity} ${po.unit} · المورّد: ${po.supplierName}',
                        style: const TextStyle(
                          color: BrisketColors.stoneText,
                          fontSize: 12.5,
                        ),
                      ),
                      if (po.notes.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          po.notes,
                          style: const TextStyle(
                            color: BrisketColors.mutedText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                await p.approvePurchaseOrder(po.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('تم اعتماد ${po.poNumber} للتوريد'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: const Text('اعتماد الطلب'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () async {
                              await p.rejectPurchaseOrder(
                                  po.id, 'تأجيل الشراء لوقت لاحق');
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('تم رفض ${po.poNumber}'),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: BrisketColors.danger,
                            ),
                            child: const Text('رفض'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        const SizedBox(height: 18),

        // تنبيهات نقص المواد الخام
        _SectionHeader(
          title: 'تنبيهات نقص المواد الخام (${lowStock.length})',
          actionLabel: 'إدارة المخزون',
          onAction: () => onJumpToTab('inventory'),
        ),
        const SizedBox(height: 8),
        if (lowStock.isEmpty)
          const _EmptyCard(
            icon: Icons.verified_rounded,
            message: 'جميع المواد الخام فوق الحد الأدنى المطلوب.',
            color: BrisketColors.success,
          )
        else
          ...lowStock.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: Icon(
                    m.isOutOfStock
                        ? Icons.error_rounded
                        : Icons.warning_amber_rounded,
                    color: m.isOutOfStock
                        ? BrisketColors.danger
                        : BrisketColors.warning,
                  ),
                  title: Text(
                    m.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'المتوفر: ${m.currentQty} ${m.unit} (الحد الأدنى: ${m.minThreshold} ${m.unit})',
                    style: const TextStyle(
                      color: BrisketColors.stoneText,
                      fontSize: 12,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await p.createPurchaseOrder(
                        materialId: m.id,
                        quantity: m.suggestedReorderQty,
                        unitCostLyd: m.unitCostLyd,
                        supplierName: m.defaultSupplier,
                        notes: 'طلب شراء تلقائي بسبب انخفاض المخزون',
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'تم إنشاء واعتماد طلب شراء لـ ${m.name} (${m.suggestedReorderQty} ${m.unit})',
                          ),
                        ),
                      );
                    },
                    child: const Text(
                      'طلب شراء',
                      style: TextStyle(
                        color: BrisketColors.emberLight,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel,
            style: const TextStyle(
              color: BrisketColors.emberLight,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: BrisketColors.stoneText,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
