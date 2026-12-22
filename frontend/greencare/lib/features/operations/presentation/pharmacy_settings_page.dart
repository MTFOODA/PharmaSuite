import 'package:greencare/app/pharma_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/pharma_design.dart';
import '../../../app/request_id.dart';
import '../../../app/management_navigation.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../pricing/domain/egp_price.dart';
import '../data/pharmacy_settings_repository.dart';
import 'pharmacy_workspace_page.dart';

class PharmacySettingsState {
  const PharmacySettingsState({
    this.values,
    this.loading = false,
    this.busy = false,
    this.error = false,
    this.saved = false,
    this.uncertain = false,
  });
  final Map<String, dynamic>? values;
  final bool loading, busy, error, saved, uncertain;
}

/// عند استجابة مجهولة يُعاد نفس المفتاح والمحتوى قبل السماح بتعديل آخر.
class PharmacySettingsCubit extends Cubit<PharmacySettingsState> {
  PharmacySettingsCubit(this.repository, this.pharmacyId)
    : super(const PharmacySettingsState());
  final PharmacySettingsRepository repository;
  final String pharmacyId;
  Map<String, dynamic>? _pending;
  String? _request;
  Future<void> load() async {
    emit(const PharmacySettingsState(loading: true));
    try {
      final data = await repository.load(pharmacyId);
      if (!isClosed) emit(PharmacySettingsState(values: data));
    } on Exception {
      if (!isClosed) emit(const PharmacySettingsState(error: true));
    }
  }

  Future<void> save(Map<String, dynamic> values) async {
    if (state.busy) return;
    _pending ??= Map.unmodifiable(values);
    _request ??= newRequestId();
    emit(PharmacySettingsState(values: state.values, busy: true));
    try {
      await repository.save(pharmacyId, _request!, _pending!);
      if (isClosed) return;
      final saved = _pending;
      _pending = null;
      _request = null;
      emit(PharmacySettingsState(values: saved, saved: true));
    } on Exception {
      if (!isClosed) {
        emit(
          PharmacySettingsState(
            values: state.values,
            error: true,
            uncertain: true,
          ),
        );
      }
    }
  }
}

/// نموذج متجاوب يحافظ على جنيه مصري وتوقيت القاهرة دون تغيير صلاحيات الموظفين.
class PharmacySettingsPage extends StatelessWidget {
  const PharmacySettingsPage({
    required this.session,
    required this.repository,
    super.key,
  });
  final DevSession session;
  final PharmacySettingsRepository repository;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PharmacySettingsCubit(repository, session.pharmacyId)..load(),
    child: OperationsScaffold(
      session: session,
      section: ManagementSection.settings,
      child: _SettingsForm(owner: session.role == 'owner'),
    ),
  );
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({required this.owner});
  final bool owner;
  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _form = GlobalKey<FormState>(),
      _address = TextEditingController(),
      _phone = TextEditingController(),
      _fee = TextEditingController();
  bool _delivery = false, _initialized = false;
  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _fee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PharmacySettingsCubit, PharmacySettingsState>(
        builder: (context, state) {
          String t(String en, String ar) => operationText(context, en, ar);
          if (state.loading) return const PharmaSkeletonPage();
          if (state.values == null) {
            return Center(
              child: TextButton(
                onPressed: context.read<PharmacySettingsCubit>().load,
                child: Text(t('Retry', 'إعادة المحاولة')),
              ),
            );
          }
          if (!_initialized) {
            _initialized = true;
            _address.text = state.values!['address'] as String? ?? '';
            _phone.text = state.values!['phone'] as String? ?? '';
            _fee.text = state.values!['delivery_fee'].toString();
            _delivery = state.values!['delivery_enabled'] == true;
          }
          final enabled = widget.owner && !state.busy && !state.uncertain;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                t('Pharmacy settings', 'إعدادات الصيدلية'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              PharmaGlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          t('EGP · Africa/Cairo', 'جنيه مصري · توقيت القاهرة'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 20),
                        PharmaGlassInput(
                          controller: _address,
                          enabled: enabled,
                          decoration: InputDecoration(
                            labelText: t('Address', 'العنوان'),
                          ),
                          maxLines: 3,
                          validator: (v) => (v ?? '').length > 1000
                              ? t('Too long', 'النص طويل')
                              : null,
                        ),
                        const SizedBox(height: 16),
                        PharmaGlassInput(
                          controller: _phone,
                          enabled: enabled,
                          decoration: InputDecoration(
                            labelText: t('Phone', 'الهاتف'),
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (v) => (v ?? '').length > 50
                              ? t('Too long', 'النص طويل')
                              : null,
                        ),
                        const SizedBox(height: 16),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(t('Delivery enabled', 'تفعيل التوصيل')),
                          subtitle: Text(
                            t(
                              'Preference only; live delivery checkout is not enabled here.',
                              'تفضيل محفوظ؛ هذه الشاشة لا تفعّل دفعاً أو طلب توصيل غير منفذ.',
                            ),
                          ),
                          value: _delivery,
                          onChanged: enabled
                              ? (v) => setState(() => _delivery = v)
                              : null,
                        ),
                        PharmaGlassInput(
                          controller: _fee,
                          enabled: enabled,
                          decoration: InputDecoration(
                            labelText: t(
                              'Delivery fee · EGP',
                              'رسوم التوصيل · جنيه',
                            ),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (v) {
                            try {
                              EgpAmount.parse(v ?? '');
                              return null;
                            } on FormatException {
                              return t(
                                'Enter a non-negative amount with up to two decimals.',
                                'أدخل قيمة غير سالبة بخانتين عشريتين بحد أقصى.',
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        if (state.error)
                          Text(
                            t(
                              'Save not confirmed. Retry the same request before editing.',
                              'لم يتأكد الحفظ. أعد نفس الطلب قبل التعديل.',
                            ),
                          ),
                        if (state.saved)
                          Text(t('Settings saved.', 'تم حفظ الإعدادات.')),
                        if (widget.owner)
                          PharmaGlassButton(
                            onPressed: state.busy
                                ? null
                                : () {
                                    if (!_form.currentState!.validate()) return;
                                    context.read<PharmacySettingsCubit>().save({
                                      'address': _address.text,
                                      'phone': _phone.text,
                                      'delivery_enabled': _delivery,
                                      'delivery_fee': EgpAmount.parse(_fee.text)
                                          .decimal,
                                    });
                                  },
                            child: Text(
                              state.uncertain
                                  ? t('Retry same save', 'إعادة نفس الحفظ')
                                  : t('Save settings', 'حفظ الإعدادات'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => context.go('/account'),
                icon: const PharmaIcon(Icons.security),
                label: Text(
                  t('Account security and Google', 'أمان الحساب وربط Google'),
                ),
              ),
              if (widget.owner)
                OutlinedButton.icon(
                  onPressed: () => context.go(
                    '/locations',
                    extra: context
                        .findAncestorWidgetOfExactType<PharmacySettingsPage>()!
                        .session,
                  ),
                  icon: const PharmaIcon(Icons.warehouse_outlined),
                  label: Text(
                    t(
                      'Stock locations and warehouses',
                      'مواقع التخزين والمخازن',
                    ),
                  ),
                ),
            ],
          );
        },
      );
}
