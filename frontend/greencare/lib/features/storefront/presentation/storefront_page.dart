import 'package:greencare/app/pharma_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/greencare_motion.dart';
import '../../../app/pharmasuite_brand.dart';
import '../../pricing/presentation/price_label.dart';
import '../domain/storefront.dart';
import 'storefront_cubit.dart';

String _text(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

/// متجر ومفضلة حسابية من الخادم؛ لا تتحول الأسعار المحفوظة إلى حقائق بيع قديمة.
class StorefrontPage extends StatelessWidget {
  const StorefrontPage({required this.repository, super.key});
  final StorefrontRepository repository;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => StorefrontCubit(repository)..load(),
    child: const _ShopView(),
  );
}

class _ShopView extends StatefulWidget {
  const _ShopView();
  @override
  State<_ShopView> createState() => _ShopViewState();
}

class _ShopViewState extends State<_ShopView> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<StorefrontCubit, StorefrontState>(
      builder: (context, state) {
        final colors = Theme.of(context).colorScheme;
        final cubit = context.read<StorefrontCubit>();
        final gutter = ((MediaQuery.sizeOf(context).width - 1180) / 2).clamp(
          24.0,
          double.infinity,
        );
        final items = state.products;
        final savedOnly = state.favoritesOnly;
        return RefreshIndicator(
          onRefresh: cubit.refresh,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: gutter, vertical: 24),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 16,
                            runSpacing: 12,
                            children: [
                              const SizedBox(
                                width: 250,
                                child: PharmaSuiteBrand(size: 48),
                              ),
                              SegmentedButton<bool>(
                                selectedIcon: const PharmaIcon(
                                  Icons.check_circle_outline,
                                ),
                                segments: [
                                  ButtonSegment(
                                    value: false,
                                    icon: const PharmaIcon(
                                      Icons.storefront_outlined,
                                    ),
                                    label: Text(
                                      _text(context, 'Shop', 'المتجر'),
                                    ),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    icon: const PharmaIcon(
                                      Icons.favorite_border,
                                    ),
                                    label: Text(
                                      _text(context, 'Favorites', 'المفضلة'),
                                    ),
                                  ),
                                ],
                                selected: {savedOnly},
                                onSelectionChanged: (v) =>
                                    cubit.showFavorites(v.single),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: LinearGradient(
                                begin: AlignmentDirectional.topStart,
                                end: AlignmentDirectional.bottomEnd,
                                colors: [
                                  colors.primaryContainer,
                                  colors.surfaceContainerLow,
                                ],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _text(
                                    context,
                                    'Care for every day.',
                                    'رعاية لكل يوم.',
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _text(
                                    context,
                                    'Discover products published by your pharmacy, with its current prices and stock.',
                                    'تصفح المنتجات التي نشرتها الصيدلية بأسعارها الحالية وتوفرها.',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (state.pharmacies.isNotEmpty)
                            Wrap(
                              spacing: 16,
                              runSpacing: 12,
                              children: [
                                SizedBox(
                                  width: 320,
                                  child: DropdownButtonFormField<String>(
                                    icon: const PharmaIcon(
                                      Icons.keyboard_arrow_down,
                                    ),
                                    key: ValueKey(state.pharmacyId),
                                    initialValue: state.pharmacyId,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      labelText: _text(
                                        context,
                                        'Pharmacy',
                                        'الصيدلية',
                                      ),
                                    ),
                                    items: [
                                      for (final p in state.pharmacies)
                                        DropdownMenuItem(
                                          value: p.id,
                                          child: Text(
                                            p.name,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: (id) {
                                      if (id != null) {
                                        _search.clear();
                                        cubit.select(id);
                                      }
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: 420,
                                  child: TextField(
                                    controller: _search,
                                    maxLength: 200,
                                    onChanged: cubit.search,
                                    decoration: InputDecoration(
                                      counterText: '',
                                      prefixIcon: const PharmaIcon(
                                        Icons.search,
                                      ),
                                      hintText: _text(
                                        context,
                                        'Search in Arabic or English',
                                        'ابحث بالعربي أو الإنجليزي',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          if (savedOnly)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                _text(
                                  context,
                                  'Favorites are saved to your account. Prices and availability are current.',
                                  'المفضلة محفوظة في حسابك. الأسعار والتوفر يتم تحديثهما من الصيدلية.',
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          const SizedBox(height: 20),
                          if (state.loading) const LinearProgressIndicator(),
                          if (state.error)
                            _ShopMessage(
                              icon: Icons.wifi_off_outlined,
                              title: _text(
                                context,
                                'Could not load the shop',
                                'تعذر تحميل المتجر',
                              ),
                              message: _text(
                                context,
                                'Check your connection and try again.',
                                'تحقق من الاتصال وحاول مرة أخرى.',
                              ),
                              action: TextButton(
                                onPressed: cubit.load,
                                child: Text(
                                  _text(context, 'Retry', 'إعادة المحاولة'),
                                ),
                              ),
                            ),
                          if (!state.loading && !state.error && items.isEmpty)
                            _ShopMessage(
                              icon: savedOnly
                                  ? Icons.favorite_border
                                  : Icons.storefront_outlined,
                              title: _text(
                                context,
                                savedOnly
                                    ? 'Your favorites start here'
                                    : 'No published products yet',
                                savedOnly
                                    ? 'ابدأ إضافة مفضلتك'
                                    : 'لا توجد منتجات منشورة بعد',
                              ),
                              message: _text(
                                context,
                                savedOnly
                                    ? 'Save a product using its heart button.'
                                    : 'The pharmacy will appear here after it publishes reviewed products. Try another pharmacy or search.',
                                savedOnly
                                    ? 'احفظ منتجًا بالضغط على القلب أو غيّر البحث. المنتجات غير المنشورة لا تظهر هنا.'
                                    : 'ستظهر منتجات الصيدلية بعد مراجعتها ونشرها. اختر صيدلية أخرى أو غيّر البحث.',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: gutter),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final columns = (constraints.crossAxisExtent / 260)
                        .floor()
                        .clamp(1, 4);
                    return SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = items[index];
                        return _ShopProductCard(
                          product: product,
                          saved: product.isFavorite,
                          saving: state.savingFavorites.contains(product.id),
                          failed: state.failedFavorites.contains(product.id),
                          onFavorite: () => cubit.toggleFavorite(product),
                        );
                      }, childCount: items.length),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        mainAxisExtent: 340,
                      ),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: state.hasMore
                        ? OutlinedButton(
                            onPressed: state.loading
                                ? null
                                : () => cubit.refresh(more: true),
                            child: Text(
                              _text(context, 'Load more', 'عرض المزيد'),
                            ),
                          )
                        : const SizedBox(height: 12),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _ShopMessage extends StatelessWidget {
  const _ShopMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title, message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Column(
      children: [
        PharmaIcon(
          icon,
          size: 46,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        ?action,
      ],
    ),
  );
}

class _ShopProductCard extends StatelessWidget {
  const _ShopProductCard({
    required this.product,
    required this.saved,
    required this.onFavorite,
    required this.saving,
    required this.failed,
  });
  final StorefrontProduct product;
  final bool saved;
  final bool saving, failed;
  final VoidCallback onFavorite;
  String name(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar'
      ? product.arabicName ?? product.name
      : product.name;
  Widget picture(BuildContext context) => product.imageUrl == null
      ? PharmaIcon(
          Icons.medication_outlined,
          size: 64,
          color: Theme.of(context).colorScheme.primary,
        )
      : Image.network(
          product.imageUrl!,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => PharmaIcon(
            Icons.medication_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
        );
  @override
  Widget build(BuildContext context) => GreenCareMotionSurface(
    semanticLabel: name(context),
    onTap: () => showGreenCareDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name(context)),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 160,
                width: double.infinity,
                child: picture(context),
              ),
              const SizedBox(height: 16),
              if (product.packageSize != null) Text(product.packageSize!),
              PriceLabel(
                regular: product.regular,
                offer: product.offer,
                confirmationLabel: _text(
                  context,
                  'Confirm price with the pharmacist',
                  'أكد السعر مع الصيدلي',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _text(
                  context,
                  'Contact the pharmacy to confirm suitability, availability and purchase.',
                  'تواصل مع الصيدلية لتأكيد ملاءمة المنتج والتوفر والشراء.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_text(context, 'Close', 'إغلاق')),
          ),
        ],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              tooltip: _text(
                context,
                failed
                    ? 'Retry saving favorite'
                    : saved
                    ? 'Remove favorite'
                    : 'Save favorite',
                failed
                    ? 'إعادة محاولة حفظ المفضلة'
                    : saved
                    ? 'إزالة من المفضلة'
                    : 'إضافة للمفضلة',
              ),
              onPressed: saving ? null : onFavorite,
              icon: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : PharmaIcon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      color: saved
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
            ),
          ),
          if (failed)
            Text(
              _text(
                context,
                'Not confirmed. Tap the heart to retry.',
                'لم يتم تأكيد الحفظ. اضغط القلب للمحاولة مجددًا.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          Expanded(child: picture(context)),
          const SizedBox(height: 12),
          Text(
            name(context),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            product.packageSize ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          PriceLabel(
            regular: product.regular,
            offer: product.offer,
            confirmationLabel: _text(
              context,
              'Price needs confirmation',
              'السعر يحتاج تأكيدًا',
            ),
          ),
          Text(
            _text(
              context,
              product.available > 0 ? 'In stock' : 'Currently unavailable',
              product.available > 0 ? 'متوفر' : 'غير متوفر حاليًا',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}
