import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/frappe_client.dart';
import '../core/theme.dart';
import '../models/gas_models.dart';
import 'cashier/cashier_screen.dart';
import 'driver/driver_trip_screen.dart';
import 'login_screen.dart';
import 'manager/decisions_screen.dart';
import 'manager/reports_screen.dart';
import 'security/gate_check_screen.dart';
import 'yard/yard_trips_screen.dart';

class HomeScreen extends StatefulWidget {
  final HomeState initialHome;

  const HomeScreen({super.key, required this.initialHome});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late HomeState _home;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _home = widget.initialHome;
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      final latest = await FrappeClient.instance.getHome();
      if (mounted) setState(() => _home = latest);
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Refresh Failed', message: e.message);
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _signOut() async {
    final confirm = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Sign Out'),
        content: Text('Sign out of ${_home.user}?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await FrappeClient.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      CupertinoPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final roles = _home.roles.toSet();
    final tiles = <_RoleTileData>[
      if (roles.contains('driver'))
        _RoleTileData(
          title: 'Sell Gas',
          subtitle: 'Your trip, sales, loans and complaints',
          icon: CupertinoIcons.flame_fill,
          color: AppleColors.primary,
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => DriverTripScreen(home: _home),
            ),
          ),
        ),
      if (roles.contains('supervisor') ||
          roles.contains('security') ||
          roles.contains('manager'))
        _RoleTileData(
          title: 'Yard Trips',
          subtitle: 'Start trips, blind load counts and returns',
          icon: CupertinoIcons.cube_box_fill,
          color: AppleColors.warning,
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => YardTripsScreen(roles: roles),
            ),
          ),
        ),
      if (roles.contains('security'))
        _RoleTileData(
          title: 'Gate Check',
          subtitle: 'Scan a QR gate pass before a vehicle leaves',
          icon: CupertinoIcons.qrcode_viewfinder,
          color: AppleColors.success,
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(builder: (_) => const GateCheckScreen()),
          ),
        ),
      if (roles.contains('manager') ||
          roles.contains('credit') ||
          roles.contains('director'))
        _RoleTileData(
          title: 'Decisions',
          subtitle: 'Discrepancies, free issues, credit and loans',
          icon: CupertinoIcons.checkmark_shield_fill,
          color: AppleColors.purple,
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(
              builder: (_) => DecisionsScreen(roles: roles),
            ),
          ),
        ),
      if (roles.contains('cashier'))
        _RoleTileData(
          title: 'Cash Settlement',
          subtitle: 'Check what each crew hands over',
          icon: CupertinoIcons.money_dollar_circle_fill,
          color: CupertinoColors.systemTeal,
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(builder: (_) => const CashierScreen()),
          ),
        ),
      if (roles.contains('manager') || roles.contains('director'))
        _RoleTileData(
          title: 'Float & Balances',
          subtitle: 'Cylinder float check and customer loans',
          icon: CupertinoIcons.chart_bar_alt_fill,
          color: CupertinoColors.systemPink,
          onTap: () => Navigator.of(context).push(
            CupertinoPageRoute(builder: (_) => const ReportsScreen()),
          ),
        ),
    ];

    return CupertinoPageScaffold(
      backgroundColor: CupertinoDynamicColor.resolve(
        AppleColors.groupedBg,
        context,
      ),
      child: CustomScrollView(
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: const Text('Gas'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _refreshing ? null : _refresh,
                  child: _refreshing
                      ? const CupertinoActivityIndicator()
                      : const Icon(CupertinoIcons.refresh),
                ),
                const SizedBox(width: 4),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _signOut,
                  child: const Icon(CupertinoIcons.square_arrow_right),
                ),
              ],
            ),
          ),
          CupertinoSliverRefreshControl(onRefresh: _refresh),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 14),
                  child: Text(
                    'Hello ${_home.user}',
                    style: TextStyle(
                      fontSize: 15,
                      color: CupertinoDynamicColor.resolve(
                        AppleColors.secondaryLabel,
                        context,
                      ),
                    ),
                  ),
                ),
                if (tiles.isEmpty)
                  const AppleEmptyState(
                    icon: CupertinoIcons.lock_shield,
                    title: 'No Mobile Screens Assigned',
                    subtitle:
                        'Ask your administrator to assign a Gas Distribution role or Driver record.',
                  )
                else
                  ...tiles.map(
                    (tile) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _RoleTile(data: tile),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleTileData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _RoleTileData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

class _RoleTile extends StatelessWidget {
  final _RoleTileData data;

  const _RoleTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final resolved = CupertinoDynamicColor.resolve(data.color, context);
    return AppleCard(
      padding: const EdgeInsets.all(16),
      onTap: () {
        HapticFeedback.lightImpact();
        data.onTap();
      },
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: resolved.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(data.icon, color: resolved, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.subtitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: CupertinoDynamicColor.resolve(
                      AppleColors.secondaryLabel,
                      context,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            CupertinoIcons.chevron_forward,
            size: 18,
            color: CupertinoDynamicColor.resolve(
              AppleColors.tertiaryLabel,
              context,
            ),
          ),
        ],
      ),
    );
  }
}
