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
import '../data/current_location.dart';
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
    this.currentLocation,
    this.locationSummary,
    super.key,
  });
  final DevSession session;
  final PharmacySettingsRepository repository;
  final CurrentLocation? currentLocation;
  final Widget? locationSummary;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PharmacySettingsCubit(repository, session.pharmacyId)..load(),
    child: OperationsScaffold(
      session: session,
      section: ManagementSection.settings,
      child: _SettingsForm(
        owner: session.role == 'owner',
        currentLocation: currentLocation ?? DeviceCurrentLocation(),
        locationSummary: locationSummary,
      ),
    ),
  );
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({
    required this.owner,
    required this.currentLocation,
    this.locationSummary,
  });
  final bool owner;
  final CurrentLocation currentLocation;
  final Widget? locationSummary;
  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _form = GlobalKey<FormState>(),
      _address = TextEditingController(),
      _phone = TextEditingController(),
      _fee = TextEditingController(),
      _latitude = TextEditingController(),
      _longitude = TextEditingController(),
      _radius = TextEditingController(),
      _areas = TextEditingController();
  bool _locating = false;
  String? _locationError;
  String _coverage = 'none';
  bool _delivery = false, _initialized = false;
  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _fee.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _radius.dispose();
    _areas.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PharmacySettingsCubit, PharmacySettingsState>(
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
        _latitude.text = state.values!['latitude']?.toString() ?? '';
        _longitude.text = state.values!['longitude']?.toString() ?? '';
        _radius.text = state.values!['delivery_radius_km']?.toString() ?? '';
        _areas.text = (state.values!['delivery_areas'] as List? ?? []).join(
          '\n',
        );
        _coverage =
            state.values!['delivery_coverage_mode'] as String? ?? 'none';
      }
      final enabled =
          widget.owner && !state.busy && !state.uncertain && !_locating;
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
                    OutlinedButton.icon(
                      onPressed: !enabled || _locating
                          ? null
                          : () async {
                              setState(() {
                                _locating = true;
                                _locationError = null;
                              });
                              try {
                                final point = await widget.currentLocation
                                    .locate();
                                if (!mounted) return;
                                setState(() {
                                  _latitude.text = point.latitude
                                      .toStringAsFixed(6);
                                  _longitude.text = point.longitude
                                      .toStringAsFixed(6);
                                });
                              } on Exception {
                                if (mounted) {
                                  setState(
                                    () => _locationError = t(
                                      'Could not get your location. Enable location access or enter the coordinates.',
                                      'تعذر تحديد الموقع. فعّل إذن الموقع أو أدخل الإحداثيات يدوياً.',
                                    ),
                                  );
                                }
                              } finally {
                                if (mounted) setState(() => _locating = false);
                              }
                            },
                      icon: const PharmaIcon(Icons.my_location),
                      label: Text(
                        _locating
                            ? t('Locating…', 'جارٍ تحديد الموقع…')
                            : t(
                                'Use current location',
                                'استخدام الموقع الحالي',
                              ),
                      ),
                    ),
                    if (_locationError != null)
                      Text(
                        _locationError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PharmaGlassInput(
                            controller: _latitude,
                            enabled: enabled,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              labelText: t('Latitude', 'خط العرض'),
                            ),
                            validator: (v) =>
                                _coordinate(v, 90, _longitude.text, t),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PharmaGlassInput(
                            controller: _longitude,
                            enabled: enabled,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              labelText: t('Longitude', 'خط الطول'),
                            ),
                            validator: (v) =>
                                _coordinate(v, 180, _latitude.text, t),
                          ),
                        ),
                      ],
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
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      icon: const PharmaIcon(Icons.keyboard_arrow_down),
                      initialValue: _coverage,
                      decoration: InputDecoration(
                        labelText: t('Delivery coverage', 'نطاق التوصيل'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'none',
                          child: Text(
                            t('Not specified', 'غير محدد'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'radius',
                          child: Text(
                            t('Radius in kilometres', 'مدى بالكيلومتر'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'areas',
                          child: Text(
                            t('Named delivery areas', 'مناطق توصيل محددة'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: enabled
                          ? (v) => setState(() => _coverage = v!)
                          : null,
                    ),
                    const SizedBox(height: 16),
                    if (_coverage == 'radius')
                      PharmaGlassInput(
                        controller: _radius,
                        enabled: enabled,
                        decoration: InputDecoration(
                          labelText: t(
                            'Delivery radius · km',
                            'مدى التوصيل · كم',
                          ),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) {
                          final n = double.tryParse(v ?? '');
                          return !RegExp(r'^\d{1,3}(\.\d{1,2})?$')
                                      .hasMatch(v ?? '') ||
                                  n == null ||
                                  !n.isFinite ||
                                  n <= 0 ||
                                  n > 500 ||
                                  _latitude.text.isEmpty ||
                                  _longitude.text.isEmpty
                              ? t(
                                  'Enter 0.01–500 km and a pharmacy location.',
                                  'أدخل مدى من 0.01 إلى 500 كم وحدد موقع الصيدلية.',
                                )
                              : null;
                        },
                      ),
                    if (_coverage == 'areas')
                      PharmaGlassInput(
                        controller: _areas,
                        enabled: enabled,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: t(
                            'Areas · one per line',
                            'المناطق · كل منطقة في سطر',
                          ),
                        ),
                        validator: (v) =>
                            _areaList().isEmpty ||
                                _areaList().length > 50 ||
                                _areaList().any((s) => s.length > 120)
                            ? t(
                                'Enter 1–50 areas, up to 120 characters each.',
                                'أدخل من منطقة إلى 50 منطقة، حتى 120 حرفاً للاسم.',
                              )
                            : null,
                      ),
                    const SizedBox(height: 16),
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
                        onPressed: state.busy || _locating
                            ? null
                            : () {
                                if (!_form.currentState!.validate()) return;
                                context.read<PharmacySettingsCubit>().save({
                                  'address': _address.text,
                                  'phone': _phone.text,
                                  'delivery_enabled': _delivery,
                                  'delivery_fee': EgpAmount.parse(_fee.text)
                                      .decimal,
                                  'latitude': _latitude.text.trim().isEmpty
                                      ? null
                                      : _latitude.text.trim(),
                                  'longitude': _longitude.text.trim().isEmpty
                                      ? null
                                      : _longitude.text.trim(),
                                  'delivery_coverage_mode': _coverage,
                                  'delivery_radius_km': _coverage == 'radius'
                                      ? _radius.text
                                      : null,
                                  'delivery_areas': _coverage == 'areas'
                                      ? _areaList()
                                      : <String>[],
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
          if (widget.locationSummary != null) ...[
            const SizedBox(height: 20),
            widget.locationSummary!,
          ],
        ],
      );
    },
  );

  List<String> _areaList() => _areas.text
      .split(RegExp(r'[\n،,]'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toSet()
      .toList();
  String? _coordinate(
    String? value,
    int bound,
    String other,
    String Function(String, String) t,
  ) {
    if ((value ?? '').trim().isEmpty &&
        other.trim().isEmpty &&
        _coverage != 'radius') {
      return null;
    }
    final n = double.tryParse(value ?? '');
    return n == null || !n.isFinite || n.abs() > bound
        ? t('Enter a valid coordinate.', 'أدخل إحداثياً صحيحاً.')
        : null;
  }
}
