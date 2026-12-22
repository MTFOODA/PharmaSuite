import 'package:greencare/app/pharma_icon.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/pharma_design.dart';
import '../../../app/greencare_motion.dart';
import '../../../app/management_navigation.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../domain/pharmacy_operations.dart';
import 'operations_cubit.dart';
import 'pharmacy_workspace_page.dart';

/// سلة POS فعلية: التحقق النهائي والخصم وFEFO والإيصال في معاملة واحدة على الخادم.
class PharmacyPosPage extends StatelessWidget {
  const PharmacyPosPage({
    required this.session,
    required this.repository,
    super.key,
  });
  final DevSession session;
  final PharmacyOperationsRepository repository;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PosCubit(repository, session.pharmacyId)..search(),
    child: OperationsScaffold(
      session: session,
      section: ManagementSection.pos,
      child: const _PosView(),
    ),
  );
}

class _PosView extends StatefulWidget {
  const _PosView();
  @override
  State<_PosView> createState() => _PosViewState();
}

class _PosViewState extends State<_PosView> {
  final _query = TextEditingController();
  Timer? _debounce;
  @override
  void dispose() {
    _query.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<PosCubit, PosState>(
    listenWhen: (old, next) =>
        old.receipt != next.receipt && next.receipt != null,
    listener: (context, state) async {
      await showReceipt(context, state.receipt!);
      if (context.mounted) await context.read<PosCubit>().search();
    },
    builder: (context, state) {
      final cubit = context.read<PosCubit>();
      String t(String en, String ar) => operationText(context, en, ar);
      final disabled = state.busy || state.uncertain;
      final catalog = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t('Point of Sale', 'نقطة البيع'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          PharmaGlassCard(
            child: SwitchListTile(
              title: Text(t('Training mode', 'الوضع التدريبي')),
              subtitle: Text(
                t(
                  'Synthetic stock and prices. No genuine medicine sale or payment.',
                  'مخزون وأسعار مصطنعة. دون بيع دواء أو تحصيل مالي حقيقي.',
                ),
              ),
              value: state.demo,
              onChanged: disabled || state.lines.isNotEmpty
                  ? null
                  : (v) => cubit.search(demo: v),
            ),
          ),
          if (!state.demo)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                t(
                  'Only reviewed, published non-medicine retail products are eligible. Medicine dispensing requires a separate verified review workflow.',
                  'البيع الفعلي متاح فقط للمنتجات غير الدوائية الموثقة والمنشورة. صرف الأدوية يحتاج مسار مراجعة موثقاً منفصلاً.',
                ),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _query,
            enabled: !disabled,
            decoration: InputDecoration(
              prefixIcon: const PharmaIcon(Icons.search),
              labelText: t('Search product or SKU', 'ابحث بالاسم أو SKU'),
            ),
            onChanged: (value) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 250),
                () => cubit.search(query: value),
              );
            },
          ),
          const SizedBox(height: 16),
          if (state.loading) const LinearProgressIndicator(),
          if (!state.loading && state.products.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                t(
                  'No eligible products. Training inventory appears after enabling training mode.',
                  'لا توجد منتجات مؤهلة. فعّل الوضع التدريبي لعرض مخزون التدريب.',
                ),
              ),
            ),
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 700
                  ? 3
                  : c.maxWidth >= 440
                  ? 2
                  : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.products.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 258,
                ),
                itemBuilder: (context, index) {
                  final p = state.products[index],
                      quantity =
                          state.lines
                              .where((l) => l.product.id == p.id)
                              .firstOrNull
                              ?.quantity ??
                          0;
                  return GreenCareMotionSurface(
                    onTap: disabled || quantity >= p.available
                        ? null
                        : () => cubit.quantity(p, quantity + 1),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PharmaIcon(
                                Icons.medication_outlined,
                                size: 32,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const Spacer(),
                              if (p.demo) const Chip(label: Text('DEMO')),
                            ],
                          ),
                          Text(
                            t('Placeholder image', 'صورة توضيحية'),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            Localizations.localeOf(context).languageCode == 'ar'
                                ? p.arabicName
                                : p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            p.sku,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const Spacer(),
                          if (p.regular.minor > p.price.minor)
                            Text(
                              p.regular.display,
                              style: const TextStyle(
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            p.price.display,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${t('Sales floor', 'منطقة البيع')}: ${p.available} · ${t('In basket', 'في السلة')}: $quantity',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          if (state.more)
            TextButton(
              onPressed: state.loading || disabled
                  ? null
                  : () => cubit.search(next: true),
              child: Text(t('Load more', 'عرض المزيد')),
            ),
        ],
      );
      final basket = PharmaGlassCard(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t('Basket', 'السلة'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (state.lines.isEmpty)
                Text(
                  t(
                    'Select products to start a sale.',
                    'اختر المنتجات لبدء العملية.',
                  ),
                ),
              for (final line in state.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? line.product.arabicName
                            : line.product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: t('Decrease', 'تقليل'),
                            onPressed: disabled
                                ? null
                                : () => cubit.quantity(
                                    line.product,
                                    line.quantity - 1,
                                  ),
                            icon: const PharmaIcon(Icons.remove_circle_outline),
                          ),
                          Text('${line.quantity}'),
                          IconButton(
                            tooltip: t('Increase', 'زيادة'),
                            onPressed:
                                disabled ||
                                    line.quantity >= line.product.available
                                ? null
                                : () => cubit.quantity(
                                    line.product,
                                    line.quantity + 1,
                                  ),
                            icon: const PharmaIcon(Icons.add_circle_outline),
                          ),
                          Text(line.product.price.display),
                        ],
                      ),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Text(
                '${t('Total', 'الإجمالي')}: ${state.total.display}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(switch (state.error) {
                    'price_changed' => t(
                      'Prices changed. The basket was recalculated; review it before confirming again.',
                      'تغيرت الأسعار وأُعيد حساب السلة؛ راجعها قبل التأكيد مجددًا.',
                    ),
                    'retry_same_request' => t(
                      'The result is not confirmed. Retry this same request; editing is locked to prevent a duplicate sale.',
                      'النتيجة غير مؤكدة. أعد نفس الطلب؛ تعديل السلة مقفول لمنع تكرار البيع.',
                    ),
                    'insufficient_stock' => t(
                      'Stock changed. Reduce the quantity and retry.',
                      'المخزون تغير. قلل الكمية وأعد المحاولة.',
                    ),
                    _ => t(
                      'Could not complete the operation. Review eligibility or retry.',
                      'تعذر إتمام العملية. راجع الأهلية أو أعد المحاولة.',
                    ),
                  }),
                ),
              PharmaGlassButton(
                onPressed: state.busy || state.lines.isEmpty
                    ? null
                    : cubit.confirm,
                child: state.busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        state.uncertain
                            ? t('Retry same request', 'إعادة نفس الطلب')
                            : state.demo
                            ? t('Record training sale', 'تسجيل عملية تدريبية')
                            : t('Confirm cash sale', 'تأكيد البيع النقدي'),
                      ),
              ),
            ],
          ),
        ),
      );
      return LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: c.maxWidth >= 1100
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: catalog),
                    const SizedBox(width: 20),
                    SizedBox(width: 350, child: basket),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [catalog, const SizedBox(height: 20), basket],
                ),
        ),
      );
    },
  );
}
