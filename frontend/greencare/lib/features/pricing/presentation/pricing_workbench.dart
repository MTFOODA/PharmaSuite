import 'package:greencare/app/pharma_icon.dart';

import '../../../app/pharma_design.dart';

import 'package:flutter/material.dart';

import '../../../app/greencare_motion.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/egp_price.dart';
import '../domain/pricing_workspace.dart';
import 'pricing_workspace_cubit.dart';
import 'price_label.dart';

/// لوحة واحدة للسعر والدليل والعروض والسجل؛ لا تخلط المرجع المجتمعي بالسعر الرسمي.
class PricingWorkbench extends StatelessWidget {
  const PricingWorkbench({
    required this.repository,
    required this.pharmacyId,
    required this.productId,
    super.key,
  });
  final PricingWorkspaceRepository repository;
  final String pharmacyId, productId;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PricingWorkspaceCubit(repository, pharmacyId, productId)..load(),
    child: const _PricingView(),
  );
}

class _PricingView extends StatelessWidget {
  const _PricingView();
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return BlocConsumer<PricingWorkspaceCubit, PricingWorkspaceState>(
      listener: (context, state) {
        if (state.saved) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.priceChangeSaved)));
        }
      },
      builder: (context, state) {
        final data = state.data;
        return PopScope(
          canPop: !state.saving,
          child: Dialog(
            insetPadding: const EdgeInsets.all(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960, maxHeight: 790),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      12,
                      8,
                      12,
                    ),
                    child: Row(
                      children: [
                        const PharmaIcon(Icons.sell_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            s.pricingWorkspace,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: s.close,
                          onPressed: state.saving
                              ? null
                              : () => Navigator.pop(context),
                          icon: const PharmaIcon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  if (state.loading || state.saving)
                    const LinearProgressIndicator(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        if (state.error != null)
                          PharmaGlassCard(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Text(s.pricingChangeFailed),
                                  TextButton(
                                    onPressed: state.saving
                                        ? null
                                        : context
                                              .read<PricingWorkspaceCubit>()
                                              .retry,
                                    child: Text(s.retry),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (data != null) ...[
                          Text(
                            data.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          if (data.preview)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(s.offerPreviewOnly),
                            ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth >= 680
                                  ? (constraints.maxWidth - 16) / 2
                                  : constraints.maxWidth;
                              return Wrap(
                                spacing: 16,
                                runSpacing: 16,
                                children: [
                                  SizedBox(
                                    width: width,
                                    child: _panel(context, s.pricingEvidence, [
                                      Text(
                                        '${s.providerReferencePrice}: ${data.referenceClaim ?? s.priceConfirmation}',
                                      ),
                                      if (data.referenceClaim != null)
                                        Text(s.unverifiedPriceClaim),
                                      if (data.referenceSourceUrl != null)
                                        SelectableText(
                                          data.referenceSourceUrl!,
                                        ),
                                      const Divider(height: 24),
                                      Text(
                                        '${s.officialPrice}: ${data.official?.display ?? s.priceConfirmation}',
                                      ),
                                      if (data.packageDescription != null)
                                        Text(data.packageDescription!),
                                      Text(
                                        data.canChangePrice
                                            ? s.editableRetailPrice
                                            : s.regulatedPriceLocked,
                                      ),
                                      if (data.evidenceUrl != null)
                                        SelectableText(data.evidenceUrl!),
                                      if (data.reviewedAt != null)
                                        Text(
                                          '${s.lastPriceReview}: ${_utc(data.reviewedAt!)}',
                                        ),
                                    ]),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: _panel(
                                      context,
                                      s.regularSellingPrice,
                                      [
                                        PriceLabel(
                                          regular: data.regular,
                                          confirmationLabel:
                                              s.priceConfirmation,
                                        ),
                                        const SizedBox(height: 12),
                                        FilledButton.tonalIcon(
                                          onPressed:
                                              !state.saving &&
                                                  data.canChangePrice
                                              ? () => _regular(context, data)
                                              : null,
                                          icon: const PharmaIcon(
                                            Icons.edit_outlined,
                                          ),
                                          label: Text(s.updateRegularPrice),
                                        ),
                                        if (data.rule == 'fixed_price' &&
                                            data.official != null)
                                          TextButton(
                                            onPressed: state.saving
                                                ? null
                                                : () => context
                                                      .read<
                                                        PricingWorkspaceCubit
                                                      >()
                                                      .setPrice(data.official!),
                                            child: Text(s.applyOfficialPrice),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                          _panel(context, s.offerSchedule, [
                            Text(s.cairoScheduleNotice),
                            const SizedBox(height: 12),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: PharmaGlassButton.icon(
                                onPressed: !state.saving && data.canCreateOffer
                                    ? () => _offer(context, data)
                                    : null,
                                icon: const PharmaIcon(Icons.add),
                                label: Text(s.createOffer),
                              ),
                            ),
                            if (data.offers.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(s.noOffers),
                              ),
                            for (final offer in data.offers)
                              PharmaGlassCard(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    runSpacing: 8,
                                    spacing: 12,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            offer.price.display,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                          Text(
                                            offer.enabled
                                                ? s.offerEnabled
                                                : s.inactive,
                                          ),
                                          if (offer.startLocal != null)
                                            Text(
                                              '${s.offerStarts}: ${offer.startLocal}',
                                            ),
                                          if (offer.endLocal != null)
                                            Text(
                                              '${s.offerEnds}: ${offer.endLocal}',
                                            ),
                                          if (offer.startUtc != null)
                                            Text(
                                              '${s.offerStarts}: ${_utc(offer.startUtc!)}',
                                            ),
                                          if (offer.endUtc != null)
                                            Text(
                                              '${s.offerEnds}: ${_utc(offer.endUtc!)}',
                                            ),
                                        ],
                                      ),
                                      Wrap(
                                        children: [
                                          TextButton(
                                            onPressed:
                                                !state.saving &&
                                                    data.canCreateOffer
                                                ? () => _offer(
                                                    context,
                                                    data,
                                                    offer,
                                                  )
                                                : null,
                                            child: Text(s.editOffer),
                                          ),
                                          TextButton(
                                            onPressed:
                                                !state.saving && offer.enabled
                                                ? () => _cancel(context, offer)
                                                : null,
                                            child: Text(s.cancelOffer),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ]),
                          const SizedBox(height: 20),
                          _panel(context, s.priceHistory, [
                            if (data.history.isEmpty) Text(s.noPriceHistory),
                            for (final event in data.history)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const PharmaIcon(Icons.history),
                                title: Text(
                                  '${event.action == 'regular_price'
                                      ? s.regularSellingPrice
                                      : event.action == 'offer_disabled'
                                      ? s.cancelOffer
                                      : s.manageOffer}: ${event.detail}',
                                ),
                                subtitle: Text(
                                  '${_utc(event.at)} · ${event.actor}',
                                ),
                              ),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _panel(BuildContext context, String title, List<Widget> children) =>
      PharmaGlassCard(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 14),
              ...children,
            ],
          ),
        ),
      );
  String _utc(DateTime value) =>
      '${value.toUtc().toIso8601String().replaceFirst('T', ' ').substring(0, 16)} UTC';

  Future<void> _regular(BuildContext context, PricingWorkspace data) async {
    final price = await showGreenCareDialog<EgpAmount>(
      context: context,
      builder: (_) => _RegularPriceDialog(regular: data.regular),
    );
    if (context.mounted && price != null) {
      await context.read<PricingWorkspaceCubit>().setPrice(price);
    }
  }

  Future<void> _offer(
    BuildContext context,
    PricingWorkspace data, [
    PricingOfferRecord? existing,
  ]) async {
    final change = await showGreenCareDialog<OfferChange>(
      context: context,
      builder: (_) => _ScheduledOfferDialog(data: data, existing: existing),
    );
    if (context.mounted && change != null) {
      await context.read<PricingWorkspaceCubit>().saveOffer(change);
    }
  }

  Future<void> _cancel(BuildContext context, PricingOfferRecord offer) async {
    final s = AppLocalizations.of(context)!;
    final confirm = await showGreenCareDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.cancelOffer),
        content: Text(s.cancelOfferConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          PharmaGlassButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.cancelOffer),
          ),
        ],
      ),
    );
    if (context.mounted && confirm == true) {
      await context.read<PricingWorkspaceCubit>().saveOffer(
        OfferChange(id: offer.id, price: offer.price, enabled: false),
      );
    }
  }
}

/// تظل وحدة النص حية حتى ينتهي انتقال إغلاق النافذة وتُزال من الشجرة.
class _RegularPriceDialog extends StatefulWidget {
  const _RegularPriceDialog({required this.regular});
  final EgpAmount regular;
  @override
  State<_RegularPriceDialog> createState() => _RegularPriceDialogState();
}

class _RegularPriceDialogState extends State<_RegularPriceDialog> {
  final _key = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.regular.decimal);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(s.updateRegularPrice),
      content: Form(
        key: _key,
        child: PharmaGlassInput(
          controller: _controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: s.regularSellingPrice),
          validator: (value) {
            try {
              EgpAmount.parse(value ?? '');
              return null;
            } on FormatException {
              return s.invalidAmount;
            }
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        PharmaGlassButton(
          onPressed: () {
            if (_key.currentState!.validate()) {
              Navigator.pop(context, EgpAmount.parse(_controller.text));
            }
          },
          child: Text(s.savePriceChange),
        ),
      ],
    );
  }
}

class _ScheduledOfferDialog extends StatefulWidget {
  const _ScheduledOfferDialog({required this.data, this.existing});
  final PricingWorkspace data;
  final PricingOfferRecord? existing;
  @override
  State<_ScheduledOfferDialog> createState() => _ScheduledOfferDialogState();
}

class _ScheduledOfferDialogState extends State<_ScheduledOfferDialog> {
  final _key = GlobalKey<FormState>();
  late final _value = TextEditingController(
    text: widget.existing?.price.decimal ?? '',
  );
  late final _start = TextEditingController(
    text: widget.existing?.startLocal ?? '',
  );
  late final _end = TextEditingController(
    text: widget.existing?.endLocal ?? '',
  );
  String _mode = 'price';
  EgpAmount? _preview;
  @override
  void initState() {
    super.initState();
    _preview = widget.existing?.price;
  }

  EgpAmount _amount() {
    final input = EgpAmount.parse(_value.text);
    return switch (_mode) {
      'fixed' => EgpAmount(widget.data.regular.minor - input.minor),
      'percent' => PriceOffer.percentagePrice(widget.data.regular, input.minor),
      _ => input,
    };
  }

  @override
  void dispose() {
    _value.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.existing == null ? s.createOffer : s.editOffer),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.cairoScheduleNotice),
                if (widget.existing?.startUtc != null)
                  Text(s.confirmCairoSchedule),
                const SizedBox(height: 12),
                Text(
                  '${s.regularSellingPrice}: ${widget.data.regular.display}',
                ),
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
                PharmaGlassInput(
                  controller: _value,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: s.offerValue),
                  onChanged: (_) {
                    try {
                      final amount = _amount();
                      PriceOffer(
                        regular: widget.data.regular,
                        promotional: amount,
                      );
                      setState(() => _preview = amount);
                    } on FormatException {
                      setState(() => _preview = null);
                    }
                  },
                  validator: (_) {
                    try {
                      PriceOffer(
                        regular: widget.data.regular,
                        promotional: _amount(),
                      );
                      return null;
                    } on FormatException {
                      return s.invalidOffer;
                    }
                  },
                ),
                const SizedBox(height: 12),
                PharmaGlassInput(
                  controller: _start,
                  decoration: InputDecoration(
                    labelText: s.offerStarts,
                    hintText: 'YYYY-MM-DD HH:mm',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return widget.existing?.startUtc != null
                          ? s.requiredField
                          : null;
                    }
                    try {
                      parseCairoInput(value!);
                      return null;
                    } on FormatException {
                      return s.invalidSchedule;
                    }
                  },
                ),
                const SizedBox(height: 12),
                PharmaGlassInput(
                  controller: _end,
                  decoration: InputDecoration(
                    labelText: s.offerEnds,
                    hintText: 'YYYY-MM-DD HH:mm',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return widget.existing?.endUtc != null
                          ? s.requiredField
                          : null;
                    }
                    try {
                      final end = parseCairoInput(value!);
                      if (_start.text.trim().isNotEmpty &&
                          !end.isAfter(parseCairoInput(_start.text))) {
                        return s.invalidSchedule;
                      }
                      return null;
                    } on FormatException {
                      return s.invalidSchedule;
                    }
                  },
                ),
                const SizedBox(height: 16),
                PriceLabel(
                  regular: widget.data.regular,
                  offer: _preview == null
                      ? null
                      : PriceOffer(
                          regular: widget.data.regular,
                          promotional: _preview!,
                        ),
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
            if (_key.currentState!.validate()) {
              Navigator.pop(
                context,
                OfferChange(
                  id: widget.existing?.id,
                  price: _amount(),
                  startLocal: _start.text.trim().isEmpty
                      ? null
                      : _start.text.trim(),
                  endLocal: _end.text.trim().isEmpty ? null : _end.text.trim(),
                ),
              );
            }
          },
          child: Text(s.savePriceChange),
        ),
      ],
    );
  }
}
