import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/egp_price.dart';
import 'price_label.dart';

/// محرر مشترك؛ التحقق التنظيمي والحفظ الفعلي صلاحية خادمية مستقلة عن المعاينة.
class OfferEditorDialog extends StatefulWidget {
  const OfferEditorDialog({required this.regular, this.existing, super.key});
  final EgpAmount regular;
  final PriceOffer? existing;
  @override
  State<OfferEditorDialog> createState() => _OfferEditorDialogState();
}

class _OfferEditorDialogState extends State<OfferEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final _value = TextEditingController(
    text: widget.existing?.promotional.decimal ?? '',
  );
  String _mode = 'price';
  bool _enabled = true;
  PriceOffer? _preview;
  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  PriceOffer _offer() {
    final amount = EgpAmount.parse(_value.text);
    final price = switch (_mode) {
      'fixed' => EgpAmount(widget.regular.minor - amount.minor),
      'percent' => PriceOffer.percentagePrice(widget.regular, amount.minor),
      _ => amount,
    };
    return PriceOffer(
      regular: widget.regular,
      promotional: price,
      enabled: _enabled,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(s.manageOffer),
      content: SizedBox(
        width: 430,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.offerPreviewOnly),
                const SizedBox(height: 16),
                Text('${s.sellingPrice}: ${widget.regular.display}'),
                DropdownButtonFormField<String>(
                  icon: const PharmaIcon(Icons.keyboard_arrow_down),
                  initialValue: _mode,
                  items: [
                    DropdownMenuItem(
                      value: 'price',
                      child: Text(s.promotionalPrice),
                    ),
                    DropdownMenuItem(
                      value: 'fixed',
                      child: Text(s.fixedDiscount),
                    ),
                    DropdownMenuItem(
                      value: 'percent',
                      child: Text(s.percentDiscount),
                    ),
                  ],
                  onChanged: (mode) => setState(() {
                    _mode = mode!;
                    _preview = null;
                  }),
                ),
                const SizedBox(height: 12),
                PharmaGlassInput(
                  controller: _value,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.offerValue),
                  onChanged: (_) {
                    try {
                      setState(() => _preview = _offer());
                    } on FormatException {
                      setState(() => _preview = null);
                    }
                  },
                  validator: (_) {
                    try {
                      _offer();
                      return null;
                    } on FormatException {
                      return s.invalidOffer;
                    }
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.active),
                  value: _enabled,
                  onChanged: (value) => setState(() {
                    _enabled = value;
                    try {
                      _preview = _offer();
                    } on FormatException {
                      _preview = null;
                    }
                  }),
                ),
                const SizedBox(height: 12),
                PriceLabel(
                  regular: widget.regular,
                  offer: _preview,
                  confirmationLabel: s.priceConfirmation,
                ),
              ],
            ),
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
            if (_form.currentState!.validate()) {
              Navigator.pop(context, _offer());
            }
          },
          child: Text(s.saveDraft),
        ),
      ],
    );
  }
}
