import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/grill_order.dart';
import '../services/pdf_report_service.dart';
import '../state/brisket_provider.dart';
import '../widgets/status_badge.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key, this.readOnlyForWaiter = false});

  final bool readOnlyForWaiter;

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  String _filter = 'active';
  String _search = '';

  Color _statusColor(GrillOrderStatus s) => switch (s) {
        GrillOrderStatus.pending => BrisketColors.warning,
        GrillOrderStatus.grilling => BrisketColors.emberLight,
        GrillOrderStatus.ready => BrisketColors.success,
        GrillOrderStatus.served => BrisketColors.stoneText,
        GrillOrderStatus.cancelled => BrisketColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BrisketProvider>();
    final q = _search.trim().toLowerCase();

    final list = p.orders.where((o) {
      if (_filter == 'active' && !o.status.isActive) return false;
      if (_filter == 'pending' && o.status != GrillOrderStatus.pending) return false;
      if (_filter == 'grilling' && o.status != GrillOrderStatus.grilling) return false;
      if (_filter == 'ready' && o.status != GrillOrderStatus.ready) return false;
      if (_filter == 'history' && o.status.isActive) return false;
      if (q.isEmpty) return true;
      return o.orderNumber.toLowerCase().contains(q) ||
          o.tableCode.toLowerCase().contains(q) ||
          o.waiterName.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              hintText: 'ابحث برقم الطلب أو رقم الطاولة...',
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
              for (final entry in const [
                ('active', 'النشطة'),
                ('pending', 'بانتظار الشيف'),
                ('grilling', 'على الفحم'),
                ('ready', 'جاهز للتقديم'),
                ('history', 'السجل'),
              ]) ...[
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _filter == entry.$1,
                  onSelected: (_) => setState(() => _filter = entry.$1),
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
                    'لا توجد تذاكر مطبخ في هذا القسم حالياً.',
                    style: TextStyle(color: BrisketColors.stoneText),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final ord = list[index];
                    final elapsedMins =
                        DateTime.now().difference(ord.createdAt).inMinutes;
                    final urgent = ord.status.isActive && elapsedMins >= 15;

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${ord.orderNumber} · طاولة ${ord.tableCode}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const Spacer(),
                                StatusBadge(
                                  label: formatElapsedArabic(ord.createdAt),
                                  color: urgent
                                      ? BrisketColors.danger
                                      : BrisketColors.stoneText,
                                  icon: Icons.timer_outlined,
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'طباعة إيصال الطلب',
                                  onPressed: () async {
                                    final bytes = await PdfReportService
                                        .buildThermalReceiptPdf(ord);
                                    await PdfReportService.printPdf(
                                      bytes,
                                      jobName: 'Brisket_${ord.orderNumber}',
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.print_rounded,
                                    size: 19,
                                    color: BrisketColors.stoneText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                StatusBadge(
                                  label: ord.status.labelAr,
                                  color: _statusColor(ord.status),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'الويتر: ${ord.waiterName}',
                                  style: const TextStyle(
                                    color: BrisketColors.stoneText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            ...ord.items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: BrisketColors.emberSoft,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${item.quantity}×',
                                        style: const TextStyle(
                                          color: BrisketColors.emberLight,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item.dishName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (ord.kitchenNotes.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: BrisketColors.warning
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'ملاحظة الشيف: ${ord.kitchenNotes}',
                                  style: const TextStyle(
                                    color: BrisketColors.warning,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                            if (ord.status.isActive) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (!widget.readOnlyForWaiter &&
                                      ord.status == GrillOrderStatus.pending)
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => p.updateOrderStatus(
                                          ord.id,
                                          GrillOrderStatus.grilling,
                                        ),
                                        icon: const Icon(
                                          Icons.local_fire_department_rounded,
                                          size: 17,
                                        ),
                                        label: const Text('بدء الشواء على الفحم'),
                                      ),
                                    ),
                                  if (!widget.readOnlyForWaiter &&
                                      ord.status == GrillOrderStatus.grilling)
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => p.updateOrderStatus(
                                          ord.id,
                                          GrillOrderStatus.ready,
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: BrisketColors.success,
                                        ),
                                        icon: const Icon(
                                          Icons.check_circle_rounded,
                                          size: 17,
                                        ),
                                        label: const Text('جاهز للتقديم'),
                                      ),
                                    ),
                                  if (ord.status == GrillOrderStatus.ready)
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => p.updateOrderStatus(
                                          ord.id,
                                          GrillOrderStatus.served,
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: BrisketColors.info,
                                        ),
                                        icon: const Icon(
                                          Icons.room_service_rounded,
                                          size: 17,
                                        ),
                                        label: const Text('تم التقديم للعميل'),
                                      ),
                                    ),
                                  if (!widget.readOnlyForWaiter) ...[
                                    const SizedBox(width: 8),
                                    IconButton(
                                      tooltip: 'إلغاء الطلب',
                                      onPressed: () => p.updateOrderStatus(
                                        ord.id,
                                        GrillOrderStatus.cancelled,
                                      ),
                                      icon: const Icon(
                                        Icons.cancel_outlined,
                                        color: BrisketColors.danger,
                                      ),
                                    ),
                                  ],
                                ],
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
    );
  }
}
