import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/branch.dart';
import '../models/staff_member.dart';
import '../services/pdf_report_service.dart';
import '../state/brisket_provider.dart';
import '../widgets/status_badge.dart';

class AttendancePayrollScreen extends StatefulWidget {
  const AttendancePayrollScreen({super.key});

  @override
  State<AttendancePayrollScreen> createState() =>
      _AttendancePayrollScreenState();
}

class _AttendancePayrollScreenState extends State<AttendancePayrollScreen> {
  int _section = 0; // 0 = الرواتب والفريق, 1 = سجل الحضور والانصراف

  Future<void> _openEditPayrollSheet(StaffMember member) async {
    final baseCtrl = TextEditingController(text: '${member.baseSalaryLyd}');
    final rateCtrl =
        TextEditingController(text: '${member.overtimeHourlyRateLyd}');
    final otCtrl = TextEditingController(text: '${member.overtimeHours}');
    final dedCtrl = TextEditingController(text: '${member.deductionsLyd}');
    final advCtrl = TextEditingController(text: '${member.advancesLyd}');
    ShiftType shift = member.shiftType;
    Branch branch = member.branch;
    bool paid = member.payrollPaidThisMonth;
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
          final base = double.tryParse(baseCtrl.text) ?? 0;
          final rate = double.tryParse(rateCtrl.text) ?? 0;
          final ot = double.tryParse(otCtrl.text) ?? 0;
          final ded = double.tryParse(dedCtrl.text) ?? 0;
          final adv = double.tryParse(advCtrl.text) ?? 0;
          final net = (base + (ot * rate) - ded - adv).clamp(0, 999999).toDouble();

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
                  Text(
                    'الراتب والوردية — ${member.name}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (error != null) ...[
                    Text(error!,
                        style: const TextStyle(
                            color: BrisketColors.danger, fontSize: 12.5)),
                    const SizedBox(height: 8),
                  ],
                  DropdownButtonFormField<Branch>(
                    initialValue: branch,
                    decoration: const InputDecoration(labelText: 'الفرع'),
                    dropdownColor: BrisketColors.charcoalElevated,
                    items: Branch.values
                        .map(
                          (b) => DropdownMenuItem(
                            value: b,
                            child: Text(b.labelAr),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => branch = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<ShiftType>(
                    initialValue: shift,
                    decoration: const InputDecoration(labelText: 'الوردية'),
                    dropdownColor: BrisketColors.charcoalElevated,
                    items: ShiftType.values
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.labelAr),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => shift = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: baseCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'الراتب الأساسي (د.ل)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: rateCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'أجر الساعة الإضافية (د.ل)',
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
                          controller: otCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'الساعات الإضافية',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: dedCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setSheetState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'الخصومات (د.ل)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: advCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setSheetState(() {}),
                    decoration: const InputDecoration(labelText: 'السلف المالية (د.ل)'),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: paid,
                    activeThumbColor: BrisketColors.success,
                    title: const Text(
                      'تم صرف راتب هذا الشهر',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    onChanged: (v) => setSheetState(() => paid = v),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BrisketColors.charcoalBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: BrisketColors.charcoalBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'صافي الراتب المستحق:',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          formatLyd(net),
                          style: const TextStyle(
                            color: BrisketColors.emberLight,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final err = await context
                          .read<BrisketProvider>()
                          .updateStaffPayroll(
                            staffId: member.id,
                            baseSalaryLyd: base,
                            overtimeHourlyRateLyd: rate,
                            overtimeHours: ot,
                            deductionsLyd: ded,
                            advancesLyd: adv,
                            shiftType: shift,
                            payrollPaidThisMonth: paid,
                            branch: branch,
                          );
                      if (!ctx.mounted) return;
                      if (err != null) {
                        setSheetState(() => error = err);
                      } else {
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('تم تحديث راتب ${member.name} بنجاح'),
                          ),
                        );
                      }
                    },
                    child: const Text('حفظ التعديلات'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openAddStaffSheet() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final salaryCtrl = TextEditingController(text: '1600');
    StaffRole role = StaffRole.waiter;
    ShiftType shift = ShiftType.evening;
    Branch branch = context.read<BrisketProvider>().activeBranch;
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
                const Text(
                  'إضافة موظف جديد لفريق Brisket',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (error != null) ...[
                  Text(error!,
                      style: const TextStyle(
                          color: BrisketColors.danger, fontSize: 12.5)),
                  const SizedBox(height: 8),
                ],
                DropdownButtonFormField<Branch>(
                  initialValue: branch,
                  decoration: const InputDecoration(labelText: 'الفرع'),
                  dropdownColor: BrisketColors.charcoalElevated,
                  items: Branch.values
                      .map(
                        (b) => DropdownMenuItem(
                          value: b,
                          child: Text(b.labelAr),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => branch = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم الكامل'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<StaffRole>(
                        initialValue: role,
                        decoration:
                            const InputDecoration(labelText: 'الدور الوظيفي'),
                        dropdownColor: BrisketColors.charcoalElevated,
                        items: StaffRole.values
                            .map(
                              (r) => DropdownMenuItem(
                                value: r,
                                child: Text(r.labelAr),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => role = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<ShiftType>(
                        initialValue: shift,
                        decoration: const InputDecoration(labelText: 'الوردية'),
                        dropdownColor: BrisketColors.charcoalElevated,
                        items: ShiftType.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.labelAr),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSheetState(() => shift = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: pinCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        decoration: const InputDecoration(
                          labelText: 'رمز PIN (4 أرقام)',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: salaryCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'الراتب الأساسي (د.ل)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني (لحساب Firebase)',
                    hintText: 'staff@brisket.ly',
                  ),
                ),
                if (context.read<BrisketProvider>().isCloudMode) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    decoration: const InputDecoration(
                      labelText: 'كلمة مرور الدخول (6 أحرف على الأقل)',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final err = await context
                        .read<BrisketProvider>()
                        .addStaffMember(
                          name: nameCtrl.text,
                          email: emailCtrl.text,
                          phone: phoneCtrl.text,
                          role: role,
                          pin: pinCtrl.text,
                          shiftType: shift,
                          baseSalaryLyd:
                              double.tryParse(salaryCtrl.text) ?? 0,
                          password: passCtrl.text,
                          branch: branch,
                        );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      setSheetState(() => error = err);
                    } else {
                      Navigator.pop(ctx);
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('تمت إضافة الموظف الجديد بنجاح'),
                        ),
                      );
                    }
                  },
                  child: const Text('إضافة الموظف'),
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
    final me = p.currentStaff!;
    final visibleStaff = p.isManager ? p.staff : [me];
    final visibleAttendance = p.isManager
        ? p.attendance
        : p.allAttendance.where((a) => a.staffId == me.id).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: p.isManager && _section == 0
          ? FloatingActionButton.extended(
              backgroundColor: BrisketColors.ember,
              foregroundColor: Colors.white,
              onPressed: _openAddStaffSheet,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('موظف جديد'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 86),
        children: [
          // بطاقة حضور الموظف الحالي
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ورديتك الحالية (${me.shiftType.labelAr})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          me.onShift && me.shiftStartedAt != null
                              ? 'بدأت الساعة ${formatTimeHm(me.shiftStartedAt!)} · ${formatDurationHours(DateTime.now().difference(me.shiftStartedAt!))}'
                              : 'لم تقم بتسجيل الدخول للوردية بعد',
                          style: const TextStyle(
                            color: BrisketColors.stoneText,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: me.onShift
                          ? BrisketColors.danger
                          : BrisketColors.success,
                    ),
                    onPressed: () => p.toggleClockShift(me.id),
                    icon: Icon(
                      me.onShift ? Icons.logout_rounded : Icons.login_rounded,
                      size: 16,
                    ),
                    label: Text(me.onShift ? 'تسجيل انصراف' : 'تسجيل حضور'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // التبديل بين الرواتب وسجل الحضور
          SegmentedButton<int>(
            segments: [
              ButtonSegment(
                value: 0,
                icon: const Icon(Icons.payments_outlined, size: 17),
                label: Text(p.isManager ? 'الرواتب والفريق' : 'كشف راتبي'),
              ),
              const ButtonSegment(
                value: 1,
                icon: Icon(Icons.history_rounded, size: 17),
                label: Text('سجل الحضور والانصراف'),
              ),
            ],
            selected: {_section},
            onSelectionChanged: (s) => setState(() => _section = s.first),
          ),

          const SizedBox(height: 14),

          if (_section == 0) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.isManager
                                  ? 'إجمالي صافي رواتب الفريق'
                                  : 'صافي راتبك المستحق',
                              style: const TextStyle(
                                color: BrisketColors.stoneText,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatLyd(
                                p.isManager
                                    ? p.totalMonthlyPayrollLyd
                                    : me.netSalaryLyd,
                              ),
                              style: const TextStyle(
                                color: BrisketColors.emberLight,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final bytes =
                              await PdfReportService.buildPayrollReportPdf(
                            visibleStaff,
                            branchLabel: p.activeBranch.labelAr,
                          );
                          await PdfReportService.sharePdf(
                            bytes,
                            filename: 'brisket_payroll_report.pdf',
                          );
                        },
                        icon: const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 18,
                          color: BrisketColors.emberLight,
                        ),
                        label: const Text('تصدير PDF'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ...visibleStaff.map(
              (s) => Padding(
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    '${s.role.labelAr} · وردية ${s.shiftType.labelAr}',
                                    style: const TextStyle(
                                      color: BrisketColors.stoneText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(
                              label: s.payrollPaidThisMonth
                                  ? 'تم الصرف'
                                  : 'مستحق',
                              color: s.payrollPaidThisMonth
                                  ? BrisketColors.success
                                  : BrisketColors.emberLight,
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        _PayrollRow('الراتب الأساسي', formatLyd(s.baseSalaryLyd)),
                        _PayrollRow(
                          'إضافي (${s.overtimeHours} س × ${formatLyd(s.overtimeHourlyRateLyd)})',
                          '+ ${formatLyd(s.overtimePayLyd)}',
                          valueColor: BrisketColors.success,
                        ),
                        _PayrollRow(
                          'الخصومات',
                          '- ${formatLyd(s.deductionsLyd)}',
                          valueColor: s.deductionsLyd > 0
                              ? BrisketColors.danger
                              : BrisketColors.stoneText,
                        ),
                        _PayrollRow(
                          'السلف المالية',
                          '- ${formatLyd(s.advancesLyd)}',
                          valueColor: s.advancesLyd > 0
                              ? BrisketColors.warning
                              : BrisketColors.stoneText,
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'صافي الراتب المستحق',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              formatLyd(s.netSalaryLyd),
                              style: const TextStyle(
                                color: BrisketColors.emberLight,
                                fontWeight: FontWeight.w900,
                                fontSize: 16.5,
                              ),
                            ),
                          ],
                        ),
                        if (p.isManager) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _openEditPayrollSheet(s),
                                  icon: const Icon(Icons.edit_note_rounded,
                                      size: 18),
                                  label: const Text('تعديل الراتب / الإضافي / السلف'),
                                ),
                              ),
                              if (s.id != me.id) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: 'حذف الموظف',
                                  onPressed: () => p.deleteStaffMember(s.id),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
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
                ),
              ),
            ),
          ] else ...[
            if (visibleAttendance.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'لا توجد سجلات حضور بعد.',
                    style: TextStyle(color: BrisketColors.stoneText),
                  ),
                ),
              )
            else
              ...visibleAttendance.map(
                (rec) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        rec.isOpen
                            ? Icons.radio_button_checked_rounded
                            : Icons.check_circle_outline_rounded,
                        color: rec.isOpen
                            ? BrisketColors.success
                            : BrisketColors.stoneText,
                      ),
                      title: Text(
                        '${rec.staffName} · ${rec.roleLabel}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      subtitle: Text(
                        '${formatDateYmd(rec.clockIn)} · دخول ${formatTimeHm(rec.clockIn)}${rec.clockOut != null ? ' — خروج ${formatTimeHm(rec.clockOut!)}' : ' (نشط الآن)'}',
                        style: const TextStyle(
                          color: BrisketColors.stoneText,
                          fontSize: 12,
                        ),
                      ),
                      trailing: StatusBadge(
                        label: formatDurationHours(rec.duration),
                        color: rec.isOpen
                            ? BrisketColors.success
                            : BrisketColors.info,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _PayrollRow extends StatelessWidget {
  const _PayrollRow(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: BrisketColors.stoneText,
              fontSize: 12.5,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? BrisketColors.creamText,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
