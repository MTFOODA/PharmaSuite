import 'package:flutter/material.dart';

import '../../../app/pharma_design.dart';
import '../../../app/pharma_icon.dart';
import '../domain/account.dart';
import 'account_cubit.dart';

/// اختيار الموظف يختصر كتابة الاسم فقط؛ كلمة المرور لازمة ولا نخزن جلسات الفريق على الجهاز.
class StaffSwitchDialog extends StatefulWidget {
  const StaffSwitchDialog({
    required this.repository,
    required this.cubit,
    required this.pharmacyId,
    required this.currentUserId,
    super.key,
  });
  final StaffSwitchRepository repository;
  final AccountCubit cubit;
  final String pharmacyId, currentUserId;
  @override
  State<StaffSwitchDialog> createState() => _StaffSwitchDialogState();
}

class _StaffSwitchDialogState extends State<StaffSwitchDialog> {
  late Future<List<StaffIdentity>> _staff;
  final _password = TextEditingController(), _search = TextEditingController();
  final _form = GlobalKey<FormState>();
  StaffIdentity? _selected;
  bool _busy = false, _error = false;
  @override
  void initState() {
    super.initState();
    _staff = widget.repository.staffDirectory(widget.pharmacyId);
  }

  @override
  void dispose() {
    _password.dispose();
    _search.dispose();
    super.dispose();
  }

  String t(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
  Future<void> _submit() async {
    if (_busy || _selected == null || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = false;
    });
    final success = await widget.cubit.switchStaff(
      widget.repository,
      widget.pharmacyId,
      _selected!,
      _password.text,
    );
    if (!mounted) return;
    _password.clear();
    if (success) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = true;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: PharmaGlassDialog(
      child: AlertDialog(
        title: Text(t('Switch user', 'تبديل المستخدم')),
        content: SizedBox(
          width: 460,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .65,
            ),
            child: _selected == null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PharmaGlassInput(
                        controller: _search,
                        decoration: InputDecoration(
                          labelText: t('Search staff', 'ابحث عن موظف'),
                          prefixIcon: const PharmaIcon(Icons.search),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      Flexible(
                        child: FutureBuilder<List<StaffIdentity>>(
                          future: _staff,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    t(
                                      'Could not load this pharmacy’s team.',
                                      'تعذر تحميل فريق الصيدلية.',
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => setState(() {
                                      _staff = widget.repository.staffDirectory(
                                        widget.pharmacyId,
                                      );
                                    }),
                                    child: Text(t('Retry', 'إعادة المحاولة')),
                                  ),
                                ],
                              );
                            }
                            if (!snapshot.hasData) {
                              return const Padding(
                                padding: EdgeInsets.all(24),
                                child: CircularProgressIndicator(),
                              );
                            }
                            final rows = snapshot.data!
                                .where(
                                  (s) => s.username.toLowerCase().contains(
                                    _search.text.trim().toLowerCase(),
                                  ),
                                )
                                .toList();
                            if (rows.isEmpty) {
                              return Text(
                                t(
                                  'No matching staff.',
                                  'لا يوجد موظفون مطابقون.',
                                ),
                              );
                            }
                            return ListView(
                              shrinkWrap: true,
                              children: [
                                for (final s in rows)
                                  ListTile(
                                    leading: const PharmaIcon(
                                      Icons.person_outline,
                                      size: 32,
                                    ),
                                    title: Text(s.username),
                                    subtitle: Text(
                                      s.userId == widget.currentUserId
                                          ? t('Current user', 'المستخدم الحالي')
                                          : _role(s.role),
                                    ),
                                    enabled: s.userId != widget.currentUserId,
                                    onTap: () => setState(() {
                                      _selected = s;
                                      _error = false;
                                    }),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Form(
                      key: _form,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _selected!.username,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            t(
                              'Enter this user’s password. Transactions will use their own permissions and identity.',
                              'أدخل كلمة مرور المستخدم المختار. العمليات هتتسجل باسمه وبصلاحياته.',
                            ),
                          ),
                          const SizedBox(height: 16),
                          PharmaGlassInput(
                            controller: _password,
                            obscureText: true,
                            enabled: !_busy,
                            enableSuggestions: false,
                            autocorrect: false,
                            decoration: InputDecoration(
                              labelText: t('Password', 'كلمة المرور'),
                              prefixIcon: const PharmaIcon(Icons.lock_outline),
                            ),
                            validator: (v) => (v ?? '').isEmpty
                                ? t('Required', 'مطلوب')
                                : null,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          if (_error)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                t(
                                  'Could not switch user. Check the password and active pharmacy access.',
                                  'تعذر تبديل المستخدم. راجع كلمة المرور وتفعيل حسابه بالصيدلية.',
                                ),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            child: Text(t('Cancel', 'إلغاء')),
          ),
          if (_selected != null)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _selected = null;
                      _password.clear();
                      _error = false;
                    }),
              child: Text(t('Choose another user', 'اختيار مستخدم آخر')),
            ),
          if (_selected != null)
            PharmaGlassButton(
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy
                    ? t('Verifying…', 'جارٍ التحقق…')
                    : t('Switch user', 'تبديل المستخدم'),
              ),
            ),
        ],
      ),
    ),
  );
  String _role(String value) => switch (value) {
    'owner' => t('Pharmacy owner', 'مالك الصيدلية'),
    'pharmacist' => t('Pharmacist', 'صيدلي'),
    'cashier' => t('Cashier', 'كاشير'),
    'warehouse' => t('Warehouse', 'المخزن'),
    _ => value,
  };
}
