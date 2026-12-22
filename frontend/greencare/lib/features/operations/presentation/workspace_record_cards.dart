import 'package:flutter/material.dart';

import '../../../app/pharma_design.dart';
import '../../../app/pharma_icon.dart';
import '../../pricing/domain/egp_price.dart';

String recordText(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

/// نفس البطاقة في المعاينة والقائمة الكاملة؛ لقطة الإيصال تبقى كما حفظها الخادم.
class WorkspaceOrderCard extends StatelessWidget {
  const WorkspaceOrderCard({
    required this.order,
    required this.onReceipt,
    super.key,
  });
  final Map<String, dynamic> order;
  final ValueChanged<Map<String, dynamic>> onReceipt;
  @override
  Widget build(BuildContext context) => PharmaGlassCard(
    child: ListTile(
      leading: const PharmaIcon(Icons.receipt_long_outlined, size: 32),
      title: Text(
        '${recordText(context, 'Receipt', 'إيصال')} #${order['receipt_number'] ?? '—'} · ${order['is_demo'] == true ? 'DEMO' : recordText(context, 'Commercial', 'تجاري')}',
      ),
      subtitle: Text(
        '${order['created_at']} · ${orderStatusLabel(context, order['status']?.toString() ?? '')}',
      ),
      trailing: Text(EgpAmount.parse(order['total'].toString()).display),
      onTap: order['receipt'] == null
          ? null
          : () => onReceipt(Map<String, dynamic>.from(order['receipt'] as Map)),
    ),
  );
}

String orderStatusLabel(BuildContext context, String status) => recordText(
  context,
  switch (status) {
    'confirmed' => 'Confirmed',
    'processing' => 'Processing',
    'dispatched' => 'Dispatched',
    'completed' => 'Completed',
    'cancelled' => 'Cancelled',
    _ => status,
  },
  switch (status) {
    'confirmed' => 'مؤكد',
    'processing' => 'جارٍ التجهيز',
    'dispatched' => 'تم الإرسال',
    'completed' => 'مكتمل',
    'cancelled' => 'ملغي',
    _ => status,
  },
);

class WorkspaceAlertCard extends StatelessWidget {
  const WorkspaceAlertCard({required this.alert, super.key});
  final Map<String, dynamic> alert;
  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return PharmaGlassCard(
      child: ListTile(
        leading: PharmaIcon(
          Icons.warning_amber_rounded,
          color: Theme.of(context).colorScheme.error,
          size: 32,
        ),
        title: Text(
          (ar ? alert['name_ar'] ?? alert['name_en'] : alert['name_en'])
              .toString(),
        ),
        subtitle: Text(
          '${recordText(context, 'Available', 'المتاح')}: ${alert['available']} · ${recordText(context, 'Minimum', 'الحد الأدنى')}: ${alert['minimum_stock']}\n${recordText(context, 'Expiry', 'الصلاحية')}: ${alert['expires_on'] ?? '—'}${alert['sku'] == null ? '' : '\n${alert['sku']}'}',
        ),
        trailing: alert['demo_scenario'] != null
            ? const Chip(label: Text('DEMO'))
            : null,
      ),
    );
  }
}
