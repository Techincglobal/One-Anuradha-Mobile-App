import 'package:flutter/cupertino.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';
import 'customer_sheet.dart';

class DriverTripScreen extends StatefulWidget {
  final HomeState home;

  const DriverTripScreen({super.key, required this.home});

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  String? _selectedTrip;
  TripDetail? _detail;
  List<TripSaleRow> _sales = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.home.trips.isNotEmpty) {
      _selectedTrip = widget.home.trips.first.name;
      _loadTrip();
    } else {
      _loading = false;
    }
  }

  Future<void> _loadTrip() async {
    final trip = _selectedTrip;
    if (trip == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        FrappeClient.instance.getTrip(trip),
        FrappeClient.instance.getTripSales(trip),
      ]);
      if (!mounted) return;
      setState(() {
        _detail = results[0] as TripDetail;
        _sales = results[1] as List<TripSaleRow>;
      });
    } on FrappeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openNewSale() async {
    final trip = _selectedTrip;
    if (trip == null) return;
    await Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => CustomerSearchScreen(
          trip: trip,
          home: widget.home,
          onCompleted: _loadTrip,
        ),
      ),
    );
    await _loadTrip();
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
        middle: Text(_detail?.vehicle ?? 'Sell Gas'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _loading ? null : _loadTrip,
          child: const Icon(CupertinoIcons.refresh, size: 20),
        ),
      ),
      child: SafeArea(
        child: widget.home.trips.isEmpty
            ? const AppleEmptyState(
                icon: CupertinoIcons.car_detailed,
                title: 'No Dispatched Trip',
                subtitle:
                    'Ask the yard supervisor to load and dispatch your lorry first.',
              )
            : _loading && _detail == null
                ? const Center(child: CupertinoActivityIndicator())
                : _error != null && _detail == null
                    ? AppleEmptyState(
                        icon: CupertinoIcons.exclamationmark_triangle,
                        title: 'Could Not Load Trip',
                        subtitle: _error!,
                      )
                    : CustomScrollView(
                        slivers: [
                          CupertinoSliverRefreshControl(onRefresh: _loadTrip),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                if (widget.home.trips.length > 1) ...[
                                  SizedBox(
                                    height: 38,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: widget.home.trips.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (_, idx) {
                                        final t = widget.home.trips[idx];
                                        final selected = t.name == _selectedTrip;
                                        return CupertinoButton(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 6,
                                          ),
                                          color: selected
                                              ? AppleColors.primary
                                              : CupertinoDynamicColor.resolve(
                                                  AppleColors.cardBg,
                                                  context,
                                                ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          onPressed: () {
                                            setState(
                                                () => _selectedTrip = t.name);
                                            _loadTrip();
                                          },
                                          child: Text(
                                            '${t.vehicle} (${t.name})',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: selected
                                                  ? CupertinoColors.white
                                                  : CupertinoDynamicColor.resolve(
                                                      AppleColors.label,
                                                      context,
                                                    ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                ApplePrimaryButton(
                                  label: 'New Sale',
                                  icon: CupertinoIcons.plus_circle_fill,
                                  onPressed: _openNewSale,
                                ),
                                const SizedBox(height: 10),
                                if (_detail != null) ...[
                                  AppleCard(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          CupertinoIcons.car_detailed,
                                          size: 20,
                                          color: AppleColors.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _detail!.name,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (_detail!.route.isNotEmpty)
                                                Text(
                                                  _detail!.route,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    color: secondary,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        ApplePill(
                                          text: '${_sales.length} sales',
                                          color: AppleColors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const AppleSectionHeader(
                                    title: 'On the Vehicle',
                                  ),
                                  if (_detail!.stock.isEmpty)
                                    const AppleCard(
                                      child: Text('No cylinders on vehicle.'),
                                    )
                                  else
                                    Row(
                                      children: [
                                        for (var i = 0;
                                            i < _detail!.stock.length;
                                            i++) ...[
                                          if (i > 0) const SizedBox(width: 10),
                                          Expanded(
                                            child: _StockStatCard(
                                              row: _detail!.stock[i],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  const AppleSectionHeader(title: 'Collected'),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _MoneyCard(
                                          label: 'Cash',
                                          amount:
                                              _detail!.collections.expectedCash,
                                          color: AppleColors.success,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _MoneyCard(
                                          label: 'Cheques',
                                          amount: _detail!
                                              .collections.expectedCheques,
                                          color: AppleColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _MoneyCard(
                                          label: 'Credit',
                                          amount:
                                              _detail!.collections.creditSales,
                                          color: AppleColors.warning,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                AppleSectionHeader(
                                  title: "Today's Sales (${_sales.length})",
                                ),
                                if (_sales.isEmpty)
                                  AppleCard(
                                    child: Text(
                                      'No sales yet on this trip.',
                                      style: TextStyle(color: secondary),
                                    ),
                                  )
                                else
                                  AppleCard(
                                    padding: EdgeInsets.zero,
                                    child: Column(
                                      children: [
                                        for (var i = 0;
                                            i < _sales.length;
                                            i++) ...[
                                          if (i > 0)
                                            Container(
                                              height: 0.5,
                                              margin: const EdgeInsets.only(
                                                left: 16,
                                              ),
                                              color:
                                                  CupertinoDynamicColor.resolve(
                                                AppleColors.separator,
                                                context,
                                              ).withValues(alpha: 0.4),
                                            ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 12,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        _sales[i].customerName,
                                                        style: const TextStyle(
                                                          fontSize: 15.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        '${_sales[i].paymentMethod} • ${_sales[i].name}',
                                                        style: TextStyle(
                                                          fontSize: 12.5,
                                                          color: secondary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Text(
                                                  AppleFormat.number(
                                                    _sales[i].grandTotal,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 15.5,
                                                    fontWeight: FontWeight.w600,
                                                    fontFeatures: [
                                                      FontFeature
                                                          .tabularFigures(),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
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

class _StockStatCard extends StatelessWidget {
  final VehicleStockRow row;

  const _StockStatCard({required this.row});

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoDynamicColor.resolve(
      AppleColors.secondaryLabel,
      context,
    );
    return AppleCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.cylinderType,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: secondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${row.full} Full',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${row.empty} empty',
            style: TextStyle(fontSize: 13, color: secondary),
          ),
        ],
      ),
    );
  }
}

class _MoneyCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _MoneyCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoDynamicColor.resolve(
      AppleColors.secondaryLabel,
      context,
    );
    return AppleCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: CupertinoDynamicColor.resolve(color, context),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppleFormat.number(amount),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: CupertinoDynamicColor.resolve(
                  AppleColors.label,
                  context,
                ),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text('LKR', style: TextStyle(fontSize: 11, color: secondary)),
        ],
      ),
    );
  }
}
