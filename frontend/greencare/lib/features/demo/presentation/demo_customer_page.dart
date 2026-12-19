import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/greencare_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/domain/global_catalog_repository.dart';
import '../../catalog/presentation/global_catalog_cubit.dart';
import '../../catalog/presentation/global_catalog_page.dart';
import '../../catalog/presentation/verification_badge.dart';
import 'demo_shopping.dart';

enum _CustomerSection { shop, categories, favorites, cart, orders, profile }

/// يتيح تصفح الكتالوج العام وتفضيلات محلية دون تحويله إلى متجر فعلي.
class DemoCustomerPage extends StatefulWidget {
  const DemoCustomerPage({required this.repository, super.key});

  final GlobalCatalogRepository? repository;

  @override
  State<DemoCustomerPage> createState() => _DemoCustomerPageState();
}

class _DemoCustomerPageState extends State<DemoCustomerPage> {
  _CustomerSection _section = _CustomerSection.shop;
  final _favorites = <String, GlobalCatalogProduct>{};
  GlobalCatalogCubit? _catalog;
  final _query = TextEditingController();
  final _shopping = DemoShoppingCubit();

  @override
  void initState() {
    super.initState();
    if (widget.repository != null) {
      _catalog = GlobalCatalogCubit(widget.repository!, '')..search();
    }
  }

  @override
  void dispose() {
    _catalog?.close();
    _shopping.close();
    _query.dispose();
    super.dispose();
  }

  void _toggleFavorite(GlobalCatalogProduct product) {
    setState(() {
      if (_favorites.containsKey(product.id)) {
        _favorites.remove(product.id);
      } else {
        _favorites[product.id] = product;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final destinations = [
      (
        section: _CustomerSection.shop,
        label: s.shopTitle,
        icon: Icons.storefront_outlined,
      ),
      (
        section: _CustomerSection.categories,
        label: s.categories,
        icon: Icons.grid_view,
      ),
      (
        section: _CustomerSection.favorites,
        label: s.favoritesTitle,
        icon: Icons.favorite_border,
      ),
      (
        section: _CustomerSection.cart,
        label: s.cartTitle,
        icon: Icons.shopping_cart_outlined,
      ),
      (
        section: _CustomerSection.orders,
        label: s.myOrders,
        icon: Icons.receipt_long_outlined,
      ),
      (
        section: _CustomerSection.profile,
        label: s.profileTitle,
        icon: Icons.person_outline,
      ),
    ];
    final primary = destinations
        .where(
          (item) =>
              item.section != _CustomerSection.categories &&
              item.section != _CustomerSection.profile,
        )
        .toList();
    final index = primary.indexWhere((item) => item.section == _section);
    final title = destinations
        .firstWhere((item) => item.section == _section)
        .label;
    return Scaffold(
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index < 0 ? primary.length : index,
              destinations: [
                for (final item in primary)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    label: item.label,
                  ),
                NavigationDestination(
                  icon: const Icon(Icons.menu),
                  label: s.more,
                ),
              ],
              onDestinationSelected: (index) {
                if (index < primary.length) {
                  setState(() => _section = primary[index].section);
                } else {
                  showModalBottomSheet<void>(
                    context: context,
                    showDragHandle: true,
                    builder: (context) => SafeArea(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final item in destinations)
                            ListTile(
                              leading: Icon(item.icon),
                              title: Text(item.label),
                              onTap: () {
                                Navigator.pop(context);
                                setState(() => _section = item.section);
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                }
              },
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              Container(
                width: GreenCareTokens.sidebarWidth,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: BorderDirectional(
                    end: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.add,
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'GreenCare',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final item in destinations)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        child: Material(
                          color: item.section == _section
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          child: ListTile(
                            dense: true,
                            minLeadingWidth: 20,
                            horizontalTitleGap: 12,
                            leading: Icon(item.icon, size: 20),
                            selected: item.section == _section,
                            title: Text(
                              item.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onTap: () =>
                                setState(() => _section = item.section),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: GreenCareTokens.topBarHeight,
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    color: Theme.of(context).colorScheme.surface,
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: GreenCareMotion.duration(context),
                      switchInCurve: GreenCareMotion.curve,
                      child: KeyedSubtree(
                        key: ValueKey(_section),
                        child: _content(context),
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

  Widget _content(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (_section == _CustomerSection.shop) {
      final catalog = _catalog;
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.shopTitle,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(s.shopNotice),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DemoProducts(cubit: _shopping),
          const SizedBox(height: 20),
          TextField(
            controller: _query,
            decoration: InputDecoration(
              labelText: s.searchProducts,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: s.searchCatalog,
                onPressed: catalog == null
                    ? null
                    : () => catalog.search(query: _query.text),
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
            onSubmitted: (value) => catalog?.search(query: value),
          ),
          const SizedBox(height: 16),
          if (catalog == null)
            Text(s.runtimeConfigurationRequired)
          else
            BlocBuilder<GlobalCatalogCubit, GlobalCatalogState>(
              bloc: catalog,
              builder: (context, state) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.isLoading) const LinearProgressIndicator(),
                  if (state.error != null) ...[
                    Text(s.catalogLoadFailed),
                    TextButton(onPressed: catalog.retry, child: Text(s.retry)),
                  ],
                  if (!state.isLoading &&
                      state.error == null &&
                      state.products.isEmpty)
                    Text(s.noMatchingProducts),
                  _productGrid(context, state.products),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton(
                        onPressed: state.isLoading || state.offset == 0
                            ? null
                            : catalog.previous,
                        child: Text(s.previousPage),
                      ),
                      TextButton(
                        onPressed: state.isLoading || !state.hasNext
                            ? null
                            : catalog.next,
                        child: Text(s.nextPage),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    }
    if (_section == _CustomerSection.categories) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            s.chooseCategory,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          if (widget.repository == null) Text(s.runtimeConfigurationRequired),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 850
                  ? 4
                  : constraints.maxWidth >= 500
                  ? 3
                  : 2;
              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final kind
                      in widget.repository?.supportedProductKinds ?? <String>[])
                    SizedBox(
                      width: width,
                      child: Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            _catalog?.search(kind: kind);
                            setState(() => _section = _CustomerSection.shop);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.category_outlined,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  catalogProductKindLabel(kind, s),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      );
    }
    if (_section == _CustomerSection.favorites) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            s.favoritesTitle,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          if (_favorites.isEmpty)
            Text(s.favoritesEmpty)
          else
            _productGrid(context, _favorites.values.toList()),
        ],
      );
    }
    return switch (_section) {
      _CustomerSection.cart => DemoCartView(
        cubit: _shopping,
        onBrowse: () => setState(() => _section = _CustomerSection.shop),
      ),
      _CustomerSection.orders => DemoCustomerOrdersView(cubit: _shopping),
      _CustomerSection.profile => DemoCustomerProfileView(cubit: _shopping),
      _ => throw StateError('Unsupported customer section'),
    };
  }

  Widget _productGrid(
    BuildContext context,
    List<GlobalCatalogProduct> products,
  ) {
    final s = AppLocalizations.of(context)!;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 500
            ? 3
            : constraints.maxWidth >= 300
            ? 2
            : 1;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final product in products)
              SizedBox(
                width: width,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 90,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            size: 40,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          arabic
                              ? product.nameArabic ?? product.nameEnglish
                              : product.nameEnglish,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (product.brand != null) Text(product.brand!),
                        VerificationBadge(status: product.verificationStatus),
                        if (product.sourceName != null)
                          Text('${s.source}: ${product.sourceName}'),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: () => showGreenCareDialog<void>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text(s.productDetails),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        arabic
                                            ? product.nameArabic ??
                                                  product.nameEnglish
                                            : product.nameEnglish,
                                      ),
                                      if (product.sourceName != null)
                                        Text(
                                          '${s.source}: ${product.sourceName}',
                                        ),
                                      if (product.sourceLicense != null)
                                        Text(product.sourceLicense!),
                                      if (product.sourceUrl != null)
                                        SelectableText(product.sourceUrl!),
                                      Text(s.marketEvidenceNotice),
                                    ],
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: Text(s.close),
                                    ),
                                  ],
                                ),
                              ),
                              child: Text(s.productDetails),
                            ),
                            IconButton(
                              tooltip: _favorites.containsKey(product.id)
                                  ? s.favoriteRemove
                                  : s.favoriteAdd,
                              onPressed: () => _toggleFavorite(product),
                              icon: Icon(
                                _favorites.containsKey(product.id)
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
