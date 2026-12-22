import 'package:greencare/app/pharma_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/greencare_motion.dart';
import '../../../app/management_navigation.dart';
import '../../../app/pharma_design.dart';
import '../../../app/pharmasuite_brand.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../../pricing/domain/egp_price.dart';
import '../domain/pharmacy_operations.dart';
import 'operations_cubit.dart';
import 'workspace_record_cards.dart';

String operationText(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

/// هيكل واحد للوحة والتقارير والطلبات والتنبيهات، بقيم مسترجعة من Supabase حصراً.
class PharmacyWorkspacePage extends StatelessWidget {
  const PharmacyWorkspacePage({
    required this.session,
    required this.repository,
    this.section = ManagementSection.dashboard,
    super.key,
  });
  final DevSession session;
  final PharmacyOperationsRepository repository;
  final ManagementSection section;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => WorkspaceCubit(repository, session.pharmacyId)..load(),
    child: OperationsScaffold(
      session: session,
      section: section,
      child: BlocBuilder<WorkspaceCubit, WorkspaceState>(
        builder: (context, state) {
          String t(String en, String ar) => operationText(context, en, ar);
          if (state.loading) return const PharmaSkeletonPage();
          if (state.error || state.snapshot == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t(
                      'Could not load pharmacy data.',
                      'تعذر تحميل بيانات الصيدلية.',
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.read<WorkspaceCubit>().load(),
                    child: Text(t('Retry', 'إعادة المحاولة')),
                  ),
                ],
              ),
            );
          }
          final data = state.snapshot!,
              orders = data.rows('recent_orders'),
              alerts = data.rows('alerts');
          return RefreshIndicator(
            onRefresh: () => context.read<WorkspaceCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title(context, section),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        Text(
                          t(
                            'A clear view of your pharmacy operations.',
                            'صورة واضحة عن حركة الصيدلية.',
                          ),
                        ),
                      ],
                    ),
                    if (section == ManagementSection.dashboard)
                      PharmaGlassButton.icon(
                        onPressed: () => context.go('/pos', extra: session),
                        icon: const PharmaIcon(Icons.add),
                        label: Text(t('New sale', 'عملية بيع جديدة')),
                      ),
                    DropdownButton<int>(
                      icon: const PharmaIcon(Icons.keyboard_arrow_down),
                      value: state.days,
                      items: [
                        for (final day in [7, 30, 90])
                          DropdownMenuItem(
                            value: day,
                            child: Text(t('Last $day days', 'آخر $day يوم')),
                          ),
                      ],
                      onChanged: (days) {
                        if (days != null) {
                          context.read<WorkspaceCubit>().load(days);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (data.count('demo_products') > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: PharmaGlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          t(
                            'Training inventory is labelled DEMO. Synthetic prices, batches and sales are not commercial facts. Demo revenue is separate.',
                            'المخزون التدريبي موسوم DEMO. الأسعار والدفعات والعمليات مصطنعة، والإيراد التجريبي منفصل عن التجاري.',
                          ),
                        ),
                      ),
                    ),
                  ),
                if (section == ManagementSection.dashboard) ...[
                  PharmaGlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t(
                                    'PHARMACY OVERVIEW',
                                    'نظرة عامة على الصيدلية',
                                  ),
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  Localizations.localeOf(context)
                                                  .languageCode ==
                                              'ar' &&
                                          data.text('name_ar').isNotEmpty
                                      ? data.text('name_ar')
                                      : data.text('name'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  t(
                                    'Stock, sales and storage — reconciled at source.',
                                    'مخزون ومبيعات وأماكن تخزين مرتبطة بقاعدة البيانات.',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const PharmaSuiteBrand(size: 64, showName: false),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, c) => Wrap(
                      key: const ValueKey('workspace-metrics'),
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final item in <(String, String, IconData)>[
                          (
                            t('Commercial revenue', 'الإيراد التجاري'),
                            data.amount('revenue').display,
                            Icons.payments_outlined,
                          ),
                          (
                            t('Training revenue', 'الإيراد التجريبي'),
                            data.amount('demo_revenue').display,
                            Icons.science_outlined,
                          ),
                          (
                            t('Inventory units', 'وحدات المخزون'),
                            '${data.count('units')}',
                            Icons.inventory_2_outlined,
                          ),
                          (
                            t('Recorded orders', 'الطلبات المسجلة'),
                            '${data.count('orders')}',
                            Icons.shopping_bag_outlined,
                          ),
                        ])
                          SizedBox(
                            width: c.maxWidth >= 1000
                                ? (c.maxWidth - 36) / 4
                                : (c.maxWidth - 12) / 2,
                            child: PharmaEntrance(
                              index: item.$3.codePoint % 4,
                              child: PharmaGlassCard(
                                margin: EdgeInsets.zero,
                                child: Padding(
                                  padding: EdgeInsets.all(
                                    c.maxWidth < 550 ? 14 : 20,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      PharmaIcon(
                                        item.$3,
                                        size: 32,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                      const SizedBox(height: 12),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 38,
                                        ),
                                        child: Text(
                                          item.$1,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: Text(
                                          item.$2,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                if (section == ManagementSection.dashboard ||
                    section == ManagementSection.reports) ...[
                  SalesOverviewCard(data: data),
                  const SizedBox(height: 20),
                  if (section == ManagementSection.reports)
                    PharmaGlassTable(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            for (final row in data.rows('series'))
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Wrap(
                                  spacing: 20,
                                  runSpacing: 8,
                                  children: [
                                    Text('${row['date']}'),
                                    Text(
                                      '${t('Commercial', 'تجاري')}: ${EgpAmount.parse(row['revenue'].toString()).display}',
                                    ),
                                    Text(
                                      '${t('DEMO', 'تجريبي')}: ${EgpAmount.parse(row['demo_revenue'].toString()).display}',
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
                if (section == ManagementSection.dashboard ||
                    section == ManagementSection.alerts) ...[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        t('Stock alerts', 'تنبيهات المخزون'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton(
                        key: const ValueKey('see-all-alerts'),
                        onPressed: () => context.go('/alerts', extra: session),
                        child: Text(t('See more', 'عرض المزيد')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (alerts.isEmpty)
                    _empty(
                      context,
                      t('No stock alerts.', 'لا توجد تنبيهات مخزون.'),
                    ),
                  for (final alert in alerts.take(3))
                    WorkspaceAlertCard(alert: alert),
                  const SizedBox(height: 20),
                ],
                if (section == ManagementSection.dashboard ||
                    section == ManagementSection.orders) ...[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        t(
                          'Recent orders and receipts',
                          'آخر الطلبات والإيصالات',
                        ),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton(
                        key: const ValueKey('see-all-orders'),
                        onPressed: () => context.go('/orders', extra: session),
                        child: Text(t('See more', 'عرض المزيد')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (orders.isEmpty)
                    _empty(
                      context,
                      t('No orders recorded.', 'لم تُسجل طلبات.'),
                    ),
                  for (final order in orders.take(3))
                    WorkspaceOrderCard(
                      order: order,
                      onReceipt: (receipt) => showReceipt(context, receipt),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}

String _name(BuildContext context, Map<String, dynamic> row) =>
    Localizations.localeOf(context).languageCode == 'ar'
    ? (row['name_ar'] ?? row['name_en']).toString()
    : row['name_en'].toString();
Widget _empty(BuildContext context, String text) => PharmaGlassCard(
  child: Padding(padding: const EdgeInsets.all(24), child: Text(text)),
);
String _title(BuildContext context, ManagementSection section) => operationText(
  context,
  switch (section) {
    ManagementSection.pos => 'Point of Sale',
    ManagementSection.orders => 'Orders',
    ManagementSection.reports => 'Reports',
    ManagementSection.alerts => 'Stock Alerts',
    ManagementSection.settings => 'Settings',
    ManagementSection.staff => 'Staff',
    _ => 'Dashboard',
  },
  switch (section) {
    ManagementSection.pos => 'نقطة البيع',
    ManagementSection.orders => 'الطلبات',
    ManagementSection.reports => 'التقارير',
    ManagementSection.alerts => 'تنبيهات المخزون',
    ManagementSection.settings => 'الإعدادات',
    ManagementSection.staff => 'الفريق',
    _ => 'لوحة التحكم',
  },
);

/// يحافظ على Sidebar وBottom navigation المعتمدين على كل الصفحات التشغيلية.
class OperationsScaffold extends StatelessWidget {
  const OperationsScaffold({
    required this.session,
    required this.section,
    required this.child,
    super.key,
  });
  final DevSession session;
  final ManagementSection section;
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
                  ManagementTopBar(title: _title(context, section)),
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

class SalesOverviewCard extends StatefulWidget {
  const SalesOverviewCard({required this.data, super.key});
  final WorkspaceSnapshot data;
  @override
  State<SalesOverviewCard> createState() => _SalesOverviewCardState();
}

class _SalesOverviewCardState extends State<SalesOverviewCard> {
  bool _demo = false;
  @override
  Widget build(BuildContext context) {
    String t(String en, String ar) => operationText(context, en, ar);
    final points = widget.data
        .rows('series')
        .map(
          (r) =>
              EgpAmount.parse(r[_demo ? 'demo_revenue' : 'revenue'].toString())
                  .minor,
        )
        .toList();
    final color = Theme.of(context).colorScheme.primary;
    return PharmaGlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  t('Sales overview', 'نظرة على المبيعات'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                SegmentedButton<bool>(
                  selectedIcon: const PharmaIcon(Icons.check_circle_outline),
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(t('Commercial', 'تجاري')),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(t('Training', 'تجريبي')),
                    ),
                  ],
                  selected: {_demo},
                  onSelectionChanged: (value) =>
                      setState(() => _demo = value.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              widget.data.amount(_demo ? 'demo_revenue' : 'revenue').display,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            Semantics(
              label: t(
                'Daily revenue chart. Values are listed in Reports.',
                'رسم الإيراد اليومي. القيم التفصيلية في التقارير.',
              ),
              child: SizedBox(
                height: 180,
                width: double.infinity,
                child: CustomPaint(
                  painter: _SalesPainter(
                    points,
                    color,
                    Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
            ),
            if (points.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.data.rows('series').first['date'].toString()),
                  Text(widget.data.rows('series').last['date'].toString()),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SalesPainter extends CustomPainter {
  _SalesPainter(this.values, this.color, this.grid);
  final List<int> values;
  final Color color, grid;
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), stroke);
    }
    if (values.isEmpty) return;
    final max = values.fold<int>(1, (v, n) => v > n ? v : n), path = Path();
    for (var i = 0; i < values.length; i++) {
      // الأعداد العائمة هنا للهندسة البصرية فقط؛ القيم المالية الأصلية بالقرش.
      final x = values.length == 1 ? 0.0 : size.width * i / (values.length - 1),
          y = size.height - 12 - (values[i] / max) * (size.height - 24);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .28), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _SalesPainter old) =>
      old.values != values || old.color != color || old.grid != grid;
}

Future<void> showReceipt(
  BuildContext context,
  Map<String, dynamic> receipt,
) => showGreenCareDialog<void>(
  context: context,
  builder: (context) {
    String t(String en, String ar) => operationText(context, en, ar);
    return AlertDialog(
      title: Text(t('Receipt', 'إيصال')),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PharmaSuiteBrand(size: 40),
              const SizedBox(height: 16),
              if (receipt['is_demo'] == true)
                Text(
                  t(
                    'TRAINING ONLY — no real payment',
                    'للتدريب فقط — دون تحصيل مالي حقيقي',
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              SelectableText('${receipt['order_id']}'),
              Text('${receipt['created_at']}'),
              const Divider(height: 24),
              for (final raw in receipt['lines'] as List? ?? const []) ...[
                Text(_name(context, Map<String, dynamic>.from(raw as Map))),
                Text(
                  '${raw['quantity']} × ${EgpAmount.parse(raw['unit_price'].toString()).display}',
                ),
                Text(
                  '${t('Regular', 'العادي')}: ${raw['regular_price']} · ${t('Discount', 'الخصم')}: ${raw['discount']}',
                ),
                const SizedBox(height: 12),
              ],
              const Divider(),
              Text(
                '${t('Total', 'الإجمالي')}: ${EgpAmount.parse(receipt['total'].toString()).display}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                '${t('Cash', 'النقدي')}: ${receipt['cash']} · ${t('Change', 'الباقي')}: ${receipt['change']} EGP',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('Close', 'إغلاق')),
        ),
      ],
    );
  },
);
