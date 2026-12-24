import 'package:greencare/app/pharma_icon.dart';
import 'package:flutter/material.dart';

import '../../../app/pharma_design.dart';
import '../../../app/request_id.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory.dart';

/// نقل دفعة فعلية دون تغيير مجموعها؛ الطلب المكرر يحتفظ بالمفتاح نفسه.
class StockTransferDialog extends StatefulWidget {
  const StockTransferDialog({
    required this.repository,
    required this.pharmacyId,
    required this.item,
    super.key,
  });
  final StockTransferRepository repository;
  final String pharmacyId;
  final InventoryItem item;
  @override
  State<StockTransferDialog> createState() => _StockTransferDialogState();
}

class _StockTransferDialogState extends State<StockTransferDialog> {
  final _form = GlobalKey<FormState>(),
      _quantity = TextEditingController(text: '1');
  final _request = newRequestId();
  late final Future<List<StockTarget>> _targets = widget.repository.targets(
    widget.pharmacyId,
  );
  StockTarget? _destination;
  bool _busy = false, _uncertain = false;
  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(ar ? 'نقل المخزون' : 'Transfer stock'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    ar
                        ? widget.item.nameArabic ?? widget.item.nameEnglish
                        : widget.item.nameEnglish,
                  ),
                  Text(
                    '${widget.item.lotNumber} · ${widget.item.locationName}',
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder(
                    future: _targets,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Text(
                          ar
                              ? 'تعذر تحميل المواضع. أغلق وأعد المحاولة.'
                              : 'Could not load destinations. Close and retry.',
                        );
                      }
                      if (!snapshot.hasData) {
                        return const LinearProgressIndicator();
                      }
                      final targets = snapshot.data!
                          .where((e) => e.id != widget.item.storagePositionId)
                          .toList();
                      return DropdownButtonFormField<String>(
                        icon: const PharmaIcon(Icons.keyboard_arrow_down),
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: ar ? 'الموضع المستهدف' : 'Destination',
                        ),
                        items: [
                          for (final target in targets)
                            DropdownMenuItem(
                              value: target.id,
                              child: Text(
                                target.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _busy || _uncertain
                            ? null
                            : (id) => _destination = targets
                                  .where((e) => e.id == id)
                                  .firstOrNull,
                        validator: (id) => id == null
                            ? (ar ? 'اختر موضعاً' : 'Choose a position')
                            : null,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  PharmaGlassInput(
                    controller: _quantity,
                    enabled: !_busy && !_uncertain,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: ar ? 'الكمية' : 'Quantity',
                    ),
                    validator: (value) {
                      final count = int.tryParse(value ?? '');
                      return count == null ||
                              count <= 0 ||
                              count > widget.item.availableQuantity
                          ? (ar
                                ? 'الكمية تتجاوز المتاح أو غير صحيحة.'
                                : 'Quantity is invalid or exceeds availability.')
                          : null;
                    },
                  ),
                  if (_uncertain)
                    Text(
                      ar
                          ? 'النتيجة غير مؤكدة. أعد نفس الطلب قبل إجراء حركة أخرى.'
                          : 'Result uncertain. Retry this request before another movement.',
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          PharmaGlassButton(
            onPressed: _busy
                ? null
                : () async {
                    if (!_form.currentState!.validate() ||
                        _destination == null) {
                      return;
                    }
                    setState(() => _busy = true);
                    try {
                      await widget.repository.transfer(
                        widget.pharmacyId,
                        _request,
                        widget.item.balanceId!,
                        _destination!,
                        int.parse(_quantity.text),
                      );
                      if (context.mounted) Navigator.pop(context, true);
                    } on Exception {
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _uncertain = true;
                        });
                      }
                    }
                  },
            child: Text(
              _busy
                  ? (ar ? 'جارٍ النقل…' : 'Transferring…')
                  : _uncertain
                  ? (ar ? 'إعادة نفس الطلب' : 'Retry same request')
                  : (ar ? 'تأكيد النقل' : 'Confirm transfer'),
            ),
          ),
        ],
      ),
    );
  }
}
