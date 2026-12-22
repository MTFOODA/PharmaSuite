import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/management_navigation.dart';
import '../../catalog/domain/catalog.dart';

import 'dart:math';

import '../../../features/dev_sessions/domain/dev_session.dart';
import '../../../l10n/app_localizations.dart';
import '../data/supplier_repository.dart';
import '../domain/supplier.dart';
import 'suppliers_cubit.dart';

/// يعرض دليل الموردين وسجل الفواتير الحقيقيين من واجهة الصيدلية.
class SuppliersPage extends StatelessWidget {
  const SuppliersPage({
    required this.session,
    required this.repository,
    this.purchaseEnabled = true,
    super.key,
  });

  final DevSession session;
  final SupplierRepository repository;
  final bool purchaseEnabled;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SuppliersCubit(repository, session)..load(),
    child: _SuppliersView(session: session, purchaseEnabled: purchaseEnabled),
  );
}

class _SuppliersView extends StatefulWidget {
  const _SuppliersView({required this.session, required this.purchaseEnabled});

  final DevSession session;
  final bool purchaseEnabled;

  @override
  State<_SuppliersView> createState() => _SuppliersViewState();
}

class _SuppliersViewState extends State<_SuppliersView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isWide = MediaQuery.sizeOf(context).width >= 850;
    final canManage = context.read<SuppliersCubit>().canManage;
    final canReceive =
        widget.purchaseEnabled && context.read<SuppliersCubit>().canReceive;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Scaffold(
          bottomNavigationBar:
              !isWide &&
                  (widget.session.role == 'owner' ||
                      widget.session.role == 'pharmacist' ||
                      widget.session.role == 'warehouse_employee')
              ? ManagementNavigation(
                  session: widget.session,
                  section: ManagementSection.suppliers,
                  desktop: false,
                )
              : null,
          body: SafeArea(
            child: Row(
              children: [
                if (isWide)
                  ManagementNavigation(
                    session: widget.session,
                    section: ManagementSection.suppliers,
                    desktop: true,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      ManagementTopBar(title: strings.supplierTitle),
                      Expanded(
                        child: BlocConsumer<SuppliersCubit, SuppliersState>(
                          listener: (context, state) {
                            if (state.error != null && !state.isLoading) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(strings.supplierSaveFailed),
                                ),
                              );
                            }
                          },
                          builder: (context, state) {
                            final suppliers = state.suppliers
                                .where(
                                  (supplier) => supplier.companyName
                                      .toLowerCase()
                                      .contains(_query.toLowerCase()),
                                )
                                .toList(growable: false);
                            return RefreshIndicator(
                              onRefresh: context.read<SuppliersCubit>().load,
                              child: ListView(
                                padding: const EdgeInsets.all(24),
                                children: [
                                  _WelcomeBanner(
                                    title: strings.supplierTitle,
                                    subtitle: strings.purchaseHistory,
                                    action: canReceive
                                        ? Tooltip(
                                            message: strings.receivePurchase,
                                            child: IconButton.filled(
                                              onPressed: () => _receivePurchase(
                                                context,
                                                state,
                                              ),
                                              icon: const PharmaIcon(
                                                Icons.add_shopping_cart,
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(height: 20),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final width = constraints.maxWidth >= 760
                                          ? (constraints.maxWidth - 16) / 2
                                          : constraints.maxWidth;
                                      return Wrap(
                                        spacing: 16,
                                        runSpacing: 16,
                                        children: [
                                          SizedBox(
                                            width: width,
                                            child: PharmaGlassCard(
                                              margin: EdgeInsets.zero,
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  16,
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    _SectionHeader(
                                                      title: strings
                                                          .supplierDirectory,
                                                      action: canManage
                                                          ? PharmaGlassButton.icon(
                                                              onPressed: () =>
                                                                  _createSupplier(
                                                                    context,
                                                                  ),
                                                              icon:
                                                                  const PharmaIcon(
                                                                    Icons.add,
                                                                  ),
                                                              label: Text(
                                                                strings
                                                                    .addSupplier,
                                                              ),
                                                            )
                                                          : null,
                                                    ),
                                                    const SizedBox(height: 12),
                                                    TextField(
                                                      controller:
                                                          _searchController,
                                                      onChanged: (value) =>
                                                          setState(
                                                            () =>
                                                                _query = value,
                                                          ),
                                                      decoration: InputDecoration(
                                                        prefixIcon:
                                                            const PharmaIcon(
                                                              Icons.search,
                                                            ),
                                                        hintText: strings
                                                            .searchSuppliers,
                                                      ),
                                                    ),
                                                    if (state.isLoading)
                                                      const Padding(
                                                        padding: EdgeInsets.all(
                                                          28,
                                                        ),
                                                        child: Center(
                                                          child:
                                                              CircularProgressIndicator(),
                                                        ),
                                                      )
                                                    else if (state.error !=
                                                            null &&
                                                        state.suppliers.isEmpty)
                                                      _EmptyState(
                                                        icon: Icons
                                                            .cloud_off_outlined,
                                                        message: strings
                                                            .devSessionLoadFailed,
                                                        action: TextButton(
                                                          onPressed: context
                                                              .read<
                                                                SuppliersCubit
                                                              >()
                                                              .load,
                                                          child: Text(
                                                            strings.retry,
                                                          ),
                                                        ),
                                                      )
                                                    else if (suppliers.isEmpty)
                                                      _EmptyState(
                                                        icon: Icons
                                                            .local_shipping_outlined,
                                                        message:
                                                            strings.noSuppliers,
                                                      )
                                                    else
                                                      ...suppliers.map(
                                                        (
                                                          supplier,
                                                        ) => _SupplierCard(
                                                          supplier: supplier,
                                                          activeLabel:
                                                              strings.active,
                                                          inactiveLabel:
                                                              strings.inactive,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: width,
                                            child: PharmaGlassCard(
                                              margin: EdgeInsets.zero,
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  16,
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    _SectionHeader(
                                                      title: strings
                                                          .purchaseHistory,
                                                    ),
                                                    const SizedBox(height: 12),
                                                    if (state.purchases.isEmpty)
                                                      _EmptyState(
                                                        icon: Icons
                                                            .receipt_long_outlined,
                                                        message:
                                                            strings.noPurchases,
                                                      )
                                                    else
                                                      ...state.purchases.map(
                                                        (
                                                          purchase,
                                                        ) => _PurchaseCard(
                                                          purchase: purchase,
                                                          invoiceLabel: strings
                                                              .purchaseInvoice,
                                                          dateLabel: strings
                                                              .purchaseDate,
                                                          subtotalLabel:
                                                              strings.subtotal,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _createSupplier(BuildContext context) async {
    final strings = AppLocalizations.of(context)!;
    final payload = await showGreenCareDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => const _SupplierFormDialog(),
    );
    if (payload == null || !context.mounted) {
      return;
    }
    final created = await context.read<SuppliersCubit>().create(payload);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created ? strings.supplierAdded : strings.supplierSaveFailed,
        ),
      ),
    );
  }

  Future<void> _receivePurchase(
    BuildContext context,
    SuppliersState state,
  ) async {
    final strings = AppLocalizations.of(context)!;
    final payload = await showGreenCareDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _PurchaseFormDialog(
        suppliers: state.suppliers.where((supplier) => supplier.isActive),
        products: state.products,
        locations: state.locations,
      ),
    );
    if (payload == null || !context.mounted) {
      return;
    }
    final received = await context.read<SuppliersCubit>().receivePurchase(
      payload,
    );
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          received ? strings.purchaseReceived : strings.purchaseSaveFailed,
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({
    required this.title,
    required this.subtitle,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(subtitle),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      ?action,
    ],
  );
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({
    required this.supplier,
    required this.activeLabel,
    required this.inactiveLabel,
  });

  final Supplier supplier;
  final String activeLabel;
  final String inactiveLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: colors.primaryContainer,
              child: PharmaIcon(
                Icons.local_shipping_outlined,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    supplier.companyName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if ([
                    supplier.contactName,
                    supplier.phone,
                    supplier.email,
                  ].any((value) => value != null && value.isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        [supplier.contactName, supplier.phone, supplier.email]
                            .whereType<String>()
                            .where((value) => value.isNotEmpty)
                            .join(' • '),
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Chip(
                      label: Text(
                        supplier.isActive ? activeLabel : inactiveLabel,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseCard extends StatelessWidget {
  const _PurchaseCard({
    required this.purchase,
    required this.invoiceLabel,
    required this.dateLabel,
    required this.subtotalLabel,
  });

  final PurchaseSummary purchase;
  final String invoiceLabel;
  final String dateLabel;
  final String subtotalLabel;

  @override
  Widget build(BuildContext context) => PharmaGlassCard(
    child: PharmaGlassTable(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const PharmaIcon(Icons.receipt_long_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('$invoiceLabel ${purchase.invoiceNumber}'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('$dateLabel ${purchase.purchaseDate}'),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text('$subtotalLabel ${purchase.subtotal}'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => PharmaGlassCard(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          PharmaIcon(icon, size: 32),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    ),
  );
}

class _SupplierFormDialog extends StatefulWidget {
  const _SupplierFormDialog();

  @override
  State<_SupplierFormDialog> createState() => _SupplierFormDialogState();
}

class _SupplierFormDialogState extends State<_SupplierFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _company = TextEditingController();
  final _contact = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();

  @override
  void dispose() {
    _company.dispose();
    _contact.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(strings.addSupplier),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_company, strings.companyName, required: true),
              _field(_contact, strings.contactPerson),
              _field(_phone, strings.phone, keyboardType: TextInputType.phone),
              _field(
                _email,
                strings.email,
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        PharmaGlassButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.pop(context, <String, Object?>{
              'company_name': _company.text.trim(),
              'contact_name': _contact.text.trim().isEmpty
                  ? null
                  : _contact.text.trim(),
              'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
              'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
            });
          },
          child: Text(strings.saveSupplier),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType keyboardType = TextInputType.text,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: PharmaGlassInput(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (value) => value == null || value.trim().isEmpty
                ? AppLocalizations.of(context)!.requiredField
                : null
          : null,
    ),
  );
}

class _PurchaseLineInput {
  String? productId;
  final lotNumber = TextEditingController();
  final expiryDate = TextEditingController();
  final quantity = TextEditingController(text: '1');
  final unitCost = TextEditingController(text: '0.00');

  void dispose() {
    lotNumber.dispose();
    expiryDate.dispose();
    quantity.dispose();
    unitCost.dispose();
  }
}

class _PurchaseFormDialog extends StatefulWidget {
  const _PurchaseFormDialog({
    required this.suppliers,
    required this.products,
    required this.locations,
  });

  final Iterable<Supplier> suppliers;
  final List<CatalogProduct> products;
  final List<StockLocation> locations;

  @override
  State<_PurchaseFormDialog> createState() => _PurchaseFormDialogState();
}

class _PurchaseFormDialogState extends State<_PurchaseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _invoice = TextEditingController();
  final _purchaseDate = TextEditingController(
    text: DateTime.now().toIso8601String().substring(0, 10),
  );
  final List<_PurchaseLineInput> _lines = [_PurchaseLineInput()];
  String? _supplierId;
  String? _locationId;

  @override
  void dispose() {
    _invoice.dispose();
    _purchaseDate.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return AlertDialog(
      title: Text(strings.receivePurchase),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.suppliers.isEmpty ||
                    widget.products.isEmpty ||
                    widget.locations.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(strings.purchaseOptionsUnavailable),
                  ),
                DropdownButtonFormField<String>(
                  icon: const PharmaIcon(Icons.keyboard_arrow_down),
                  initialValue: _supplierId,
                  decoration: InputDecoration(labelText: strings.supplierTitle),
                  items: widget.suppliers
                      .map(
                        (supplier) => DropdownMenuItem(
                          value: supplier.id,
                          child: Text(supplier.companyName),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) => setState(() => _supplierId = value),
                  validator: (value) =>
                      value == null ? strings.requiredField : null,
                ),
                const SizedBox(height: 12),
                _purchaseField(
                  _invoice,
                  strings.supplierInvoiceNumber,
                  required: true,
                ),
                _purchaseField(
                  _purchaseDate,
                  strings.purchaseDate,
                  required: true,
                  validator: (value) => _validDate(value, strings),
                ),
                DropdownButtonFormField<String>(
                  icon: const PharmaIcon(Icons.keyboard_arrow_down),
                  initialValue: _locationId,
                  decoration: InputDecoration(labelText: strings.stockLocation),
                  items: widget.locations
                      .map(
                        (location) => DropdownMenuItem(
                          value: location.id,
                          child: Text(location.name),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) => setState(() => _locationId = value),
                  validator: (value) =>
                      value == null ? strings.requiredField : null,
                ),
                const SizedBox(height: 16),
                for (var index = 0; index < _lines.length; index++)
                  _purchaseLine(index, strings, isArabic),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _lines.length >= 100
                        ? null
                        : () =>
                              setState(() => _lines.add(_PurchaseLineInput())),
                    icon: const PharmaIcon(Icons.add),
                    label: Text(strings.addPurchaseLine),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        PharmaGlassButton(
          onPressed: () {
            if (!_formKey.currentState!.validate() ||
                _supplierId == null ||
                _locationId == null) {
              return;
            }
            Navigator.pop(context, <String, Object?>{
              'supplier_id': _supplierId,
              'supplier_invoice_number': _invoice.text.trim(),
              'purchase_date': _purchaseDate.text.trim(),
              'location_id': _locationId,
              'idempotency_key': _newIdempotencyKey(),
              'items': _lines
                  .map(
                    (line) => <String, Object?>{
                      'product_id': line.productId,
                      'lot_number': line.lotNumber.text.trim(),
                      'expires_on': line.expiryDate.text.trim().isEmpty
                          ? null
                          : line.expiryDate.text.trim(),
                      'quantity': int.parse(line.quantity.text.trim()),
                      'unit_cost': line.unitCost.text.trim(),
                    },
                  )
                  .toList(growable: false),
            });
          },
          child: Text(strings.savePurchase),
        ),
      ],
    );
  }

  Widget _purchaseLine(int index, AppLocalizations strings, bool isArabic) {
    final line = _lines[index];
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${strings.purchaseLine} ${index + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (_lines.length > 1)
                  IconButton(
                    tooltip: strings.removePurchaseLine,
                    onPressed: () {
                      setState(() {
                        _lines.removeAt(index).dispose();
                      });
                    },
                    icon: const PharmaIcon(Icons.delete_outline),
                  ),
              ],
            ),
            DropdownButtonFormField<String>(
              icon: const PharmaIcon(Icons.keyboard_arrow_down),
              initialValue: line.productId,
              decoration: InputDecoration(labelText: strings.product),
              items: widget.products
                  .map(
                    (product) => DropdownMenuItem(
                      value: product.id,
                      child: Text(
                        isArabic && product.nameArabic?.isNotEmpty == true
                            ? product.nameArabic!
                            : product.nameEnglish,
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) => setState(() => line.productId = value),
              validator: (value) =>
                  value == null ? strings.requiredField : null,
            ),
            _purchaseField(line.lotNumber, strings.lotNumber, required: true),
            _purchaseField(
              line.expiryDate,
              strings.expiryDate,
              validator: (value) => value == null || value.trim().isEmpty
                  ? null
                  : _validDate(value, strings),
            ),
            Row(
              children: [
                Expanded(
                  child: _purchaseField(
                    line.quantity,
                    strings.quantity,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      final quantity = int.tryParse(value?.trim() ?? '');
                      return quantity == null || quantity <= 0
                          ? strings.invalidQuantity
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _purchaseField(
                    line.unitCost,
                    strings.unitCost,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) =>
                        RegExp(r'^\d+(\.\d{1,2})?$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : strings.invalidAmount,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _purchaseField(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: PharmaGlassInput(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label),
      validator:
          validator ??
          (required
              ? (value) => value == null || value.trim().isEmpty
                    ? AppLocalizations.of(context)!.requiredField
                    : null
              : null),
    ),
  );

  String? _validDate(String? value, AppLocalizations strings) {
    final parsed = DateTime.tryParse(value?.trim() ?? '');
    return parsed == null ||
            parsed.toIso8601String().substring(0, 10) != value?.trim()
        ? strings.invalidDate
        : null;
  }

  String _newIdempotencyKey() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
