import 'package:flutter/cupertino.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  List<CashierSettlement> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await FrappeClient.instance.getSettlements();
      if (mounted) setState(() => _items = list);
    } on FrappeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openSettleModal(CashierSettlement item) async {
    final cashCtrl = TextEditingController(
      text: item.expectedCash.toStringAsFixed(2),
    );
    final chequeCtrl = TextEditingController(
      text: item.expectedCheques.toStringAsFixed(2),
    );
    final reasonCtrl = TextEditingController();
    bool settling = false;

    final done = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cash = double.tryParse(cashCtrl.text.trim()) ?? 0;
          final cheques = double.tryParse(chequeCtrl.text.trim()) ?? 0;
          final diff =
              (cash + cheques) - (item.expectedCash + item.expectedCheques);

          return Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              decoration: BoxDecoration(
                color: CupertinoDynamicColor.resolve(
                  AppleColors.groupedBg,
                  ctx,
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Settle ${item.vehicle}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Expected: cash ${AppleFormat.number(item.expectedCash)}, cheques ${AppleFormat.number(item.expectedCheques)}',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: CupertinoDynamicColor.resolve(
                            AppleColors.secondaryLabel,
                            ctx,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppleCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cash handed over',
                              style: TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            CupertinoTextField(
                              controller: cashCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setModalState(() {}),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Cheques handed over',
                              style: TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            CupertinoTextField(
                              controller: chequeCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setModalState(() {}),
                            ),
                            const SizedBox(height: 12),
                            CupertinoTextField(
                              controller: reasonCtrl,
                              placeholder: 'Reason for any difference',
                              maxLines: 2,
                            ),
                            if (diff.abs() > 0.01) ...[
                              const SizedBox(height: 10),
                              ApplePill(
                                text:
                                    'Difference: ${AppleFormat.money(diff)} (requires manager)',
                                color: AppleColors.warning,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ApplePrimaryButton(
                        label: 'Settle Trip',
                        loading: settling,
                        onPressed: () async {
                          if (diff.abs() > 0.01 &&
                              reasonCtrl.text.trim().isEmpty) {
                            await showAppleAlert(
                              ctx,
                              title: 'Reason Required',
                              message:
                                  'Write the reason for the cash/cheque difference.',
                            );
                            return;
                          }
                          setModalState(() => settling = true);
                          try {
                            await FrappeClient.instance.settleTrip(
                              trip: item.name,
                              cashCounted: cash,
                              chequesCounted: cheques,
                              reason: reasonCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } on FrappeException catch (e) {
                            if (ctx.mounted) {
                              await showAppleAlert(
                                ctx,
                                title: 'Settlement Failed',
                                message: e.message,
                              );
                            }
                          } finally {
                            if (ctx.mounted) {
                              setModalState(() => settling = false);
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    if (done == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoDynamicColor.resolve(
      AppleColors.secondaryLabel,
      context,
    );
    return CupertinoPageScaffold(
      backgroundColor: CupertinoDynamicColor.resolve(
        AppleColors.groupedBg,
        context,
      ),
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Cash Settlement'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _loading ? null : _load,
          child: const Icon(CupertinoIcons.refresh, size: 20),
        ),
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: _load),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_loading && _items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CupertinoActivityIndicator()),
                    )
                  else if (_error != null && _items.isEmpty)
                    AppleEmptyState(
                      icon: CupertinoIcons.exclamationmark_triangle,
                      title: 'Error',
                      subtitle: _error!,
                    )
                  else if (_items.isEmpty)
                    const AppleEmptyState(
                      icon: CupertinoIcons.checkmark_circle,
                      title: 'All Settled',
                      subtitle: 'No trips waiting for cash settlement.',
                    )
                  else
                    ..._items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppleCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    item.vehicle,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  ApplePill(
                                    text: item.status,
                                    color: AppleColors.primary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.name} • ${item.driverName}',
                                style:
                                    TextStyle(fontSize: 13, color: secondary),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: CupertinoDynamicColor.resolve(
                                    AppleColors.fill,
                                    context,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _CashCol(
                                        label: 'Cash',
                                        value: item.expectedCash,
                                      ),
                                    ),
                                    Expanded(
                                      child: _CashCol(
                                        label: 'Cheques',
                                        value: item.expectedCheques,
                                      ),
                                    ),
                                    Expanded(
                                      child: _CashCol(
                                        label: 'Credit',
                                        value: item.creditSales,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              ApplePrimaryButton(
                                label: 'Settle',
                                onPressed: () => _openSettleModal(item),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashCol extends StatelessWidget {
  final String label;
  final double value;

  const _CashCol({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: CupertinoDynamicColor.resolve(
              AppleColors.secondaryLabel,
              context,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          AppleFormat.number(value),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
