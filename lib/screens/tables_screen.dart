import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/grill_order.dart';
import '../models/restaurant_table.dart';
import '../services/pdf_report_service.dart';
import '../state/brisket_provider.dart';
import '../widgets/status_badge.dart';

class TablesScreen extends StatefulWidget {
  const TablesScreen({super.key});

  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {
  TableZone? _selectedZone;

  Color _statusColor(TableStatus s) => switch (s) {
        TableStatus.available => BrisketColors.success,
        TableStatus.occupied => BrisketColors.danger,
        TableStatus.reserved => BrisketColors.info,
        TableStatus.cleaning => BrisketColors.warning,
      };

  Future<void> _openReservationSheet(RestaurantTable table) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '20:30');
    int guests = table.seats;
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'حجز الطاولة ${table.code} (${table.zone.labelAr})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (error != null) ...[
                Text(error!, style: const TextStyle(color: BrisketColors.danger, fontSize: 12.5)),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم صاحب الحجز',
                  hintText: 'مثال: د. سالم الترهوني',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'رقم الهاتف',
                        hintText: '091-555-0000',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: timeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'وقت الحجز',
                        hintText: '20:30',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('عدد الضيوف', style: TextStyle(fontWeight: FontWeight.w600)),
                  Row(
                    children: [
                      IconButton(
                        onPressed: guests > 1
                            ? () => setSheetState(() => guests--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$guests', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      IconButton(
                        onPressed: guests < table.seats + 2
                            ? () => setSheetState(() => guests++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final err = await context.read<BrisketProvider>().reserveTable(
                        tableId: table.id,
                        guestName: nameCtrl.text,
                        phone: phoneCtrl.text,
                        time: timeCtrl.text,
                        guests: guests,
                      );
                  if (!ctx.mounted) return;
                  if (err != null) {
                    setSheetState(() => error = err);
                  } else {
                    Navigator.pop(ctx);
                    messenger.showSnackBar(
                      SnackBar(content: Text('تم حجز الطاولة ${table.code} بنجاح')),
                    );
                  }
                },
                child: const Text('تأكيد الحجز'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openReceiptOptionsSheet(GrillOrder order) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: BrisketColors.charcoalSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'طباعة فاتورة الطلب ${order.orderNumber} (${formatLyd(order.totalLyd)})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'اختر مقاس الورق الحراري المناسب لطابعة Bluetooth أو شارك الفاتورة كملف PDF.',
              style: TextStyle(color: BrisketColors.stoneText, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                final bytes = await PdfReportService.buildThermalReceiptPdf(
                  order,
                  is80mm: true,
                );
                await PdfReportService.printPdf(
                  bytes,
                  jobName: 'Brisket_${order.orderNumber}_80mm',
                );
              },
              icon: const Icon(Icons.print_rounded, size: 18),
              label: const Text('طباعة إيصال حراري 80mm'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                final bytes = await PdfReportService.buildThermalReceiptPdf(
                  order,
                  is80mm: false,
                );
                await PdfReportService.printPdf(
                  bytes,
                  jobName: 'Brisket_${order.orderNumber}_58mm',
                );
              },
              icon: const Icon(Icons.receipt_long_rounded, size: 18),
              label: const Text('طباعة إيصال حراري صغير 58mm'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                final bytes = await PdfReportService.buildThermalReceiptPdf(
                  order,
                  is80mm: true,
                );
                await PdfReportService.sharePdf(
                  bytes,
                  filename: 'brisket_receipt_${order.orderNumber.replaceAll('#', '')}.pdf',
                );
              },
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('مشاركة الفاتورة PDF'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openNewOrderSheet(RestaurantTable table) async {
    final menuDishes = context.read<BrisketProvider>().menuDishes;
    final Map<String, int> cart = {};
    final notesCtrl = TextEditingController();
    int guests = table.guestCount > 0 ? table.guestCount : table.seats;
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
          final lines = cart.entries
              .where((e) => e.value > 0)
              .map((e) {
                final dish = menuDishes.firstWhere((d) => d.id == e.key);
                return OrderLineItem(
                  dishId: dish.id,
                  dishName: dish.name,
                  unitPriceLyd: dish.priceLyd,
                  quantity: e.value,
                );
              })
              .toList();
          final total = lines.fold<double>(0, (s, l) => s + l.lineTotal);

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            maxChildSize: 0.94,
            minChildSize: 0.55,
            expand: false,
            builder: (ctx, scrollCtrl) => Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'طلب مشويات — طاولة ${table.code}',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      StatusBadge(
                        label: formatLyd(total),
                        color: BrisketColors.emberLight,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (error != null) ...[
                    Text(error!, style: const TextStyle(color: BrisketColors.danger, fontSize: 12.5)),
                    const SizedBox(height: 8),
                  ],
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      itemCount: menuDishes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        final dish = menuDishes[i];
                        final qty = cart[dish.id] ?? 0;
                        return Opacity(
                          opacity: dish.available ? 1 : 0.48,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: BrisketColors.charcoalBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: qty > 0
                                    ? BrisketColors.ember
                                    : BrisketColors.charcoalBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        dish.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        '${dish.category} · ${formatLyd(dish.priceLyd)}${dish.available ? '' : ' · غير متوفر'}',
                                        style: const TextStyle(
                                          color: BrisketColors.stoneText,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: qty > 0
                                          ? () => setSheetState(
                                                () => cart[dish.id] = qty - 1,
                                              )
                                          : null,
                                      icon: const Icon(Icons.remove_circle_outline),
                                    ),
                                    SizedBox(
                                      width: 24,
                                      child: Text(
                                        '$qty',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: dish.available
                                          ? () => setSheetState(() {
                                                error = null;
                                                cart[dish.id] = qty + 1;
                                              })
                                          : null,
                                      icon: const Icon(
                                        Icons.add_circle_rounded,
                                        color: BrisketColors.emberLight,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظات لشيف المشويات',
                      hintText: 'مثال: تسوية متوسطة، بدون بصل، صوص جانبي',
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final err =
                          await context.read<BrisketProvider>().createGrillOrder(
                                tableId: table.id,
                                items: lines,
                                kitchenNotes: notesCtrl.text,
                                guestCount: guests,
                              );
                      if (!ctx.mounted) return;
                      if (err != null) {
                        setSheetState(() => error = err);
                      } else {
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم إرسال طلب طاولة ${table.code} إلى شاشة المطبخ فوراً',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.local_fire_department_rounded, size: 18),
                    label: Text('إرسال للمطبخ (${formatLyd(total)})'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<BrisketProvider>();
    final filtered = p.tables
        .where((t) => _selectedZone == null || t.zone == _selectedZone)
        .toList();

    return Column(
      children: [
        // شريط فلترة المناطق
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              ChoiceChip(
                label: Text('الكل (${p.tables.length})'),
                selected: _selectedZone == null,
                onSelected: (_) => setState(() => _selectedZone = null),
              ),
              const SizedBox(width: 8),
              for (final z in TableZone.values) ...[
                ChoiceChip(
                  label: Text(z.labelAr),
                  selected: _selectedZone == z,
                  onSelected: (_) => setState(() => _selectedZone = z),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),

        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final tb = filtered[index];
              final activeOrder = tb.activeOrderId != null
                  ? p.orders.cast<GrillOrder?>().firstWhere(
                        (o) => o?.id == tb.activeOrderId,
                        orElse: () => null,
                      )
                  : null;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _statusColor(tb.status).withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              tb.code,
                              style: TextStyle(
                                color: _statusColor(tb.status),
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'طاولة ${tb.code} · ${tb.zone.labelAr}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  'السعة: ${tb.seats} مقاعد${tb.occupiedSince != null ? ' · ${formatElapsedArabic(tb.occupiedSince!)}' : ''}',
                                  style: const TextStyle(
                                    color: BrisketColors.stoneText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(
                            label: tb.status.labelAr,
                            color: _statusColor(tb.status),
                          ),
                        ],
                      ),

                      if (activeOrder != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: BrisketColors.charcoalBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: BrisketColors.charcoalBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'طلب ${activeOrder.orderNumber} (${activeOrder.status.labelAr})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              Text(
                                formatLyd(activeOrder.totalLyd),
                                style: const TextStyle(
                                  color: BrisketColors.emberLight,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'طباعة الفاتورة الحرارية',
                                onPressed: () =>
                                    _openReceiptOptionsSheet(activeOrder),
                                icon: const Icon(
                                  Icons.print_rounded,
                                  size: 19,
                                  color: BrisketColors.creamText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (tb.status == TableStatus.reserved &&
                          tb.reservationName != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: BrisketColors.info.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.event_available_rounded,
                                  size: 16, color: BrisketColors.info),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'حجز: ${tb.reservationName} · الساعة ${tb.reservationTime ?? ''} (${tb.guestCount} ضيوف)',
                                  style: const TextStyle(
                                    color: BrisketColors.info,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (tb.status == TableStatus.available) ...[
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _openNewOrderSheet(tb),
                                icon: const Icon(Icons.add_shopping_cart_rounded,
                                    size: 16),
                                label: const Text('فتح طلب مشويات'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => _openReservationSheet(tb),
                              child: const Text('حجز'),
                            ),
                          ] else if (tb.status == TableStatus.occupied) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openNewOrderSheet(tb),
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text('إضافة طلب'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => p.closeTableAndClean(tb.id),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: BrisketColors.success,
                                ),
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: const Text('إغلاق وتنظيف'),
                              ),
                            ),
                          ] else if (tb.status == TableStatus.reserved) ...[
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => p.seatReservedTable(tb.id),
                                icon: const Icon(Icons.people_rounded, size: 16),
                                label: const Text('تسكين الضيوف'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => p.cancelReservation(tb.id),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: BrisketColors.danger,
                              ),
                              child: const Text('إلغاء الحجز'),
                            ),
                          ] else ...[
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => p.markTableClean(tb.id),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: BrisketColors.success,
                                ),
                                icon: const Icon(Icons.cleaning_services_rounded,
                                    size: 16),
                                label: const Text('تم التنظيف — متاحة الآن'),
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
    );
  }
}
