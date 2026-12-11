import 'package:flutter/cupertino.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';
import 'count_sheet_screen.dart';

class YardTripsScreen extends StatefulWidget {
  final Set<String> roles;

  const YardTripsScreen({super.key, required this.roles});

  @override
  State<YardTripsScreen> createState() => _YardTripsScreenState();
}

class _YardTripsScreenState extends State<YardTripsScreen> {
  List<YardTrip> _trips = const [];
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
      final list = await FrappeClient.instance.getOpenYardTrips();
      if (mounted) setState(() => _trips = list);
    } on FrappeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openStartTrip() async {
    Map<String, dynamic> opts;
    try {
      opts = await FrappeClient.instance.getTripOptions();
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Error', message: e.message);
      }
      return;
    }
    if (!mounted) return;
    final vehicles = List<String>.from(opts['vehicles'] ?? const []);
    final drivers = (opts['drivers'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final employees = (opts['employees'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (vehicles.isEmpty || drivers.isEmpty) {
      await showAppleAlert(
        context,
        title: 'Cannot Start Trip',
        message: vehicles.isEmpty
            ? 'No free distribution lorries are available.'
            : 'No active drivers found.',
      );
      return;
    }

    var selectedVehicle = vehicles.first;
    var selectedDriver = drivers.first['name'].toString();
    final selectedHelpers = <String>{};
    final routeController = TextEditingController();
    bool starting = false;

    final created = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(AppleColors.groupedBg, ctx),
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
                    const Text(
                      'Start a Trip',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppleCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Vehicle',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: vehicles.map((v) {
                              final active = v == selectedVehicle;
                              return CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                minimumSize: const Size(0, 32),
                                color: active
                                    ? AppleColors.primary
                                    : CupertinoDynamicColor.resolve(
                                        AppleColors.fill,
                                        ctx,
                                      ),
                                borderRadius: BorderRadius.circular(999),
                                onPressed: () =>
                                    setModalState(() => selectedVehicle = v),
                                child: Text(
                                  v,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: active
                                        ? CupertinoColors.white
                                        : CupertinoDynamicColor.resolve(
                                            AppleColors.label,
                                            ctx,
                                          ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Driver',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: drivers.map((d) {
                              final id = d['name'].toString();
                              final label =
                                  (d['full_name'] ?? id).toString();
                              final active = id == selectedDriver;
                              return CupertinoButton(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                minimumSize: const Size(0, 32),
                                color: active
                                    ? AppleColors.primary
                                    : CupertinoDynamicColor.resolve(
                                        AppleColors.fill,
                                        ctx,
                                      ),
                                borderRadius: BorderRadius.circular(999),
                                onPressed: () =>
                                    setModalState(() => selectedDriver = id),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: active
                                        ? CupertinoColors.white
                                        : CupertinoDynamicColor.resolve(
                                            AppleColors.label,
                                            ctx,
                                          ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          CupertinoTextField(
                            controller: routeController,
                            placeholder: 'Route (e.g. Colombo North)',
                          ),
                          if (employees.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            const Text(
                              'Helpers (optional)',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: employees.take(20).map((emp) {
                                final id = emp['name'].toString();
                                final label =
                                    (emp['employee_name'] ?? id).toString();
                                final active = selectedHelpers.contains(id);
                                return CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  color: active
                                      ? AppleColors.primary
                                      : CupertinoDynamicColor.resolve(
                                          AppleColors.fill,
                                          ctx,
                                        ),
                                  borderRadius: BorderRadius.circular(999),
                                  onPressed: () => setModalState(() {
                                    if (active) {
                                      selectedHelpers.remove(id);
                                    } else {
                                      selectedHelpers.add(id);
                                    }
                                  }),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: active
                                          ? CupertinoColors.white
                                          : CupertinoDynamicColor.resolve(
                                              AppleColors.label,
                                              ctx,
                                            ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ApplePrimaryButton(
                      label: 'Start Trip',
                      loading: starting,
                      onPressed: () async {
                        setModalState(() => starting = true);
                        try {
                          final name = await FrappeClient.instance.startTrip(
                            vehicle: selectedVehicle,
                            driver: selectedDriver,
                            route: routeController.text.trim(),
                            helpers: selectedHelpers.toList(),
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop(name);
                        } on FrappeException catch (e) {
                          if (ctx.mounted) {
                            await showAppleAlert(
                              ctx,
                              title: 'Failed',
                              message: e.message,
                            );
                          }
                        } finally {
                          if (ctx.mounted) setModalState(() => starting = false);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (created != null && mounted) {
      await Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (_) => CountSheetScreen(
            trip: created,
            count: 'supervisor_load',
            title: 'Supervisor Load Count',
          ),
        ),
      );
      await _load();
    }
  }

  Future<void> _openCount(String trip, String count, String title) async {
    final changed = await Navigator.of(context).push<bool>(
      CupertinoPageRoute(
        builder: (_) =>
            CountSheetScreen(trip: trip, count: count, title: title),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _dispatch(String trip) async {
    try {
      await FrappeClient.instance.dispatchTrip(trip);
      await _load();
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(
          context,
          title: 'Dispatch Failed',
          message: e.message,
        );
      }
    }
  }

  Future<void> _closeTrip(String trip) async {
    try {
      await FrappeClient.instance.closeTrip(trip);
      await _load();
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(
          context,
          title: 'Close Trip Failed',
          message: e.message,
        );
      }
    }
  }

  void _showGatePassQr(YardTrip trip) {
    final data = trip.qrCode ?? 'GAS-TRIP:${trip.name}';
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(AppleColors.cardBg, ctx),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Gate Pass • ${trip.vehicle}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(trip.name),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: CupertinoColors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: QrImageView(data: data, size: 200),
              ),
              const SizedBox(height: 16),
              CupertinoButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Load Verified':
      case 'Return Verified':
        return AppleColors.success;
      case 'Load Discrepancy':
      case 'Return Discrepancy':
        return AppleColors.danger;
      case 'Dispatched':
        return AppleColors.primary;
      default:
        return AppleColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSup = widget.roles.contains('supervisor');
    final isSec = widget.roles.contains('security');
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
        middle: const Text('Yard Trips'),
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
                  if (isSup) ...[
                    ApplePrimaryButton(
                      label: 'Start a Trip',
                      icon: CupertinoIcons.plus_circle_fill,
                      onPressed: _openStartTrip,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_loading && _trips.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CupertinoActivityIndicator()),
                    )
                  else if (_error != null && _trips.isEmpty)
                    AppleEmptyState(
                      icon: CupertinoIcons.exclamationmark_triangle,
                      title: 'Error',
                      subtitle: _error!,
                    )
                  else if (_trips.isEmpty)
                    const AppleEmptyState(
                      icon: CupertinoIcons.cube_box,
                      title: 'No Open Trips',
                      subtitle: 'Start a trip to load and dispatch a lorry.',
                    )
                  else
                    ..._trips.map(
                      (trip) => Padding(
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
                                    trip.vehicle,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  ApplePill(
                                    text: trip.status,
                                    color: _statusColor(trip.status),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${trip.name} • ${trip.driverName}${trip.route.isNotEmpty ? ' • ${trip.route}' : ''}',
                                style:
                                    TextStyle(fontSize: 13, color: secondary),
                              ),
                              const SizedBox(height: 10),
                              if (trip.status == 'Draft') ...[
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    ApplePill(
                                      text: trip.supervisorLoadSubmitted
                                          ? 'Supervisor: in'
                                          : 'Supervisor: waiting',
                                      color: trip.supervisorLoadSubmitted
                                          ? AppleColors.success
                                          : AppleColors.warning,
                                    ),
                                    ApplePill(
                                      text: trip.securityLoadSubmitted
                                          ? 'Security: in'
                                          : 'Security: waiting',
                                      color: trip.securityLoadSubmitted
                                          ? AppleColors.success
                                          : AppleColors.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (isSup && !trip.supervisorLoadSubmitted)
                                      _ActionChip(
                                        label: 'Supervisor Load Count',
                                        onTap: () => _openCount(
                                          trip.name,
                                          'supervisor_load',
                                          'Supervisor Load Count',
                                        ),
                                      ),
                                    if (isSec && !trip.securityLoadSubmitted)
                                      _ActionChip(
                                        label: 'Security Load Count',
                                        onTap: () => _openCount(
                                          trip.name,
                                          'security_load',
                                          'Security Load Count',
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (isSup && trip.status == 'Load Verified')
                                ApplePrimaryButton(
                                  label: 'Dispatch and Issue Gate Pass',
                                  onPressed: () => _dispatch(trip.name),
                                ),
                              if (trip.status == 'Dispatched') ...[
                                if (trip.leftGateOn == null ||
                                    trip.leftGateOn!.isEmpty) ...[
                                  Text(
                                    'Waiting at gate • Scan Gate Pass to exit',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _ActionChip(
                                    label: 'Gate Pass QR',
                                    onTap: () => _showGatePassQr(trip),
                                  ),
                                ] else ...[
                                  Text(
                                    'Out on route • Security return: ${trip.securityReturnSubmitted ? 'in' : 'waiting'} • Supervisor return: ${trip.supervisorReturnSubmitted ? 'in' : 'waiting'}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (isSec &&
                                          !trip.securityReturnSubmitted)
                                        _ActionChip(
                                          label: 'Security Return Count',
                                          onTap: () => _openCount(
                                            trip.name,
                                            'security_return',
                                            'Security Return Count',
                                          ),
                                        ),
                                      if (isSup &&
                                          !trip.supervisorReturnSubmitted)
                                        _ActionChip(
                                          label: 'Supervisor Return Count',
                                          onTap: () => _openCount(
                                            trip.name,
                                            'supervisor_return',
                                            'Supervisor Return Count',
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                              if (isSup && trip.status == 'Return Verified')
                                ApplePrimaryButton(
                                  label: 'Close Trip',
                                  onPressed: () => _closeTrip(trip.name),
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

class _ActionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ActionChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      minimumSize: const Size(0, 36),
      color: AppleColors.primary,
      borderRadius: BorderRadius.circular(10),
      onPressed: onTap,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: CupertinoColors.white,
        ),
      ),
    );
  }
}
