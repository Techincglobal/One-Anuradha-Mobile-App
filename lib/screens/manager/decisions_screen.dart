import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';

class DecisionsScreen extends StatefulWidget {
  final Set<String> roles;

  const DecisionsScreen({super.key, required this.roles});

  @override
  State<DecisionsScreen> createState() => _DecisionsScreenState();
}

class _DecisionsScreenState extends State<DecisionsScreen> {
  DecisionsPayload? _data;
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
      final res = await FrappeClient.instance.getDecisions();
      if (mounted) setState(() => _data = res);
    } on FrappeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resolveTrip(String trip, String action) async {
    String? reason;
    if (action != 'recount') {
      reason = await _promptReason(
        title: 'Resolution Reason',
        placeholder: 'Why are you accepting this count?',
      );
      if (reason == null) return;
    }
    try {
      await FrappeClient.instance.resolveTrip(
        trip: trip,
        action: action,
        reason: reason,
      );
      await _load();
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Failed', message: e.message);
      }
    }
  }

  Future<void> _approveFreeIssue(String name) async {
    try {
      await FrappeClient.instance.approveFreeIssue(name);
      await _load();
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Failed', message: e.message);
      }
    }
  }

  Future<void> _approveCredit(String name) async {
    try {
      await FrappeClient.instance.approveCredit(name);
      await _load();
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Failed', message: e.message);
      }
    }
  }

  Future<void> _extendLoan(String loan) async {
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(
        DateTime.now().add(const Duration(days: 3)),
      ),
    );
    final reasonCtrl = TextEditingController();
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Extend Loan'),
        content: Column(
          children: [
            const SizedBox(height: 10),
            CupertinoTextField(
              controller: dateCtrl,
              placeholder: 'New due date (YYYY-MM-DD)',
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: reasonCtrl,
              placeholder: 'Reason',
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Extend'),
          ),
        ],
      ),
    );
    if (ok != true || reasonCtrl.text.trim().isEmpty) return;
    try {
      await FrappeClient.instance.extendLoan(
        loan: loan,
        newDueDate: dateCtrl.text.trim(),
        reason: reasonCtrl.text.trim(),
      );
      await _load();
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Failed', message: e.message);
      }
    }
  }

  Future<String?> _promptReason({
    required String title,
    required String placeholder,
  }) async {
    final ctrl = TextEditingController();
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: CupertinoTextField(
            controller: ctrl,
            placeholder: placeholder,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().isEmpty) return null;
    return ctrl.text.trim();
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
        middle: Text(
          _data != null && _data!.totalCount > 0
              ? 'Decisions (${_data!.totalCount})'
              : 'Decisions',
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _loading ? null : _load,
          child: const Icon(CupertinoIcons.refresh, size: 20),
        ),
      ),
      child: SafeArea(
        child: _loading && _data == null
            ? const Center(child: CupertinoActivityIndicator())
            : _error != null && _data == null
                ? AppleEmptyState(
                    icon: CupertinoIcons.exclamationmark_triangle,
                    title: 'Error',
                    subtitle: _error!,
                  )
                : _data!.totalCount == 0
                    ? const AppleEmptyState(
                        icon: CupertinoIcons.checkmark_shield,
                        title: 'Nothing Waiting',
                        subtitle: 'All discrepancies, free issues, credit requests and overdue loans are clear.',
                      )
                    : CustomScrollView(
                        slivers: [
                          CupertinoSliverRefreshControl(onRefresh: _load),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                if (_data!.trips.isNotEmpty) ...[
                                  AppleSectionHeader(
                                    title:
                                        'Count Differences (${_data!.trips.length})',
                                  ),
                                  ..._data!.trips.map((t) {
                                    final isLoad =
                                        t['status'] == 'Load Discrepancy';
                                    final diffs = (t['differences'] as List? ??
                                            const [])
                                        .map((e) => Map<String, dynamic>.from(e))
                                        .toList();
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: AppleCard(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  (t['vehicle'] ?? '')
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontSize: 17,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                ApplePill(
                                                  text: (t['status'] ?? '')
                                                      .toString(),
                                                  color: AppleColors.danger,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              (t['name'] ?? '').toString(),
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: secondary,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            ...diffs.map(
                                              (d) => Text(
                                                '${d['cylinder_type']} (${d['state']}): diff ${d['difference']}',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                _DecisionBtn(
                                                  label: 'Order Recount',
                                                  color: AppleColors.primary,
                                                  onTap: () => _resolveTrip(
                                                    t['name'].toString(),
                                                    'recount',
                                                  ),
                                                ),
                                                if (isLoad) ...[
                                                  _DecisionBtn(
                                                    label: 'Accept Supervisor',
                                                    color: AppleColors.warning,
                                                    onTap: () => _resolveTrip(
                                                      t['name'].toString(),
                                                      'accept_supervisor',
                                                    ),
                                                  ),
                                                  _DecisionBtn(
                                                    label: 'Accept Security',
                                                    color: AppleColors.warning,
                                                    onTap: () => _resolveTrip(
                                                      t['name'].toString(),
                                                      'accept_security',
                                                    ),
                                                  ),
                                                ] else
                                                  _DecisionBtn(
                                                    label: 'Accept Return',
                                                    color: AppleColors.warning,
                                                    onTap: () => _resolveTrip(
                                                      t['name'].toString(),
                                                      'accept_return',
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                                if (_data!.freeIssues.isNotEmpty) ...[
                                  AppleSectionHeader(
                                    title:
                                        'Free Issues to Approve (${_data!.freeIssues.length})',
                                  ),
                                  ..._data!.freeIssues.map((fi) {
                                    final items =
                                        (fi['items'] as List? ?? const [])
                                            .map(
                                              (e) => '${e['quantity']} × ${e['cylinder_type']}',
                                            )
                                            .join(', ');
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: AppleCard(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  (fi['reason'] ?? '')
                                                      .toString(),
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                Text(
                                                  (fi['name'] ?? '').toString(),
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    color: secondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text('${fi['customer']} • $items'),
                                            if (fi['details'] != null &&
                                                fi['details']
                                                    .toString()
                                                    .isNotEmpty)
                                              Text(
                                                fi['details'].toString(),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: secondary,
                                                ),
                                              ),
                                            const SizedBox(height: 12),
                                            ApplePrimaryButton(
                                              label: 'Approve',
                                              onPressed: () => _approveFreeIssue(
                                                fi['name'].toString(),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                                if (_data!.creditRequests.isNotEmpty) ...[
                                  AppleSectionHeader(
                                    title:
                                        'Credit Requests (${_data!.creditRequests.length})',
                                  ),
                                  ..._data!.creditRequests.map(
                                    (cr) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
                                      child: AppleCard(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    (cr['customer'] ?? '')
                                                        .toString(),
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  AppleFormat.money(
                                                    cr['amount'] as num?,
                                                  ),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text((cr['reason'] ?? '').toString()),
                                            Text(
                                              'Asked by ${cr['requested_by']}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: secondary,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            ApplePrimaryButton(
                                              label: 'Approve Credit',
                                              onPressed: () => _approveCredit(
                                                cr['name'].toString(),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                if (_data!.loans.isNotEmpty) ...[
                                  AppleSectionHeader(
                                    title:
                                        'Overdue Loans (${_data!.loans.length})',
                                  ),
                                  ..._data!.loans.map(
                                    (l) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
                                      child: AppleCard(
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    (l['customer_name'] ?? '')
                                                        .toString(),
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${l['loan_type']} • Due ${l['due_date']}',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: AppleColors.danger,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _DecisionBtn(
                                              label: 'Extend',
                                              color: AppleColors.primary,
                                              onTap: () => _extendLoan(
                                                l['name'].toString(),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ]),
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }
}

class _DecisionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _DecisionBtn({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      minimumSize: const Size(0, 36),
      color: CupertinoDynamicColor.resolve(color, context),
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
