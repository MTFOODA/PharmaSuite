import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../../pricing/domain/egp_price.dart';
import '../../pricing/presentation/price_label.dart';

enum DemoProduct { care, wellness, bandage }

/// بيانات خيالية محلية لا تمثل مخزوناً حقيقياً أو عرضاً للبيع.
class DemoOrder {
  const DemoOrder({
    required this.number,
    required this.totalMinor,
    required this.items,
    this.unitPriceSnapshots = const {},
  });
  final int number;
  final int totalMinor;
  final int items;
  final Map<DemoProduct, int> unitPriceSnapshots;
}

/// سلة وطلبات تجريبية منعزلة، دون اتصال دفع أو حجز مخزون.
class DemoShoppingState {
  const DemoShoppingState({
    this.cart = const {},
    this.orders = const [],
    this.name = '',
    this.email = '',
    this.address = '',
    this.offers = const {},
  });
  final Map<DemoProduct, int> cart;
  final List<DemoOrder> orders;
  final String name;
  final String email;
  final String address;
  final Map<DemoProduct, PriceOffer> offers;
  int unitPrice(DemoProduct product) =>
      offers[product]?.effectiveAt(DateTime.now()).minor ?? demoPrice(product);

  int get subtotal => cart.entries.fold(
    0,
    (sum, line) => sum + unitPrice(line.key) * line.value,
  );
  int get count => cart.values.fold(0, (sum, quantity) => sum + quantity);
}

/// يغيّر بيانات المعاينة المؤقتة فقط ولا يرسل أي طلب إلى الخادم.
class DemoShoppingCubit extends Cubit<DemoShoppingState> {
  DemoShoppingCubit() : super(const DemoShoppingState());

  /// العرض محلي؛ السعر الأصلي ثابت ولقطة الطلب لا تتغير بعد حفظه.
  void setOffer(DemoProduct product, PriceOffer offer) {
    if (offer.regular.minor != demoPrice(product)) {
      throw const FormatException('Regular price mismatch');
    }
    emit(
      DemoShoppingState(
        cart: state.cart,
        orders: state.orders,
        name: state.name,
        email: state.email,
        address: state.address,
        offers: Map.unmodifiable({...state.offers, product: offer}),
      ),
    );
  }

  void change(DemoProduct product, int delta) {
    final cart = Map<DemoProduct, int>.of(state.cart);
    final quantity = (cart[product] ?? 0) + delta;
    if (quantity < 0 || quantity > 9) return;
    if (quantity == 0) {
      cart.remove(product);
    } else {
      cart[product] = quantity;
    }
    emit(
      DemoShoppingState(
        cart: cart,
        orders: state.orders,
        name: state.name,
        email: state.email,
        address: state.address,
        offers: state.offers,
      ),
    );
  }

  void saveProfile(String name, String email, String address) {
    emit(
      DemoShoppingState(
        cart: state.cart,
        orders: state.orders,
        name: name,
        email: email,
        address: address,
        offers: state.offers,
      ),
    );
  }

  /// يسجل مثالاً محلياً فقط دون دفع أو تأكيد أو إنشاء طلب فعلي.
  void saveDemoOrder() {
    if (state.cart.isEmpty) return;
    final order = DemoOrder(
      number: state.orders.length + 1,
      totalMinor: state.subtotal + 3500,
      items: state.count,
      unitPriceSnapshots: Map.unmodifiable({
        for (final product in state.cart.keys)
          product: state.unitPrice(product),
      }),
    );
    emit(
      DemoShoppingState(
        orders: [order, ...state.orders],
        name: state.name,
        email: state.email,
        address: state.address,
        offers: state.offers,
      ),
    );
  }
}

int demoPrice(DemoProduct product) => switch (product) {
  DemoProduct.care => 12500,
  DemoProduct.wellness => 8500,
  DemoProduct.bandage => 4500,
};

String demoProductName(AppLocalizations s, DemoProduct product) =>
    switch (product) {
      DemoProduct.care => s.demoCareKit,
      DemoProduct.wellness => s.demoWellness,
      DemoProduct.bandage => s.demoBandage,
    };

String _money(int minor) =>
    'EGP ${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';

/// بطاقات منتجات خيالية منفصلة عن المنتجات المرجعية العامة.
class DemoProducts extends StatelessWidget {
  const DemoProducts({required this.cubit, super.key});
  final DemoShoppingCubit cubit;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.demoShopHeading,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(s.demoShopExplanation),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth >= 700
                ? 3
                : constraints.maxWidth >= 340
                ? 2
                : 1;
            final width = (constraints.maxWidth - (count - 1) * 12) / count;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final product in DemoProduct.values)
                  SizedBox(
                    width: width,
                    child: PharmaGlassCard(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 90,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: PharmaIcon(switch (product) {
                                DemoProduct.care => Icons.spa_outlined,
                                DemoProduct.wellness =>
                                  Icons.medical_services_outlined,
                                DemoProduct.bandage => Icons.healing_outlined,
                              }, size: 40),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              demoProductName(s, product),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            BlocBuilder<DemoShoppingCubit, DemoShoppingState>(
                              bloc: cubit,
                              builder: (context, state) => PriceLabel(
                                regular: EgpAmount(demoPrice(product)),
                                offer: state.offers[product],
                                confirmationLabel: s.priceConfirmation,
                              ),
                            ),
                            BlocBuilder<DemoShoppingCubit, DemoShoppingState>(
                              bloc: cubit,
                              builder: (context, state) => OutlinedButton(
                                onPressed: (state.cart[product] ?? 0) < 9
                                    ? () => cubit.change(product, 1)
                                    : null,
                                child: Text(
                                  s.demoAddToCart,
                                  textAlign: TextAlign.center,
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
    );
  }
}

/// يعرض سلة خيالية وملخصاً محسوباً بوحدات نقدية صحيحة.
class DemoCartView extends StatelessWidget {
  const DemoCartView({required this.cubit, required this.onBrowse, super.key});
  final DemoShoppingCubit cubit;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return BlocBuilder<DemoShoppingCubit, DemoShoppingState>(
      bloc: cubit,
      builder: (context, state) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _heading(context, s.cartTitle, s.demoCartIntro),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onBrowse,
              icon: const PharmaIcon(Icons.arrow_back),
              label: Text(s.demoContinueShopping),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 672),
              child: PharmaGlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.demoOrderSummary,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      if (state.cart.isEmpty) Text(s.posEmptyBasket),
                      for (final entry in state.cart.entries)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(demoProductName(s, entry.key)),
                          subtitle: PriceLabel(
                            regular: EgpAmount(demoPrice(entry.key)),
                            offer: state.offers[entry.key],
                            confirmationLabel: s.priceConfirmation,
                          ),
                          trailing: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              IconButton(
                                tooltip: s.posRemove,
                                onPressed: () => cubit.change(entry.key, -1),
                                icon: const PharmaIcon(Icons.remove),
                              ),
                              Text('${entry.value}'),
                              IconButton(
                                tooltip: s.posIncrease,
                                onPressed: entry.value < 9
                                    ? () => cubit.change(entry.key, 1)
                                    : null,
                                icon: const PharmaIcon(Icons.add),
                              ),
                            ],
                          ),
                        ),
                      const Divider(height: 32),
                      _amount(s.demoSubtotal, _money(state.subtotal)),
                      _amount(
                        s.demoDeliveryFee,
                        _money(state.cart.isEmpty ? 0 : 3500),
                      ),
                      _amount(
                        s.demoTotal,
                        _money(
                          state.subtotal + (state.cart.isEmpty ? 0 : 3500),
                        ),
                      ),
                      const SizedBox(height: 16),
                      PharmaGlassButton(
                        onPressed: state.cart.isEmpty
                            ? null
                            : () => showGreenCareDialog<void>(
                                context: context,
                                builder: (_) =>
                                    _DemoCheckoutDialog(cubit: cubit),
                              ),
                        child: Text(s.demoCheckout),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoCheckoutDialog extends StatefulWidget {
  const _DemoCheckoutDialog({required this.cubit});
  final DemoShoppingCubit cubit;
  @override
  State<_DemoCheckoutDialog> createState() => _DemoCheckoutDialogState();
}

class _DemoCheckoutDialogState extends State<_DemoCheckoutDialog> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  String _method = 'cash';

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(s.demoCheckoutTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(s.demoCheckoutNotice),
              const SizedBox(height: 12),
              PharmaGlassInput(
                controller: _address,
                decoration: InputDecoration(labelText: s.demoAddress),
                validator: (value) => value == null || value.trim().isEmpty
                    ? s.requiredField
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                icon: const PharmaIcon(Icons.keyboard_arrow_down),
                initialValue: _method,
                decoration: InputDecoration(labelText: s.demoPaymentMethod),
                items: [
                  DropdownMenuItem(value: 'cash', child: Text(s.demoCash)),
                  DropdownMenuItem(value: 'card', child: Text(s.demoCard)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _method = value);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        PharmaGlassButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            widget.cubit.saveDemoOrder();
            final messenger = ScaffoldMessenger.of(context);
            Navigator.pop(context);
            messenger.showSnackBar(SnackBar(content: Text(s.demoOrderSaved)));
          },
          child: Text(s.demoPlaceOrder),
        ),
      ],
    );
  }
}

/// تعرض أمثلة الطلبات المحلية فقط ولا تدّعي تتبع شحنة فعلية.
class DemoCustomerOrdersView extends StatefulWidget {
  const DemoCustomerOrdersView({required this.cubit, super.key});
  final DemoShoppingCubit cubit;
  @override
  State<DemoCustomerOrdersView> createState() => _DemoCustomerOrdersViewState();
}

class _DemoCustomerOrdersViewState extends State<DemoCustomerOrdersView> {
  DemoOrder? _selected;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return BlocBuilder<DemoShoppingCubit, DemoShoppingState>(
      bloc: widget.cubit,
      builder: (context, state) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _heading(context, s.myOrders, s.demoOrdersIntro),
          const SizedBox(height: 16),
          if (state.orders.isEmpty)
            PharmaGlassCard(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(s.demoNoOrders),
              ),
            ),
          for (final order in state.orders)
            PharmaGlassCard(
              child: ListTile(
                leading: const CircleAvatar(
                  child: PharmaIcon(Icons.shopping_bag_outlined),
                ),
                title: Text('${s.demoOrderNumber} ${order.number}'),
                subtitle: Text(_money(order.totalMinor)),
                trailing: Text(s.demoOrderStatus),
                onTap: () => setState(() => _selected = order),
              ),
            ),
          PharmaGlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.demoTracking,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _selected == null
                        ? s.demoSelectOrder
                        : '${s.demoOrderNumber} ${_selected!.number} · ${s.demoOrderStatus}',
                  ),
                  Text(s.demoCheckoutNotice),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// نموذج محلي لأمثلة الملف الشخصي دون إنشاء حساب أو إرسال بيانات.
class DemoCustomerProfileView extends StatefulWidget {
  const DemoCustomerProfileView({required this.cubit, super.key});
  final DemoShoppingCubit cubit;
  @override
  State<DemoCustomerProfileView> createState() =>
      _DemoCustomerProfileViewState();
}

class _DemoCustomerProfileViewState extends State<DemoCustomerProfileView> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _address;
  bool _notifications = false;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.cubit.state.name);
    _email = TextEditingController(text: widget.cubit.state.email);
    _address = TextEditingController(text: widget.cubit.state.address);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _heading(context, s.profileTitle, s.demoProfileIntro),
        const SizedBox(height: 16),
        PharmaGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.demoCustomerDetails,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth >= 600
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: width,
                          child: TextField(
                            controller: _name,
                            decoration: InputDecoration(labelText: s.demoName),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: TextField(
                            controller: _email,
                            decoration: InputDecoration(labelText: s.demoEmail),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: TextField(
                            controller: _address,
                            decoration: InputDecoration(
                              labelText: s.demoSavedAddress,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PharmaGlassButton(
                    onPressed: () {
                      widget.cubit.saveProfile(
                        _name.text,
                        _email.text,
                        _address.text,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.demoProfileSaved)),
                      );
                    },
                    child: Text(s.saveSettings),
                  ),
                ),
              ],
            ),
          ),
        ),
        PharmaGlassCard(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.preferences,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                CheckboxListTile(
                  value: _notifications,
                  onChanged: (value) =>
                      setState(() => _notifications = value ?? false),
                  title: Text(s.demoNotifications),
                ),
                Text(s.demoProfileIntro),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Widget _heading(BuildContext context, String title, String subtitle) => Column(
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

Widget _amount(String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Row(
    children: [
      Expanded(child: Text(label)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
    ],
  ),
);
