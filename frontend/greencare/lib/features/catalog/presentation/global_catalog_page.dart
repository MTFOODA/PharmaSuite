import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/catalog.dart';
import '../domain/global_catalog_repository.dart';
import 'global_catalog_cubit.dart';
import 'verification_badge.dart';

/// واجهة قابلة للاختبار دون جلسات التطوير القديمة؛ ربطها ينتظر هوية Supabase.
class GlobalCatalogPage extends StatelessWidget {
  const GlobalCatalogPage({
    required this.repository,
    required this.pharmacyId,
    this.categories = const [],
    this.canConfigure = true,
    super.key,
  });

  final GlobalCatalogRepository repository;
  final String pharmacyId;
  final List<ProductCategory> categories;
  final bool canConfigure;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => GlobalCatalogCubit(repository, pharmacyId)..search(),
    child: _GlobalCatalogView(
      categories: categories,
      canConfigure: canConfigure,
    ),
  );
}

class _GlobalCatalogView extends StatefulWidget {
  const _GlobalCatalogView({
    required this.categories,
    required this.canConfigure,
  });
  final List<ProductCategory> categories;
  final bool canConfigure;

  @override
  State<_GlobalCatalogView> createState() => _GlobalCatalogViewState();
}

class _GlobalCatalogViewState extends State<_GlobalCatalogView> {
  final _query = TextEditingController();
  final _barcode = TextEditingController();
  String? _kind;

  @override
  void dispose() {
    _query.dispose();
    _barcode.dispose();
    super.dispose();
  }

  void _search() => context.read<GlobalCatalogCubit>().search(
    query: _query.text,
    barcode: _barcode.text,
    kind: _kind,
  );

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final cubit = context.read<GlobalCatalogCubit>();
    return Scaffold(
      appBar: AppBar(title: Text(s.globalCatalog)),
      body: BlocConsumer<GlobalCatalogCubit, GlobalCatalogState>(
        listener: (context, state) {
          if (state.selectedProduct != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(s.productCreated)));
          }
        },
        builder: (context, state) => RefreshIndicator(
          onRefresh: cubit.refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.globalCatalogNotice),
              const SizedBox(height: 16),
              TextField(
                key: const Key('global-query'),
                controller: _query,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  labelText: s.searchProducts,
                  prefixIcon: const PharmaIcon(Icons.search),
                ),
              ),
              TextField(
                key: const Key('global-barcode'),
                controller: _barcode,
                keyboardType: TextInputType.number,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(labelText: s.barcode),
              ),
              DropdownButtonFormField<String>(
                icon: const PharmaIcon(Icons.keyboard_arrow_down),
                isExpanded: true,
                decoration: InputDecoration(labelText: s.productKind),
                items: [
                  DropdownMenuItem(value: '', child: Text(s.allCategories)),
                  for (final kind in cubit.repository.supportedProductKinds)
                    DropdownMenuItem(
                      value: kind,
                      child: Text(catalogProductKindLabel(kind, s)),
                    ),
                ],
                onChanged: (value) {
                  _kind = value == '' ? null : value;
                  _search();
                },
              ),
              const SizedBox(height: 12),
              PharmaGlassButton.icon(
                onPressed: _search,
                icon: const PharmaIcon(Icons.search),
                label: Text(s.searchCatalog),
              ),
              if (state.isLoading) const LinearProgressIndicator(),
              if (state.error != null) ...[
                Text(s.catalogLoadFailed),
                TextButton(onPressed: cubit.retry, child: Text(s.retry)),
              ],
              if (!state.isLoading &&
                  state.error == null &&
                  state.products.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(s.noMatchingProducts),
                ),
              for (final product in state.products)
                PharmaGlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          arabic && product.nameArabic?.isNotEmpty == true
                              ? product.nameArabic!
                              : product.nameEnglish,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (product.brand != null) Text(product.brand!),
                        Text(catalogProductKindLabel(product.productKind, s)),
                        VerificationBadge(status: product.verificationStatus),
                        Text(s.marketEvidenceNotice),
                        if (product.sourceName != null)
                          Text(
                            '${product.sourceName} · ${product.sourceLicense ?? ''}',
                          ),
                        if (product.sourceUrl != null)
                          SelectableText(product.sourceUrl!),
                        if (widget.canConfigure)
                          TextButton(
                            onPressed: state.isSaving
                                ? null
                                : () => _configure(product),
                            child: Text(s.configureProduct),
                          ),
                      ],
                    ),
                  ),
                ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    onPressed: state.isLoading || state.offset == 0
                        ? null
                        : cubit.previous,
                    child: Text(s.previousPage),
                  ),
                  Text('${state.offset ~/ GlobalCatalogCubit.pageSize + 1}'),
                  TextButton(
                    onPressed: state.isLoading || !state.hasNext
                        ? null
                        : cubit.next,
                    child: Text(s.nextPage),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _configure(GlobalCatalogProduct product) async {
    final cubit = context.read<GlobalCatalogCubit>();
    await showGreenCareDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _ConfigureDialog(
          product: product,
          categories: widget.categories,
        ),
      ),
    );
  }
}

/// القيم المالية نصوص عشرية؛ إنشاء المسودة لا يستلم دفعات أو يزيد الأرصدة.
class _ConfigureDialog extends StatefulWidget {
  const _ConfigureDialog({required this.product, required this.categories});
  final GlobalCatalogProduct product;
  final List<ProductCategory> categories;

  @override
  State<_ConfigureDialog> createState() => _ConfigureDialogState();
}

class _ConfigureDialogState extends State<_ConfigureDialog> {
  final _form = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _cost = TextEditingController();
  final _minimum = TextEditingController(text: '0');
  String? _category;

  @override
  void dispose() {
    _price.dispose();
    _cost.dispose();
    _minimum.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return BlocBuilder<GlobalCatalogCubit, GlobalCatalogState>(
      builder: (context, state) => PopScope(
        canPop: !state.isSaving,
        child: AlertDialog(
          title: Text(s.configureProduct),
          content: SizedBox(
            width: 440,
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      arabic && widget.product.nameArabic?.isNotEmpty == true
                          ? widget.product.nameArabic!
                          : widget.product.nameEnglish,
                    ),
                    Text(s.catalogDraftNotice),
                    Text(s.selectionNoStockNotice),
                    _amount(_price, s.sellingPrice, optional: false),
                    _amount(_cost, s.optionalPurchaseCost, optional: true),
                    PharmaGlassInput(
                      controller: _minimum,
                      enabled: !state.isSaving,
                      decoration: InputDecoration(labelText: s.minimumStock),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final n = int.tryParse(value?.trim() ?? '');
                        return n != null && n >= 0 && n <= 2147483647
                            ? null
                            : s.invalidQuantity;
                      },
                    ),
                    DropdownButtonFormField<String>(
                      icon: const PharmaIcon(Icons.keyboard_arrow_down),
                      isExpanded: true,
                      decoration: InputDecoration(labelText: s.category),
                      items: [
                        for (final category in widget.categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(
                              arabic && category.nameArabic?.isNotEmpty == true
                                  ? category.nameArabic!
                                  : category.nameEnglish,
                            ),
                          ),
                      ],
                      onChanged: state.isSaving
                          ? null
                          : (value) => _category = value,
                    ),
                    if (state.error != null) Text(s.catalogSaveFailed),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: state.isSaving ? null : () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
            PharmaGlassButton(
              onPressed: state.isSaving
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) return;
                      final saved = await context
                          .read<GlobalCatalogCubit>()
                          .select(
                            productId: widget.product.id,
                            sellingPrice: _price.text.trim(),
                            purchaseCost: _cost.text.trim().isEmpty
                                ? null
                                : _cost.text.trim(),
                            categoryId: _category,
                            minimumStock: int.parse(_minimum.text.trim()),
                          );
                      if (context.mounted && saved) Navigator.pop(context);
                    },
              child: Text(s.saveDraft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amount(
    TextEditingController controller,
    String label, {
    required bool optional,
  }) {
    final s = AppLocalizations.of(context)!;
    return PharmaGlassInput(
      controller: controller,
      enabled: !context.watch<GlobalCatalogCubit>().state.isSaving,
      decoration: InputDecoration(labelText: label),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (optional && text.isEmpty) return null;
        return RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)
            ? null
            : s.invalidAmount;
      },
    );
  }
}

String catalogProductKindLabel(String kind, AppLocalizations s) =>
    switch (kind) {
      'medicine' => s.kindMedicine,
      'vitamin' => s.kindVitamin,
      'skincare' => s.kindSkincare,
      'haircare' => s.kindHaircare,
      'oral_care' => s.kindOralCare,
      'personal_hygiene' => s.kindPersonalHygiene,
      'baby_care' => s.kindBabyCare,
      'sweetener' => s.kindSweetener,
      'first_aid' => s.kindFirstAid,
      'medical_device' => s.kindDevice,
      'orthopedic_support' => s.kindOrthopedicSupport,
      'medical_dressing' => s.kindMedicalDressing,
      _ => s.kindOther,
    };
