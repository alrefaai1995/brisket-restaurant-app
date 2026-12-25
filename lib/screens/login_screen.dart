import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/branch.dart';
import '../models/staff_member.dart';
import '../state/brisket_provider.dart';
import '../widgets/brisket_brand_mark.dart';
import '../widgets/status_badge.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _useEmailTab = false;
  String _pin = '';
  String? _error;

  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _appendDigit(String digit) async {
    if (_pin.length >= 4) return;
    setState(() {
      _error = null;
      _pin += digit;
    });
    if (_pin.length == 4) {
      final err = await context.read<BrisketProvider>().loginWithPin(_pin);
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _error = err;
          _pin = '';
        });
      }
    }
  }

  Future<void> _submitEmailLogin() async {
    setState(() => _error = null);
    final err = await context.read<BrisketProvider>().loginWithEmailPassword(
      _emailCtrl.text,
      _passCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _error = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BrisketProvider>();
    // رموز PIN للوضع التجريبي فقط؛ السحابة تتطلب حساب Firebase
    final cloud = provider.isCloudMode;
    final useEmail = cloud || _useEmailTab;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BrisketBrandMark(size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'BRISKET',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const Text(
                              'نظام تشغيل موظفي مطعم المشويات',
                              style: TextStyle(
                                color: BrisketColors.stoneText,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(
                        label: provider.isCloudMode
                            ? 'Firebase حي'
                            : 'وضع تجريبي',
                        color: provider.isCloudMode
                            ? BrisketColors.success
                            : BrisketColors.emberLight,
                        icon: provider.isCloudMode
                            ? Icons.cloud_done_rounded
                            : Icons.bolt_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // اختيار طريقة الدخول
                  if (!cloud)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: BrisketColors.charcoalSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: BrisketColors.charcoalBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _TabPill(
                              label: 'دخول سريع (PIN)',
                              icon: Icons.dialpad_rounded,
                              selected: !_useEmailTab,
                              onTap: () => setState(() {
                                _useEmailTab = false;
                                _error = null;
                              }),
                            ),
                          ),
                          Expanded(
                            child: _TabPill(
                              label: 'بريد Firebase',
                              icon: Icons.email_outlined,
                              selected: _useEmailTab,
                              onTap: () => setState(() {
                                _useEmailTab = true;
                                _error = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 16),

                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: BrisketColors.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: BrisketColors.danger.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: BrisketColors.danger,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: BrisketColors.danger,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: useEmail
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    labelText: 'البريد الإلكتروني الوظيفي',
                                    hintText: 'manager@brisket.ly',
                                    prefixIcon: Icon(Icons.mail_outline),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _passCtrl,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText: 'كلمة المرور',
                                    prefixIcon: Icon(Icons.lock_outline),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: provider.isBusy
                                      ? null
                                      : _submitEmailLogin,
                                  child: provider.isBusy
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text('تسجيل الدخول'),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                const Text(
                                  'أدخل رمز PIN المكوّن من 4 أرقام',
                                  style: TextStyle(
                                    color: BrisketColors.stoneText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(4, (i) {
                                    final filled = _pin.length > i;
                                    return AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 140,
                                      ),
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      width: 15,
                                      height: 15,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: filled
                                            ? BrisketColors.ember
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: filled
                                              ? BrisketColors.ember
                                              : BrisketColors.charcoalBorder,
                                          width: 2,
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                                const SizedBox(height: 18),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: GridView.count(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    crossAxisCount: 3,
                                    mainAxisSpacing: 8,
                                    crossAxisSpacing: 8,
                                    childAspectRatio: 2.05,
                                    children: [
                                      for (final d in [
                                        '1',
                                        '2',
                                        '3',
                                        '4',
                                        '5',
                                        '6',
                                        '7',
                                        '8',
                                        '9',
                                      ])
                                        _PinButton(
                                          label: d,
                                          onTap: () => _appendDigit(d),
                                        ),
                                      _PinButton(
                                        label: 'مسح',
                                        subtle: true,
                                        onTap: () => setState(() {
                                          _pin = '';
                                          _error = null;
                                        }),
                                      ),
                                      _PinButton(
                                        label: '0',
                                        onTap: () => _appendDigit('0'),
                                      ),
                                      _PinButton(
                                        icon: Icons.backspace_outlined,
                                        subtle: true,
                                        onTap: () {
                                          if (_pin.isNotEmpty) {
                                            setState(() {
                                              _pin = _pin.substring(
                                                0,
                                                _pin.length - 1,
                                              );
                                            });
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),

                  if (!cloud) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'حسابات تجريبية سريعة حسب الدور الوظيفي (اضغط للدخول)',
                      style: TextStyle(
                        color: BrisketColors.stoneText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...provider.allStaff
                        .take(4)
                        .map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => provider.loginQuick(s.id),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: BrisketColors.charcoalSurface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: BrisketColors.charcoalBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: BrisketColors.emberSoft,
                                      child: Text(
                                        s.name.characters.first,
                                        style: const TextStyle(
                                          color: BrisketColors.emberLight,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                            ),
                                          ),
                                          Text(
                                            '${s.role.labelAr} · ${s.branch.labelAr}',
                                            style: const TextStyle(
                                              color: BrisketColors.stoneText,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusBadge(
                                      label: 'PIN: ${s.pin}',
                                      color: BrisketColors.emberLight,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? BrisketColors.ember : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : BrisketColors.stoneText,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : BrisketColors.stoneText,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinButton extends StatelessWidget {
  const _PinButton({
    this.label,
    this.icon,
    this.subtle = false,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final bool subtle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: subtle ? BrisketColors.charcoalBg : BrisketColors.charcoalElevated,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: BrisketColors.charcoalBorder),
          ),
          child: icon != null
              ? Icon(icon, size: 19, color: BrisketColors.stoneText)
              : Text(
                  label ?? '',
                  style: TextStyle(
                    fontSize: subtle ? 13 : 19,
                    fontWeight: FontWeight.w800,
                    color: subtle
                        ? BrisketColors.stoneText
                        : BrisketColors.creamText,
                  ),
                ),
        ),
      ),
    );
  }
}
