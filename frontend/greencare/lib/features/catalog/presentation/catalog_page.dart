import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/management_navigation.dart';
import '../../../app/preview_controls.dart';
import '../../pricing/domain/egp_price.dart';
import '../../pricing/presentation/price_label.dart';
import '../../pricing/domain/pricing_workspace.dart';
import '../../pricing/presentation/pricing_workbench.dart';
import '../../demo/data/preview_pricing_repository.dart';
import '../../../features/dev_sessions/domain/dev_session.dart';
import '../../../l10n/app_localizations.dart';
import '../data/catalog_repository.dart';
import '../domain/catalog.dart';
import 'catalog_cubit.dart';
import 'verification_badge.dart';

String _productKindLabel(String kind, AppLocalizations strings) =>
    switch (kind) {
      'medicine' => strings.kindMedicine,
      'health_product' => strings.kindHealthProduct,
      'vitamin' => strings.kindVitamin,
      'skincare' => strings.kindSkincare,
      'haircare' => strings.kindHaircare,
      'oral_care' => strings.kindOralCare,
      'personal_hygiene' => strings.kindPersonalHygiene,
      'baby_care' => strings.kindBabyCare,
      'sweetener' => strings.kindSweetener,
      'first_aid' => strings.kindFirstAid,
      'medical_device' || 'device' => strings.kindDevice,
      'orthopedic_support' => strings.kindOrthopedicSupport,
      'medical_dressing' => strings.kindMedicalDressing,
      'other' => strings.kindOther,
      _ => kind,
    };

EgpAmount? _priceAmount(String value) {
  try {
    return EgpAmount.parse(value);
  } on FormatException {
    return null;
  }
}

/// يعرض كتالوج الصيدلية مع إبقاء المنتجات المخصصة مسودات غير موثقة.
class CatalogPage extends StatelessWidget {
  const CatalogPage({
    required this.session,
    required this.repository,
    this.pricingRepository,
    super.key,
  });

  final DevSession session;
  final CatalogRepository repository;
  final PricingWorkspaceRepository? pricingRepository;

  @override
  Widget build(BuildContext context) {
    final canManage = session.role == 'owner' || session.role == 'pharmacist';
    if (!canManage) {
      return Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context)!.permissionDenied),
        ),
      );
    }
    return BlocProvider(
      create: (_) => CatalogCubit(repository, session)..load(),
      child: _CatalogView(
        session: session,
        pricingRepository: pricingRepository,
      ),
    );
  }
}

class _CatalogView extends StatefulWidget {
  const _CatalogView({required this.session, this.pricingRepository});

  final DevSession session;
  final PricingWorkspaceRepository? pricingRepository;

  @override
  State<_CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<_CatalogView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _categoryId;
  String? _verification;
  final _previewPricing = PreviewPricingRepository();
  PricingWorkspace? _previewState(String productId) {
    final repository = widget.pricingRepository;
    return repository is PreviewPricingRepository
        ? repository.peek(productId)
        : _previewPricing.peek(productId);
  }

  PriceOffer? _immediatePreviewOffer(String productId) {
    final data = _previewState(productId);
    if (data == null) return null;
    for (final offer in data.offers) {
      if (offer.enabled &&
          offer.startLocal == null &&
          offer.endLocal == null &&
          offer.price.minor < data.regular.minor) {
        return PriceOffer(regular: data.regular, promotional: offer.price);
      }
    }
    return null;
  }

  Future<void> _editOffer(BuildContext context, CatalogProduct product) async {
    final repository =
        widget.pricingRepository ??
        (PreviewControls.maybeOf(context) != null ? _previewPricing : null);
    if (repository != null) {
      if (repository is PreviewPricingRepository) repository.register(product);
      await showGreenCareDialog<void>(
        context: context,
        builder: (_) => PricingWorkbench(
          repository: repository,
          pharmacyId: widget.session.pharmacyId,
          productId: product.id,
        ),
      );
      if (mounted) setState(() {});
      if (context.mounted) await context.read<CatalogCubit>().load();
      return;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isWide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      bottomNavigationBar: isWide
          ? null
          : ManagementNavigation(
              session: widget.session,
              section: ManagementSection.catalog,
              desktop: false,
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (isWide)
              ManagementNavigation(
                session: widget.session,
                section: ManagementSection.catalog,
                desktop: true,
              ),
            Expanded(
              child: Column(
                children: [
                  ManagementTopBar(title: strings.catalogTitle),
                  Expanded(
                    child: BlocConsumer<CatalogCubit, CatalogState>(
                      listener: (context, state) {
                        if (state.error != null && !state.isLoading) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.catalogSaveFailed)),
                          );
                        }
                      },
                      builder: (context, state) {
                        final categories = state.categories;
                        final products = state.products
                            .where((product) {
                              final matchesQuery =
                                  product.nameEnglish.toLowerCase().contains(
                                    _query.toLowerCase(),
                                  ) ||
                                  (product.nameArabic?.toLowerCase().contains(
                                        _query.toLowerCase(),
                                      ) ??
                                      false) ||
                                  (product.sku?.toLowerCase().contains(
                                        _query.toLowerCase(),
                                      ) ??
                                      false);
                              final matchesCategory =
                                  _categoryId == null ||
                                  product.categoryId == _categoryId;
                              return matchesQuery &&
                                  matchesCategory &&
                                  (_verification == null ||
                                      product.verificationStatus ==
                                          _verification);
                            })
                            .toList(growable: false);
                        return RefreshIndicator(
                          onRefresh: context.read<CatalogCubit>().load,
                          child: ListView(
                            padding: const EdgeInsets.all(24),
                            children: [
                              _CatalogBanner(
                                title: strings.catalogTitle,
                                subtitle: strings.catalogDraftNotice,
                              ),
                              const SizedBox(height: 24),
                              _SectionHeading(
                                title: strings.categories,
                                action: FilledButton.tonalIcon(
                                  onPressed: () => _createCategory(context),
                                  icon: const PharmaIcon(Icons.add),
                                  label: Text(strings.addCategory),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _CategoryFilters(
                                categories: categories,
                                selectedId: _categoryId,
                                allLabel: strings.allCategories,
                                useArabic:
                                    Localizations.localeOf(context)
                                        .languageCode ==
                                    'ar',
                                onSelected: (id) =>
                                    setState(() => _categoryId = id),
                              ),
                              const SizedBox(height: 28),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: Text(strings.allVerificationStates),
                                    selected: _verification == null,
                                    onSelected: (_) =>
                                        setState(() => _verification = null),
                                  ),
                                  for (final entry in {
                                    'unverified': strings.unverified,
                                    'pending': strings.pendingPharmacistReview,
                                    'verified': strings.verified,
                                    'rejected': strings.verificationRejected,
                                  }.entries)
                                    ChoiceChip(
                                      label: Text(entry.value),
                                      selected: _verification == entry.key,
                                      onSelected: (_) => setState(
                                        () => _verification = entry.key,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _SectionHeading(
                                title: strings.products,
                                action: PharmaGlassButton.icon(
                                  onPressed: () =>
                                      _createProduct(context, categories),
                                  icon: const PharmaIcon(Icons.add),
                                  label: Text(strings.addCustomProduct),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _searchController,
                                onChanged: (value) =>
                                    setState(() => _query = value),
                                decoration: InputDecoration(
                                  prefixIcon: const PharmaIcon(Icons.search),
                                  hintText: strings.searchProducts,
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (state.isLoading)
                                const Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else if (state.error != null &&
                                  state.products.isEmpty)
                                _CatalogEmptyState(
                                  icon: Icons.cloud_off_outlined,
                                  message: strings.catalogLoadFailed,
                                  action: TextButton(
                                    onPressed: context
                                        .read<CatalogCubit>()
                                        .load,
                                    child: Text(strings.retry),
                                  ),
                                )
                              else if (products.isEmpty)
                                _CatalogEmptyState(
                                  icon: Icons.inventory_2_outlined,
                                  message: _query.isEmpty
                                      ? strings.noProducts
                                      : strings.noMatchingProducts,
                                )
                              else
                                ...products.map(
                                  (product) => _ProductCard(
                                    product: product,
                                    regularPrice: _previewState(product.id)
                                        ?.regular,
                                    offer: _immediatePreviewOffer(product.id),
                                    onManageOffer:
                                        PreviewControls.maybeOf(context) !=
                                                null ||
                                            widget.pricingRepository != null
                                        ? () => _editOffer(context, product)
                                        : null,
                                    categoryName: _categoryName(
                                      categories,
                                      product.categoryId,
                                      Localizations.localeOf(context)
                                              .languageCode ==
                                          'ar',
                                    ),
                                    strings: strings,
                                  ),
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
  }

  String? _categoryName(
    List<ProductCategory> categories,
    String? id,
    bool useArabic,
  ) {
    if (id == null) {
      return null;
    }
    for (final category in categories) {
      if (category.id == id) {
        return useArabic && category.nameArabic?.isNotEmpty == true
            ? category.nameArabic
            : category.nameEnglish;
      }
    }
    return null;
  }

  Future<void> _createCategory(BuildContext context) async {
    final strings = AppLocalizations.of(context)!;
    final payload = await showGreenCareDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => const _CategoryFormDialog(),
    );
    if (payload == null || !context.mounted) {
      return;
    }
    final created = await context.read<CatalogCubit>().createCategory(payload);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            created ? strings.categoryCreated : strings.catalogSaveFailed,
          ),
        ),
      );
    }
  }

  Future<void> _createProduct(
    BuildContext context,
    List<ProductCategory> categories,
  ) async {
    final strings = AppLocalizations.of(context)!;
    final payload = await showGreenCareDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _ProductFormDialog(
        categories: categories,
        productKinds: context.read<CatalogCubit>().supportedProductKinds,
      ),
    );
    if (payload == null || !context.mounted) {
      return;
    }
    final created = await context.read<CatalogCubit>().createProduct(payload);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            created ? strings.productCreated : strings.catalogSaveFailed,
          ),
        ),
      );
    }
  }
}

class _CatalogBanner extends StatelessWidget {
  const _CatalogBanner({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PharmaGlassCard(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            PharmaIcon(
              Icons.inventory_2_outlined,
              size: 36,
              color: colors.primary,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(subtitle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.action});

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

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({
    required this.categories,
    required this.selectedId,
    required this.allLabel,
    required this.useArabic,
    required this.onSelected,
  });

  final List<ProductCategory> categories;
  final String? selectedId;
  final String allLabel;
  final bool useArabic;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      ChoiceChip(
        label: Text(allLabel),
        selected: selectedId == null,
        onSelected: (_) => onSelected(null),
      ),
      for (final category in categories)
        ChoiceChip(
          label: Text(
            useArabic && category.nameArabic?.isNotEmpty == true
                ? category.nameArabic!
                : category.nameEnglish,
          ),
          selected: selectedId == category.id,
          onSelected: (_) => onSelected(category.id),
        ),
    ],
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.categoryName,
    required this.strings,
    this.offer,
    this.onManageOffer,
    this.regularPrice,
  });

  final CatalogProduct product;
  final String? categoryName;
  final AppLocalizations strings;
  final PriceOffer? offer;
  final VoidCallback? onManageOffer;
  final EgpAmount? regularPrice;

  @override
  Widget build(BuildContext context) {
    final useArabic = Localizations.localeOf(context).languageCode == 'ar';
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
                Icons.medication_outlined,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    useArabic && product.nameArabic?.isNotEmpty == true
                        ? product.nameArabic!
                        : product.nameEnglish,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (categoryName != null) Text(categoryName!),
                  if (product.sku != null) Text(product.sku!),
                  if (product.demoScenario != null)
                    Text(
                      useArabic ? 'DEMO · أسعار وعبوات تدريبية وصورة توضيحية' : 'DEMO · Synthetic prices, packages and placeholder image',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Chip(
                        label: Text(
                          _productKindLabel(product.productKind, strings),
                        ),
                      ),
                      Chip(
                        label: Text(
                          _statusLabel(product.listingStatus, strings),
                        ),
                      ),
                      VerificationBadge(status: product.verificationStatus),
                    ],
                  ),
                  PriceLabel(
                    regular: regularPrice ?? _priceAmount(product.sellingPrice),
                    offer: offer,
                    confirmationLabel: strings.priceConfirmation,
                  ),
                  if (onManageOffer != null)
                    TextButton(
                      onPressed: onManageOffer,
                      child: Text(strings.pricingWorkspace),
                    ),
                  Text('${strings.minimumStock}: ${product.minimumStock}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(String status, AppLocalizations strings) =>
      switch (status) {
        'draft' => strings.statusDraft,
        'published' => strings.statusPublished,
        'unpublished' => strings.statusUnpublished,
        'archived' => strings.statusArchived,
        _ => status,
      };
}

class _CatalogEmptyState extends StatelessWidget {
  const _CatalogEmptyState({
    required this.icon,
    required this.message,
    this.action,
  });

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

class _CategoryFormDialog extends StatefulWidget {
  const _CategoryFormDialog();

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _slug = TextEditingController();
  final _nameEnglish = TextEditingController();
  final _nameArabic = TextEditingController();

  @override
  void dispose() {
    _slug.dispose();
    _nameEnglish.dispose();
    _nameArabic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(strings.addCategory),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_slug, strings.categorySlug, required: true),
              _field(_nameEnglish, strings.categoryNameEnglish, required: true),
              _field(_nameArabic, strings.categoryNameArabic),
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
              'slug': _slug.text.trim(),
              'name_en': _nameEnglish.text.trim(),
              'name_ar': _nameArabic.text.trim().isEmpty
                  ? null
                  : _nameArabic.text.trim(),
            });
          },
          child: Text(strings.createCategory),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: PharmaGlassInput(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) {
          return AppLocalizations.of(context)!.requiredField;
        }
        if (identical(controller, _slug) &&
            text.isNotEmpty &&
            !RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(text)) {
          return AppLocalizations.of(context)!.invalidCategorySlug;
        }
        return null;
      },
    ),
  );
}

class _ProductFormDialog extends StatefulWidget {
  const _ProductFormDialog({
    required this.categories,
    required this.productKinds,
  });

  final List<ProductCategory> categories;
  final List<String> productKinds;

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameEnglish = TextEditingController();
  final _nameArabic = TextEditingController();
  final _descriptionEnglish = TextEditingController();
  final _descriptionArabic = TextEditingController();
  final _sellingPrice = TextEditingController();
  final _minimumStock = TextEditingController(text: '0');
  late String _productKind = widget.productKinds.first;
  String? _categoryId;

  @override
  void dispose() {
    _nameEnglish.dispose();
    _nameArabic.dispose();
    _descriptionEnglish.dispose();
    _descriptionArabic.dispose();
    _sellingPrice.dispose();
    _minimumStock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return AlertDialog(
      title: Text(strings.addCustomProduct),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(
                  _nameEnglish,
                  strings.productNameEnglish,
                  required: true,
                ),
                _field(_nameArabic, strings.productNameArabic),
                _field(_descriptionEnglish, strings.descriptionEnglish),
                _field(_descriptionArabic, strings.descriptionArabic),
                DropdownButtonFormField<String>(
                  icon: const PharmaIcon(Icons.keyboard_arrow_down),
                  initialValue: _productKind,
                  decoration: InputDecoration(labelText: strings.productKind),
                  items: [
                    for (final kind in widget.productKinds)
                      DropdownMenuItem(
                        value: kind,
                        child: Text(_productKindLabel(kind, strings)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _productKind = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  icon: const PharmaIcon(Icons.keyboard_arrow_down),
                  initialValue: _categoryId,
                  decoration: InputDecoration(labelText: strings.category),
                  items: [
                    for (final category in widget.categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(
                          isArabic && category.nameArabic?.isNotEmpty == true
                              ? category.nameArabic!
                              : category.nameEnglish,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                _field(
                  _sellingPrice,
                  strings.sellingPrice,
                  required: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) =>
                      RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value?.trim() ?? '')
                      ? null
                      : strings.invalidAmount,
                ),
                _field(
                  _minimumStock,
                  strings.minimumStock,
                  required: true,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final stock = int.tryParse(value?.trim() ?? '');
                    return stock == null || stock < 0
                        ? strings.invalidQuantity
                        : null;
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    strings.catalogDraftNotice,
                    textAlign: TextAlign.center,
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
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.pop(context, <String, Object?>{
              'name_en': _nameEnglish.text.trim(),
              'name_ar': _nameArabic.text.trim().isEmpty
                  ? null
                  : _nameArabic.text.trim(),
              'description_en': _descriptionEnglish.text.trim().isEmpty
                  ? null
                  : _descriptionEnglish.text.trim(),
              'description_ar': _descriptionArabic.text.trim().isEmpty
                  ? null
                  : _descriptionArabic.text.trim(),
              'product_kind': _productKind,
              'category_id': _categoryId,
              'selling_price': _sellingPrice.text.trim(),
              'minimum_stock': int.parse(_minimumStock.text.trim()),
            });
          },
          child: Text(strings.createProduct),
        ),
      ],
    );
  }

  Widget _field(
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
}
