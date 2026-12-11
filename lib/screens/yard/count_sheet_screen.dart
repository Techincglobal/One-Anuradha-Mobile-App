import 'package:flutter/cupertino.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';

class CountSheetScreen extends StatefulWidget {
  final String trip;
  final String count;
  final String title;

  const CountSheetScreen({
    super.key,
    required this.trip,
    required this.count,
    required this.title,
  });

  @override
  State<CountSheetScreen> createState() => _CountSheetScreenState();
}

class _CountSheetScreenState extends State<CountSheetScreen> {
  CountSheet? _sheet;
  final Map<String, int> _full = {};
  final Map<String, int> _empty = {};
  int _total = 0;
  bool _loading = true;
  bool _submitting = false;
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
      final sheet = await FrappeClient.instance.getCountSheet(
        trip: widget.trip,
        count: widget.count,
      );
      if (!mounted) return;
      for (final size in sheet.cylinderTypes) {
        _full.putIfAbsent(size, () => 0);
        _empty.putIfAbsent(size, () => 0);
      }
      setState(() => _sheet = sheet);
    } on FrappeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    final sheet = _sheet;
    if (sheet == null) return;
    setState(() => _submitting = true);
    try {
      await FrappeClient.instance.submitCount(
        trip: widget.trip,
        count: widget.count,
        total: sheet.isTotal ? _total : null,
        rows: sheet.isTotal
            ? null
            : sheet.cylinderTypes
                .map(
                  (size) => {
                    'cylinder_type': size,
                    'full': _full[size] ?? 0,
                    'empty': sheet.withEmpties ? (_empty[size] ?? 0) : 0,
                  },
                )
                .toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(
          context,
          title: 'Could Not Submit Count',
          message: e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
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
      navigationBar: CupertinoNavigationBar(middle: Text(widget.title)),
      child: SafeArea(
        child: _loading && _sheet == null
            ? const Center(child: CupertinoActivityIndicator())
            : _error != null && _sheet == null
                ? AppleEmptyState(
                    icon: CupertinoIcons.exclamationmark_triangle,
                    title: 'Error',
                    subtitle: _error!,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                    children: [
                      AppleCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${_sheet!.vehicle} • ${_sheet!.trip}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (_sheet!.isOpen)
                                  ApplePill(
                                    text: _sheet!.isTotal
                                        ? 'Total: $_total'
                                        : 'Total: ${_full.values.fold<int>(0, (a, b) => a + b) + (_sheet!.withEmpties ? _empty.values.fold<int>(0, (a, b) => a + b) : 0)}',
                                    color: AppleColors.primary,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _sheet!.isTotal
                                  ? 'Count every cylinder on the vehicle (full and empty together). You will not see the other count.'
                                  : 'Count every cylinder yourself. You will not see the other counter’s figures.',
                              style: TextStyle(fontSize: 13.5, color: secondary),
                            ),
                          ],
                        ),
                      ),
                      if (_sheet!.differences.isNotEmpty) ...[
                        const AppleSectionHeader(title: 'Discrepancies'),
                        AppleCard(
                          child: Column(
                            children: _sheet!.differences
                                .map(
                                  (d) => Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('${d.cylinderType} (${d.state})'),
                                        ApplePill(
                                          text: '${d.difference}',
                                          color: AppleColors.danger,
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (_sheet!.isSubmitted)
                        const AppleCard(
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.lock_fill,
                                color: AppleColors.success,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Your count is submitted and locked. Only the distribution manager can order a recount.',
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (!_sheet!.isOpen)
                        AppleCard(
                          child: Text(
                            'This count is not open right now (trip is ${_sheet!.status}).',
                            style: TextStyle(color: secondary),
                          ),
                        )
                      else if (_sheet!.isTotal) ...[
                        AppleCard(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'All cylinders on vehicle',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              AppleStepper(
                                value: _total,
                                onChanged: (v) => setState(() => _total = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        ApplePrimaryButton(
                          label: 'Submit Count',
                          loading: _submitting,
                          onPressed: _submit,
                        ),
                      ] else ...[
                        ..._sheet!.cylinderTypes.map(
                          (size) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AppleCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    size,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Full'),
                                      AppleStepper(
                                        value: _full[size] ?? 0,
                                        onChanged: (v) =>
                                            setState(() => _full[size] = v),
                                      ),
                                    ],
                                  ),
                                  if (_sheet!.withEmpties) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Empty'),
                                        AppleStepper(
                                          value: _empty[size] ?? 0,
                                          onChanged: (v) =>
                                              setState(() => _empty[size] = v),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ApplePrimaryButton(
                          label: 'Submit Count',
                          loading: _submitting,
                          onPressed: _submit,
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }
}
