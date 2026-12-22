import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/management_navigation.dart';
import '../../../app/pharma_design.dart';
import '../../../app/pharma_icon.dart';
import '../../dev_sessions/domain/dev_session.dart';
import '../domain/pharmacy_operations.dart';
import 'pharmacy_workspace_page.dart';
import 'workspace_record_cards.dart';
import 'workspace_records_cubit.dart';

/// جميع الطلبات/التنبيهات ببحث خادم وفلاتر وصفحات، لا قائمة مقتطعة من لقطة الداشبورد.
class WorkspaceRecordsPage extends StatelessWidget {
  const WorkspaceRecordsPage({
    required this.session,
    required this.repository,
    required this.kind,
    super.key,
  });
  final DevSession session;
  final WorkspaceRecordsRepository repository;
  final String kind;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        WorkspaceRecordsCubit(repository, session.pharmacyId, kind)..load(),
    child: OperationsScaffold(
      session: session,
      section: kind == 'orders'
          ? ManagementSection.orders
          : ManagementSection.alerts,
      child: _RecordsView(kind: kind),
    ),
  );
}

class _RecordsView extends StatefulWidget {
  const _RecordsView({required this.kind});
  final String kind;
  @override
  State<_RecordsView> createState() => _RecordsViewState();
}

class _RecordsViewState extends State<_RecordsView> {
  final _search = TextEditingController();
  Timer? _debounce;
  @override
  void dispose() {
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<WorkspaceRecordsCubit, WorkspaceRecordsState>(
    builder: (context, state) {
      String t(String en, String ar) => recordText(context, en, ar);
      final orders = widget.kind == 'orders',
          cubit = context.read<WorkspaceRecordsCubit>();
      final filters = orders
          ? [
              'all',
              'demo',
              'commercial',
              'confirmed',
              'processing',
              'dispatched',
              'completed',
              'cancelled',
            ]
          : ['all', 'out', 'low', 'expiry', 'demo', 'commercial'];
      String filterName(String value) => switch (value) {
        'all' => t('All', 'الكل'),
        'demo' => t('Training', 'تجريبي'),
        'commercial' => t('Commercial', 'تجاري'),
        'out' => t('Out of stock', 'نفد المخزون'),
        'low' => t('Low stock', 'مخزون منخفض'),
        'expiry' => t('Expiry within 90 days', 'صلاحية خلال ٩٠ يومًا'),
        _ => orderStatusLabel(context, value),
      };
      return RefreshIndicator(
        onRefresh: () => cubit.load(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              orders
                  ? t('All orders', 'كل الطلبات')
                  : t('All stock alerts', 'كل تنبيهات المخزون'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            PharmaGlassCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final search = PharmaGlassInput(
                      controller: _search,
                      maxLength: 200,
                      decoration: InputDecoration(
                        counterText: '',
                        prefixIcon: const PharmaIcon(Icons.search),
                        labelText: orders
                            ? t(
                                'Search receipt, order or product',
                                'ابحث بالإيصال أو الطلب أو المنتج',
                              )
                            : t('Search product or SKU', 'ابحث بالمنتج أو SKU'),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: t('Clear search', 'مسح البحث'),
                                icon: const PharmaIcon(Icons.clear),
                                onPressed: () {
                                  _debounce?.cancel();
                                  _search.clear();
                                  setState(() {});
                                  cubit.load(query: '');
                                },
                              ),
                      ),
                      onChanged: (value) {
                        setState(() {});
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 300),
                          () => cubit.load(query: value),
                        );
                      },
                    );
                    final filter = DropdownButtonFormField<String>(
                      key: ValueKey(state.filter),
                      initialValue: state.filter,
                      isExpanded: true,
                      icon: const PharmaIcon(Icons.keyboard_arrow_down),
                      decoration: InputDecoration(
                        labelText: t('Filter', 'تصفية'),
                      ),
                      items: [
                        for (final f in filters)
                          DropdownMenuItem(
                            value: f,
                            child: Text(
                              filterName(f),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          _debounce?.cancel();
                          cubit.load(query: _search.text, filter: value);
                        }
                      },
                    );
                    return c.maxWidth >= 650
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: search),
                              const SizedBox(width: 16),
                              SizedBox(width: 240, child: filter),
                            ],
                          )
                        : Column(
                            children: [
                              search,
                              const SizedBox(height: 12),
                              filter,
                            ],
                          );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('${t('Results', 'النتائج')}: ${state.total}'),
            const SizedBox(height: 12),
            if (state.loading) const PharmaSkeletonPage(),
            if (state.error)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(t('Could not load records.', 'تعذر تحميل السجلات.')),
                    TextButton(
                      onPressed: () => cubit.load(),
                      child: Text(t('Retry', 'إعادة المحاولة')),
                    ),
                  ],
                ),
              ),
            if (!state.loading && !state.error && state.items.isEmpty)
              PharmaGlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    t('No matching records.', 'لا توجد سجلات مطابقة.'),
                  ),
                ),
              ),
            for (final row in state.items)
              if (orders)
                WorkspaceOrderCard(
                  order: row,
                  onReceipt: (receipt) => showReceipt(context, receipt),
                )
              else
                WorkspaceAlertCard(alert: row),
            if (state.hasMore)
              Align(
                child: PharmaGlassButton(
                  onPressed: state.loadingMore
                      ? null
                      : () => cubit.load(next: true),
                  child: Text(
                    state.loadingMore
                        ? t('Loading…', 'جارٍ التحميل…')
                        : t('Load more', 'عرض المزيد'),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
