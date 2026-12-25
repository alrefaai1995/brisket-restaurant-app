import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/utils/formatters.dart';
import '../models/branch.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/staff_member.dart';

/// خدمة إنشاء وطباعة ومشاركة الإيصالات الحرارية (80mm / 58mm) وتقارير PDF بالعربية.
class PdfReportService {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<pw.ThemeData> _arabicTheme() async {
    _regularFont ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
    );
    _boldFont ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'),
    );
    return pw.ThemeData.withFont(
      base: _regularFont!,
      bold: _boldFont!,
    );
  }

  /// إنشاء إيصال فاتورة حراري (80mm أو 58mm) جاهز لطابعات Bluetooth / نظام الطباعة.
  static Future<Uint8List> buildThermalReceiptPdf(
    GrillOrder order, {
    bool is80mm = true,
  }) async {
    final theme = await _arabicTheme();
    final doc = pw.Document(theme: theme);
    final pageFormat = is80mm ? PdfPageFormat.roll80 : PdfPageFormat.roll57;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        build: (context) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  'BRISKET',
                  style: pw.TextStyle(
                    fontSize: is80mm ? 18 : 15,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'مطعم ومشواة بريسكت — ${order.branch.labelAr}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              _receiptMetaRow('رقم الطلب', order.orderNumber),
              _receiptMetaRow('الطاولة', order.tableCode),
              _receiptMetaRow('الموظف', order.waiterName),
              _receiptMetaRow(
                'التاريخ',
                '${formatDateYmd(order.createdAt)} ${formatTimeHm(order.createdAt)}',
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),
              ...order.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 5),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          '${item.quantity}× ${item.dishName}',
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                      ),
                      pw.SizedBox(width: 6),
                      pw.Text(
                        formatLyd(item.lineTotal),
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (order.kitchenNotes.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  'ملاحظة: ${order.kitchenNotes}',
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ],
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'الإجمالي المستحق',
                    style: pw.TextStyle(
                      fontSize: 11.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    formatLyd(order.totalLyd),
                    style: pw.TextStyle(
                      fontSize: 12.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  'شكراً لزيارتكم — بالعافية',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return doc.save();
  }

  /// تصدير تقرير كشف الرواتب الشهري PDF بالعربية (A4).
  static Future<Uint8List> buildPayrollReportPdf(
    List<StaffMember> staff, {
    required String branchLabel,
  }) async {
    final theme = await _arabicTheme();
    final doc = pw.Document(theme: theme);
    final now = DateTime.now();
    final totalNet = staff.fold<double>(0, (s, m) => s + m.netSalaryLyd);
    final totalBase = staff.fold<double>(0, (s, m) => s + m.baseSalaryLyd);
    final totalOvertime = staff.fold<double>(0, (s, m) => s + m.overtimePayLyd);
    final totalDed =
        staff.fold<double>(0, (s, m) => s + m.deductionsLyd + m.advancesLyd);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _reportHeader(
                  title: 'كشف الرواتب الشهري — Brisket $branchLabel',
                  subtitle: 'تاريخ الإصدار: ${formatDateYmd(now)}',
                ),
                pw.SizedBox(height: 14),
                pw.Row(
                  children: [
                    _summaryBox('عدد الموظفين', '${staff.length}'),
                    pw.SizedBox(width: 8),
                    _summaryBox('الرواتب الأساسية', formatLyd(totalBase)),
                    pw.SizedBox(width: 8),
                    _summaryBox('الإضافي', formatLyd(totalOvertime)),
                    pw.SizedBox(width: 8),
                    _summaryBox('الصافي الإجمالي', formatLyd(totalNet)),
                  ],
                ),
                pw.SizedBox(height: 14),
                pw.TableHelper.fromTextArray(
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF1C1917),
                  ),
                  headerStyle: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8.5),
                  cellAlignment: pw.Alignment.centerRight,
                  headers: const [
                    'الحالة',
                    'صافي الراتب',
                    'خصم وسلف',
                    'إضافي',
                    'الأساسي',
                    'الوردية',
                    'الدور',
                    'الموظف',
                  ],
                  data: staff
                      .map(
                        (s) => [
                          s.payrollPaidThisMonth ? 'تم الصرف' : 'مستحق',
                          formatLyd(s.netSalaryLyd),
                          formatLyd(s.deductionsLyd + s.advancesLyd),
                          formatLyd(s.overtimePayLyd),
                          formatLyd(s.baseSalaryLyd),
                          s.shiftType.labelAr,
                          s.role.labelAr,
                          s.name,
                        ],
                      )
                      .toList(),
                ),
                pw.SizedBox(height: 12),
                pw.Align(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Text(
                    'إجمالي الخصومات والسلف: ${formatLyd(totalDed)}  |  إجمالي صافي الصرف: ${formatLyd(totalNet)}',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// تصدير تقرير المشتريات والمواد الناقصة في المخزون PDF بالعربية (A4).
  static Future<Uint8List> buildPurchasingReportPdf({
    required List<PurchaseOrder> purchaseOrders,
    required List<RawMaterial> lowStockMaterials,
    required String branchLabel,
  }) async {
    final theme = await _arabicTheme();
    final doc = pw.Document(theme: theme);
    final now = DateTime.now();
    final receivedTotal = purchaseOrders
        .where((p) => p.status == PurchaseOrderStatus.received)
        .fold<double>(0, (s, p) => s + p.totalCostLyd);
    final pendingCount = purchaseOrders
        .where((p) => p.status == PurchaseOrderStatus.pendingApproval)
        .length;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                _reportHeader(
                  title: 'تقرير المشتريات والمخزون — Brisket $branchLabel',
                  subtitle: 'تاريخ التقرير: ${formatDateYmd(now)}',
                ),
                pw.SizedBox(height: 14),
                pw.Row(
                  children: [
                    _summaryBox('إجمالي الطلبات', '${purchaseOrders.length}'),
                    pw.SizedBox(width: 8),
                    _summaryBox('بانتظار الموافقة', '$pendingCount'),
                    pw.SizedBox(width: 8),
                    _summaryBox('نواقص المخزون', '${lowStockMaterials.length}'),
                    pw.SizedBox(width: 8),
                    _summaryBox('المستلم فعلياً', formatLyd(receivedTotal)),
                  ],
                ),
                pw.SizedBox(height: 14),
                pw.Text(
                  'سجل طلبات الشراء',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.TableHelper.fromTextArray(
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF1C1917),
                  ),
                  headerStyle: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8.5),
                  cellAlignment: pw.Alignment.centerRight,
                  headers: const [
                    'الحالة',
                    'الإجمالي',
                    'الكمية',
                    'المورّد',
                    'المادة الخام',
                    'رقم الطلب',
                  ],
                  data: purchaseOrders
                      .map(
                        (po) => [
                          po.status.labelAr,
                          formatLyd(po.totalCostLyd),
                          '${po.quantity} ${po.unit}',
                          po.supplierName,
                          po.materialName,
                          po.poNumber,
                        ],
                      )
                      .toList(),
                ),
                if (lowStockMaterials.isNotEmpty) ...[
                  pw.SizedBox(height: 16),
                  pw.Text(
                    'تنبيهات المواد الخام الناقصة حالياً',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.TableHelper.fromTextArray(
                    headerDecoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFD95B16),
                    ),
                    headerStyle: pw.TextStyle(
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 9,
                    ),
                    cellStyle: const pw.TextStyle(fontSize: 8.5),
                    cellAlignment: pw.Alignment.centerRight,
                    headers: const [
                      'المورّد الافتراضي',
                      'المقترح للشراء',
                      'الحد الأدنى',
                      'الرصيد الحالي',
                      'المادة الخام',
                    ],
                    data: lowStockMaterials
                        .map(
                          (m) => [
                            m.defaultSupplier,
                            '${m.suggestedReorderQty} ${m.unit}',
                            '${m.minThreshold} ${m.unit}',
                            '${m.currentQty} ${m.unit}',
                            m.name,
                          ],
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// فتح نافذة الطباعة (تدعم طابعات Bluetooth و Wi-Fi وحفظ PDF على أندرويد و iOS).
  static Future<void> printPdf(Uint8List bytes, {required String jobName}) async {
    await Printing.layoutPdf(
      name: jobName,
      onLayout: (_) async => bytes,
    );
  }

  /// مشاركة ملف PDF عبر واتساب أو البريد أو حفظه مباشرة على الهاتف.
  static Future<void> sharePdf(Uint8List bytes, {required String filename}) async {
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  static pw.Widget _receiptMetaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.Widget _reportHeader({
    required String title,
    required String subtitle,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFF1C1917),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                subtitle,
                style: const pw.TextStyle(
                  color: PdfColor.fromInt(0xFFD6CEC4),
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
          pw.Text(
            'BRISKET',
            style: pw.TextStyle(
              color: const PdfColor.fromInt(0xFFEB7330),
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _summaryBox(String title, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title,
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
