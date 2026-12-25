import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/branch.dart';
import '../models/staff_member.dart';
import '../state/brisket_provider.dart';
import '../widgets/brisket_brand_mark.dart';
import 'attendance_payroll_screen.dart';
import 'inventory_screen.dart';
import 'kitchen_screen.dart';
import 'manager_overview_screen.dart';
import 'menu_management_screen.dart';
import 'purchasing_screen.dart';
import 'tables_screen.dart';

class _NavDestinationItem {
  const _NavDestinationItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.screen,
    this.badgeCount = 0,
  });

  final String id;
  final String label;
  final IconData icon;
  final Widget screen;
  final int badgeCount;
}

/// الغلاف الرئيسي للتطبيق — يخصّص الشاشات المتاحة تلقائياً حسب دور الموظف.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  List<_NavDestinationItem> _buildTabsForRole(
    StaffRole role,
    BrisketProvider p,
  ) {
    final activeOrders = p.activeKitchenOrders.length;
    final lowStock = p.lowStockMaterials.length;
    final pendingPos = p.pendingApprovalPOs.length;

    switch (role) {
      case StaffRole.manager:
        return [
          _NavDestinationItem(
            id: 'overview',
            label: 'الملخص',
            icon: Icons.dashboard_rounded,
            screen: ManagerOverviewScreen(
              onJumpToTab: _jumpToId,
            ),
          ),
          _NavDestinationItem(
            id: 'tables',
            label: 'الصالة',
            icon: Icons.table_restaurant_rounded,
            screen: const TablesScreen(),
            badgeCount: p.occupiedTablesCount,
          ),
          _NavDestinationItem(
            id: 'kitchen',
            label: 'المطبخ',
            icon: Icons.local_fire_department_rounded,
            screen: const KitchenScreen(),
            badgeCount: activeOrders,
          ),
          _NavDestinationItem(
            id: 'inventory',
            label: 'المخزون',
            icon: Icons.inventory_2_rounded,
            screen: const InventoryScreen(),
            badgeCount: lowStock,
          ),
          _NavDestinationItem(
            id: 'purchasing',
            label: 'المشتريات',
            icon: Icons.shopping_cart_checkout_rounded,
            screen: const PurchasingScreen(),
            badgeCount: pendingPos,
          ),
          const _NavDestinationItem(
            id: 'payroll',
            label: 'الرواتب',
            icon: Icons.badge_rounded,
            screen: AttendancePayrollScreen(),
          ),
        ];

      case StaffRole.waiter:
        return [
          _NavDestinationItem(
            id: 'tables',
            label: 'الطاولات والطلبات',
            icon: Icons.table_restaurant_rounded,
            screen: const TablesScreen(),
            badgeCount: p.occupiedTablesCount,
          ),
          _NavDestinationItem(
            id: 'kitchen',
            label: 'حالة المطبخ',
            icon: Icons.local_fire_department_rounded,
            screen: const KitchenScreen(readOnlyForWaiter: true),
            badgeCount: activeOrders,
          ),
          const _NavDestinationItem(
            id: 'payroll',
            label: 'ورديتي وحضوري',
            icon: Icons.access_time_filled_rounded,
            screen: AttendancePayrollScreen(),
          ),
        ];

      case StaffRole.kitchen:
        return [
          _NavDestinationItem(
            id: 'kitchen',
            label: 'شاشة المطبخ',
            icon: Icons.local_fire_department_rounded,
            screen: const KitchenScreen(),
            badgeCount: activeOrders,
          ),
          _NavDestinationItem(
            id: 'inventory',
            label: 'المواد الخام',
            icon: Icons.inventory_2_rounded,
            screen: const InventoryScreen(),
            badgeCount: lowStock,
          ),
          const _NavDestinationItem(
            id: 'payroll',
            label: 'ورديتي وحضوري',
            icon: Icons.access_time_filled_rounded,
            screen: AttendancePayrollScreen(),
          ),
        ];

      case StaffRole.procurement:
        return [
          _NavDestinationItem(
            id: 'purchasing',
            label: 'المشتريات',
            icon: Icons.shopping_cart_checkout_rounded,
            screen: const PurchasingScreen(),
            badgeCount: pendingPos,
          ),
          _NavDestinationItem(
            id: 'inventory',
            label: 'المخزون والنواقص',
            icon: Icons.inventory_2_rounded,
            screen: const InventoryScreen(),
            badgeCount: lowStock,
          ),
          const _NavDestinationItem(
            id: 'payroll',
            label: 'ورديتي وحضوري',
            icon: Icons.access_time_filled_rounded,
            screen: AttendancePayrollScreen(),
          ),
        ];
    }
  }

  void _jumpToId(String id) {
    final provider = context.read<BrisketProvider>();
    final staff = provider.currentStaff;
    if (staff == null) return;
    final tabs = _buildTabsForRole(staff.role, provider);
    final idx = tabs.indexWhere((t) => t.id == id);
    if (idx != -1) {
      setState(() => _index = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BrisketProvider>();
    final staff = provider.currentStaff!;
    final tabs = _buildTabsForRole(staff.role, provider);
    final safeIndex = _index.clamp(0, tabs.length - 1);
    final activeTab = tabs[safeIndex];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const BrisketBrandMark(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activeTab.label,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${staff.name} · ${provider.activeBranch.labelAr}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: BrisketColors.stoneText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // زر سريع لتسجيل الحضور/الانصراف من الشريط العلوي
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () async {
                await provider.toggleClockShift(staff.id);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      staff.onShift
                          ? 'تم تسجيل انصرافك من الوردية'
                          : 'تم تسجيل حضورك وبدء الوردية',
                    ),
                  ),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (staff.onShift
                          ? BrisketColors.success
                          : BrisketColors.mutedText)
                      .withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: staff.onShift
                          ? BrisketColors.success
                          : BrisketColors.mutedText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      staff.onShift ? 'في الوردية' : 'خارج الوردية',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: staff.onShift
                            ? BrisketColors.success
                            : BrisketColors.stoneText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) async {
              if (value == 'menu') {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MenuManagementScreen(),
                  ),
                );
              } else if (value == 'logout') {
                await provider.logout();
              } else if (value == 'reset') {
                await provider.resetDemoData();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تمت استعادة البيانات التجريبية لمطعم Brisket'),
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              if (staff.role == StaffRole.manager ||
                  staff.role == StaffRole.kitchen)
                const PopupMenuItem(
                  value: 'menu',
                  child: Row(
                    children: [
                      Icon(Icons.restaurant_menu_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('إدارة قائمة المشويات'),
                    ],
                  ),
                ),
              if (provider.isManager && !provider.isCloudMode)
                const PopupMenuItem(
                  value: 'reset',
                  child: Row(
                    children: [
                      Icon(Icons.restart_alt_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('إعادة البيانات التجريبية'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded,
                        size: 18, color: BrisketColors.danger),
                    SizedBox(width: 8),
                    Text('تبديل الموظف / خروج'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (provider.cloudNotice != CloudNotice.none) const _CloudBanner(),
          if (provider.isManager) const _BranchSwitcher(),
          Expanded(
            // مفتاح الفرع يصفّر عوامل التصفية وأي حالة محلية عند تبديل الفرع
            child: KeyedSubtree(
              key: ValueKey(provider.activeBranch),
              child: activeTab.screen,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => setState(() => _index = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: tabs
            .map(
              (tab) => NavigationDestination(
                icon: Badge(
                  isLabelVisible: tab.badgeCount > 0,
                  label: Text('${tab.badgeCount}'),
                  backgroundColor: BrisketColors.ember,
                  child: Icon(tab.icon),
                ),
                label: tab.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

/// تبديل المدير بين الفروع، مع عدد طلبات الشراء المنتظرة في كل فرع.
class _BranchSwitcher extends StatelessWidget {
  const _BranchSwitcher();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BrisketProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<Branch>(
          showSelectedIcon: false,
          segments: Branch.values.map((branch) {
            final pending = provider.pendingApprovalCountFor(branch);
            return ButtonSegment(
              value: branch,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(branch.labelAr),
                  if (pending > 0) ...[
                    const SizedBox(width: 8),
                    Badge(
                      label: Text('$pending'),
                      backgroundColor: BrisketColors.danger,
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
          selected: {provider.activeBranch},
          onSelectionChanged: (value) =>
              provider.setActiveBranch(value.first),
        ),
      ),
    );
  }
}

class _CloudBanner extends StatelessWidget {
  const _CloudBanner();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BrisketProvider>();
    final (text, action, onPressed) = switch (provider.cloudNotice) {
      CloudNotice.none => ('', null, null),
      CloudNotice.pending => (
          'لا يوجد اتصال. سيُحفظ آخر تعديل عند عودة الإنترنت، فلا تغلق التطبيق.',
          null,
          null,
        ),
      CloudNotice.rejected => (
          'رفض الخادم آخر تعديل ولم يُحفظ. راجع البيانات المعروضة.',
          'حسناً',
          provider.dismissCloudNotice,
        ),
      CloudNotice.disconnected => (
          'توقف التحديث الفوري. قد لا تكون البيانات المعروضة محدّثة.',
          'إعادة الاتصال',
          provider.reconnect,
        ),
    };
    return Container(
      width: double.infinity,
      color: BrisketColors.charcoalElevated,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: BrisketColors.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5))),
          if (action != null)
            TextButton(onPressed: onPressed, child: Text(action)),
        ],
      ),
    );
  }
}
