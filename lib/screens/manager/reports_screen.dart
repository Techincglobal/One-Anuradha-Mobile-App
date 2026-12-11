import 'package:flutter/cupertino.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _tab = 0;
  List<Map<String, dynamic>> _floatRows = const [];
  List<Map<String, dynamic>> _balanceRows = const [];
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
      final results = await Future.wait([
        FrappeClient.instance.getFloatSummary(),
        FrappeClient.instance.getCustomerBalances(),
      ]);
      if (!mounted) return;
      setState(() {
        _floatRows = results[0];
        _balanceRows = results[1];
      });
    } on FrappeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
        middle: const Text('Float & Balances'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _loading ? null : _load,
          child: const Icon(CupertinoIcons.refresh, size: 20),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: CupertinoSlidingSegmentedControl<int>(
                groupValue: _tab,
                children: const {
                  0: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    child: Text('Cylinder Float'),
                  ),
                  1: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    child: Text('Customer Loans'),
                  ),
                },
                onValueChanged: (v) {
                  if (v != null) setState(() => _tab = v);
                },
              ),
            ),
            Expanded(
              child: _loading && _floatRows.isEmpty && _balanceRows.isEmpty
                  ? const Center(child: CupertinoActivityIndicator())
                  : _error != null && _floatRows.isEmpty
                      ? AppleEmptyState(
                          icon: CupertinoIcons.exclamationmark_triangle,
                          title: 'Error',
                          subtitle: _error!,
                        )
                      : _tab == 0
                          ? ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                              itemCount: _floatRows.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, idx) {
                                final row = _floatRows[idx];
                                final diff =
                                    (row['difference'] as num?)?.toInt() ?? 0;
                                return AppleCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            (row['cylinder_type'] ?? '')
                                                .toString(),
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          ApplePill(
                                            text: 'Diff: $diff',
                                            color: diff == 0
                                                ? AppleColors.success
                                                : AppleColors.danger,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: CupertinoDynamicColor.resolve(
                                            AppleColors.fill,
                                            context,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Yard Full: ${row['yard_full'] ?? 0} • Yard Empty: ${row['yard_empty'] ?? 0} • Vehicles: ${row['vehicles'] ?? 0}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: secondary,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              'At Litro: ${row['at_litro'] ?? 0} • On Loan: ${row['on_loan'] ?? 0} • Defective: ${row['defective'] ?? 0}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: secondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Physical: ${row['physical_total'] ?? 0} vs Accounted: ${row['accounted_total'] ?? 0}',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            )
                          : _balanceRows.isEmpty
                              ? const AppleEmptyState(
                                  icon: CupertinoIcons.person_2,
                                  title: 'No Cylinders on Loan',
                                  subtitle:
                                      'No customers currently hold loaned cylinders.',
                                )
                              : ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 8, 16, 28),
                                  itemCount: _balanceRows.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (_, idx) {
                                    final row = _balanceRows[idx];
                                    final overdue = row['status'] == 'Overdue';
                                    return AppleCard(
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  (row['customer_name'] ??
                                                          row['customer'] ??
                                                          '')
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${row['cylinder_type']} • Qty ${row['outstanding']} • Due ${row['due_date']}',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: secondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          ApplePill(
                                            text: (row['status'] ?? '')
                                                .toString(),
                                            color: overdue
                                                ? AppleColors.danger
                                                : AppleColors.warning,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
            ),
          ],
        ),
      ),
    );
  }
}
