import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/management_navigation.dart';
import '../../../l10n/app_localizations.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../inventory/data/inventory_repository.dart';
import '../../inventory/domain/inventory.dart';

/// يحتفظ بالسلة الخيالية محلياً فقط ولا ينفذ مبيعات أو يحجز مخزوناً.
class DemoBasketCubit extends Cubit<Map<InventoryItem, int>> {
  DemoBasketCubit() : super(const {});

  /// يقيّد الكمية بالرصيد المعروض في بيانات المعاينة.
  void increase(InventoryItem item) {
    final current = state[item] ?? 0;
    if (current < item.availableQuantity) {
      emit({...state, item: current + 1});
    }
  }

  /// يزيل وحدة أو يحذف السطر عند وصوله إلى الصفر.
  void decrease(InventoryItem item) {
    final current = state[item] ?? 0;
    if (current == 0) return;
    final updated = Map<InventoryItem, int>.of(state);
    if (current == 1) {
      updated.remove(item);
    } else {
      updated[item] = current - 1;
    }
    emit(updated);
  }
}

/// يعرض نقطة البيع التجريبية دون تفعيل الدفع أو إصدار الإيصالات.
class DemoPosPage extends StatefulWidget {
  const DemoPosPage({
    required this.session,
    required this.repository,
    required this.basket,
    super.key,
  });

  final DevSession session;
  final InventoryRepository repository;
  final DemoBasketCubit basket;

  @override
  State<DemoPosPage> createState() => _DemoPosPageState();
}

class _DemoPosPageState extends State<DemoPosPage> {
  late Future<List<InventoryItem>> _products;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _products = widget.repository.listItems(
      widget.session.pharmacyId,
      widget.session.accessToken,
      offset: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return _PreviewShell(
      session: widget.session,
      section: ManagementSection.pos,
      title: strings.posTitle,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth = constraints.maxWidth - 40;
          final split = contentWidth >= 700;
          final productWidth = split ? contentWidth * .62 - 8 : contentWidth;
          final basketWidth = split ? contentWidth * .38 - 8 : contentWidth;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PageHeading(
                  title: strings.posTitle,
                  subtitle: strings.posSubtitle,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: productWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            decoration: InputDecoration(
                              prefixIcon: const PharmaIcon(Icons.search),
                              labelText: strings.posSearch,
                            ),
                            onChanged: (value) => setState(
                              () => _query = value.trim().toLowerCase(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          FutureBuilder<List<InventoryItem>>(
                            future: _products,
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return Column(
                                  children: [
                                    Text(strings.posLoadFailed),
                                    TextButton(
                                      onPressed: () => setState(_load),
                                      child: Text(strings.retry),
                                    ),
                                  ],
                                );
                              }
                              if (!snapshot.hasData) {
                                return const PharmaSkeletonPage();
                              }
                              final items = snapshot.data!
                                  .where(
                                    (item) =>
                                        item.nameEnglish.toLowerCase().contains(
                                          _query,
                                        ) ||
                                        (item.nameArabic?.contains(_query) ??
                                            false) ||
                                        (item.lotNumber?.toLowerCase().contains(
                                              _query,
                                            ) ??
                                            false),
                                  )
                                  .toList();
                              if (items.isEmpty) {
                                return Text(strings.posNoResults);
                              }
                              final columns = productWidth >= 600
                                  ? 3
                                  : productWidth >= 320
                                  ? 2
                                  : 1;
                              final width =
                                  (productWidth - (columns - 1) * 12) / columns;
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  for (final item in items)
                                    SizedBox(
                                      width: width,
                                      child: PharmaGlassCard(
                                        margin: EdgeInsets.zero,
                                        clipBehavior: Clip.antiAlias,
                                        child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Container(
                                                height: 100,
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: PharmaIcon(
                                                  Icons.medication_outlined,
                                                  size: 44,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primary,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                arabic
                                                    ? item.nameArabic ??
                                                          item.nameEnglish
                                                    : item.nameEnglish,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                '${strings.posAvailable}: ${item.availableQuantity}',
                                              ),
                                              Text(
                                                '${strings.sellingPrice}: ${item.sellingPrice}',
                                              ),
                                              const SizedBox(height: 8),
                                              BlocBuilder<
                                                DemoBasketCubit,
                                                Map<InventoryItem, int>
                                              >(
                                                bloc: widget.basket,
                                                builder: (context, basket) =>
                                                    OutlinedButton(
                                                      onPressed:
                                                          (basket[item] ?? 0) <
                                                              item.availableQuantity
                                                          ? () => widget.basket
                                                                .increase(item)
                                                          : null,
                                                      child: Text(
                                                        strings.posAdd,
                                                        textAlign:
                                                            TextAlign.center,
                                                      ),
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
                    ),
                    SizedBox(
                      width: basketWidth,
                      child: PharmaGlassCard(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child:
                              BlocBuilder<
                                DemoBasketCubit,
                                Map<InventoryItem, int>
                              >(
                                bloc: widget.basket,
                                builder: (context, basket) => Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      strings.posBasket,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 16),
                                    if (basket.isEmpty)
                                      Text(strings.posEmptyBasket),
                                    for (final entry in basket.entries)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            arabic
                                                ? entry.key.nameArabic ??
                                                      entry.key.nameEnglish
                                                : entry.key.nameEnglish,
                                          ),
                                          Row(
                                            children: [
                                              IconButton(
                                                tooltip: strings.posRemove,
                                                onPressed: () => widget.basket
                                                    .decrease(entry.key),
                                                icon: const PharmaIcon(
                                                  Icons.remove_circle_outline,
                                                ),
                                              ),
                                              Text('${entry.value}'),
                                              IconButton(
                                                tooltip: strings.posIncrease,
                                                onPressed:
                                                    entry.value <
                                                        entry
                                                            .key
                                                            .availableQuantity
                                                    ? () => widget.basket
                                                          .increase(entry.key)
                                                    : null,
                                                icon: const PharmaIcon(
                                                  Icons.add_circle_outline,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    const Divider(height: 32),
                                    Text(strings.posPaymentUnavailable),
                                  ],
                                ),
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

enum _OrderStatus {
  all,
  newOrder,
  confirmed,
  preparing,
  delivery,
  delivered,
  cancelled,
}

/// يعرض أمثلة طلبات مجهولة مع ترشيح وتفاصيل دون تنفيذ تغييرات فعلية.
class DemoOrdersPage extends StatefulWidget {
  const DemoOrdersPage({required this.session, super.key});

  final DevSession session;

  @override
  State<DemoOrdersPage> createState() => _DemoOrdersPageState();
}

class _DemoOrdersPageState extends State<DemoOrdersPage> {
  _OrderStatus _status = _OrderStatus.all;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final orders =
        [
              (name: strings.ordersExampleOne, status: _OrderStatus.newOrder),
              (name: strings.ordersExampleTwo, status: _OrderStatus.preparing),
            ]
            .where(
              (order) => _status == _OrderStatus.all || _status == order.status,
            )
            .toList();
    String statusLabel(_OrderStatus status) => switch (status) {
      _OrderStatus.all => strings.ordersAll,
      _OrderStatus.newOrder => strings.ordersNew,
      _OrderStatus.confirmed => strings.ordersConfirmed,
      _OrderStatus.preparing => strings.ordersPreparing,
      _OrderStatus.delivery => strings.ordersDelivery,
      _OrderStatus.delivered => strings.ordersDelivered,
      _OrderStatus.cancelled => strings.ordersCancelled,
    };
    return _PreviewShell(
      session: widget.session,
      section: ManagementSection.orders,
      title: strings.ordersTitle,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final split = constraints.maxWidth >= 740;
          final width = split
              ? (constraints.maxWidth - 56) / 2
              : constraints.maxWidth - 40;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PageHeading(
                  title: strings.ordersTitle,
                  subtitle: strings.ordersSubtitle,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<_OrderStatus>(
                  icon: const PharmaIcon(Icons.keyboard_arrow_down),
                  initialValue: _status,
                  decoration: InputDecoration(labelText: strings.ordersStatus),
                  items: [
                    for (final status in _OrderStatus.values)
                      DropdownMenuItem(
                        value: status,
                        child: Text(statusLabel(status)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _status = value);
                  },
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: width,
                      child: Column(
                        children: [
                          if (orders.isEmpty) Text(strings.ordersNone),
                          for (final order in orders)
                            PharmaGlassCard(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  child: PharmaIcon(
                                    Icons.shopping_bag_outlined,
                                  ),
                                ),
                                title: Text(
                                  order.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(strings.ordersFictional),
                                trailing: Text(statusLabel(order.status)),
                                onTap: () => showGreenCareDialog<void>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text(strings.ordersDetails),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(order.name),
                                        Text(statusLabel(order.status)),
                                        const SizedBox(height: 16),
                                        Text(strings.ordersNoAction),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text(strings.close),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: PharmaGlassCard(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.ordersReview,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 8),
                              Text(strings.ordersReviewNotice),
                              const SizedBox(height: 24),
                              Center(child: Text(strings.ordersReviewEmpty)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      Text(subtitle),
    ],
  );
}

class _PreviewShell extends StatelessWidget {
  const _PreviewShell({
    required this.session,
    required this.section,
    required this.title,
    required this.child,
  });
  final DevSession session;
  final ManagementSection section;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      bottomNavigationBar: wide
          ? null
          : ManagementNavigation(
              session: session,
              section: section,
              desktop: false,
            ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              ManagementNavigation(
                session: session,
                section: section,
                desktop: true,
              ),
            Expanded(
              child: Column(
                children: [
                  ManagementTopBar(title: title),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
