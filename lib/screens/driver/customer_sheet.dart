import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';
import 'new_sale_screen.dart';

class CustomerSearchScreen extends StatefulWidget {
  final String trip;
  final HomeState home;
  final VoidCallback onCompleted;

  const CustomerSearchScreen({
    super.key,
    required this.trip,
    required this.home,
    required this.onCompleted,
  });

  @override
  State<CustomerSearchScreen> createState() => _CustomerSearchScreenState();
}

class _CustomerSearchScreenState extends State<CustomerSearchScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<CustomerSearchHit> _hits = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 260), () => _search(value));
  }

  Future<void> _search(String text) async {
    setState(() => _loading = true);
    try {
      final res = await FrappeClient.instance.searchCustomers(text);
      if (mounted) setState(() => _hits = res);
    } catch (_) {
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
      navigationBar: const CupertinoNavigationBar(middle: Text('Customer')),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: CupertinoSearchTextField(
                controller: _searchController,
                placeholder: 'Search by name or phone',
                onChanged: _onChanged,
                autofocus: true,
              ),
            ),
            Expanded(
              child: _loading && _hits.isEmpty
                  ? const Center(child: CupertinoActivityIndicator())
                  : _hits.isEmpty
                      ? const AppleEmptyState(
                          icon: CupertinoIcons.person_2,
                          title: 'No Customers Found',
                          subtitle: 'Try another name or phone number.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: _hits.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final c = _hits[idx];
                            return AppleCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              onTap: () => Navigator.of(context).push(
                                CupertinoPageRoute(
                                  builder: (_) => CustomerActionScreen(
                                    trip: widget.trip,
                                    customerId: c.name,
                                    home: widget.home,
                                    onCompleted: widget.onCompleted,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppleColors.primary
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(19),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      c.customerName.isNotEmpty
                                          ? c.customerName[0].toUpperCase()
                                          : 'C',
                                      style: const TextStyle(
                                        color: AppleColors.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.customerName,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          c.customerGroup,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: secondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (c.creditClass != null &&
                                      c.creditClass!.isNotEmpty)
                                    ApplePill(
                                      text: 'Class ${c.creditClass}',
                                      color: AppleColors.success,
                                    )
                                  else
                                    const ApplePill(
                                      text: 'Cash Only',
                                      color: AppleColors.warning,
                                    ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    CupertinoIcons.chevron_forward,
                                    size: 16,
                                    color: CupertinoDynamicColor.resolve(
                                      AppleColors.tertiaryLabel,
                                      context,
                                    ),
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

class CustomerActionScreen extends StatefulWidget {
  final String trip;
  final String customerId;
  final HomeState home;
  final VoidCallback onCompleted;

  const CustomerActionScreen({
    super.key,
    required this.trip,
    required this.customerId,
    required this.home,
    required this.onCompleted,
  });

  @override
  State<CustomerActionScreen> createState() => _CustomerActionScreenState();
}

class _CustomerActionScreenState extends State<CustomerActionScreen> {
  CustomerDetail? _customer;
  List<Map<String, dynamic>> _creditRequests = const [];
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
        FrappeClient.instance.getCustomer(widget.customerId),
        FrappeClient.instance.getCreditRequests(
          trip: widget.trip,
          customer: widget.customerId,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _customer = results[0] as CustomerDetail;
        _creditRequests = results[1] as List<Map<String, dynamic>>;
      });
    } on FrappeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openSale({List<LastOrderLine>? preset}) {
    final c = _customer;
    if (c == null) return;
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => NewSaleScreen(
          trip: widget.trip,
          customer: c,
          home: widget.home,
          presetOrder: preset,
          hasApprovedCreditOverride:
              _creditRequests.any((r) => r['docstatus'] == 1),
          onSaleSaved: () {
            widget.onCompleted();
            _load();
          },
        ),
      ),
    );
  }

  Future<void> _openLoanReturn(OpenLoan loan, OpenLoanItem item) async {
    var qty = item.outstanding;
    final submitted = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          decoration: BoxDecoration(
            color: CupertinoDynamicColor.resolve(AppleColors.cardBg, ctx),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Return ${item.cylinderType}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.outstanding} still out on ${loan.name}',
                  style: TextStyle(
                    fontSize: 14,
                    color: CupertinoDynamicColor.resolve(
                      AppleColors.secondaryLabel,
                      ctx,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Empties handed back',
                      style: TextStyle(fontSize: 16),
                    ),
                    AppleStepper(
                      value: qty,
                      min: 1,
                      max: item.outstanding,
                      onChanged: (v) => setModalState(() => qty = v),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ApplePrimaryButton(
                  label: 'Take Back',
                  onPressed: () async {
                    try {
                      await FrappeClient.instance.returnLoan(
                        trip: widget.trip,
                        loan: loan.name,
                        cylinderType: item.cylinderType,
                        quantity: qty,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop(true);
                    } on FrappeException catch (e) {
                      if (ctx.mounted) {
                        await showAppleAlert(
                          ctx,
                          title: 'Could Not Return',
                          message: e.message,
                        );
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
    if (submitted == true) {
      widget.onCompleted();
      await _load();
    }
  }

  Future<void> _openComplaint() async {
    final c = _customer;
    if (c == null) return;
    final types = widget.home.complaintTypes;
    var selectedType = types.first;
    String? selectedSize =
        widget.home.cylinderTypes.isNotEmpty ? widget.home.cylinderTypes.first : null;
    final descController = TextEditingController();
    String? photoBase64;
    String? photoName;
    bool sending = false;

    await showCupertinoModalPopup<void>(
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
                      'Report a Complaint',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppleCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Problem',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: types.map((t) {
                              final active = t == selectedType;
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
                                    setModalState(() => selectedType = t),
                                child: Text(
                                  t,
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
                          if (widget.home.cylinderTypes.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            const Text(
                              'Cylinder Size',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: widget.home.cylinderTypes.map((size) {
                                final active = size == selectedSize;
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
                                      setModalState(() => selectedSize = size),
                                  child: Text(
                                    size,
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
                          const SizedBox(height: 14),
                          CupertinoTextField(
                            controller: descController,
                            placeholder: 'What happened?',
                            maxLines: 3,
                          ),
                          const SizedBox(height: 12),
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            color: CupertinoDynamicColor.resolve(
                              AppleColors.fill,
                              ctx,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            onPressed: () async {
                              final picker = ImagePicker();
                              final file = await picker.pickImage(
                                source: ImageSource.camera,
                                imageQuality: 70,
                                maxWidth: 1400,
                              );
                              if (file != null) {
                                final bytes = await file.readAsBytes();
                                setModalState(() {
                                  photoBase64 = base64Encode(bytes);
                                  photoName = file.name;
                                });
                              }
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(CupertinoIcons.camera, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  photoName == null
                                      ? 'Add Photo (optional)'
                                      : 'Photo attached',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ApplePrimaryButton(
                      label: 'Send Complaint',
                      loading: sending,
                      onPressed: () async {
                        if (descController.text.trim().isEmpty) {
                          await showAppleAlert(
                            ctx,
                            title: 'Missing Details',
                            message: 'Please describe what happened.',
                          );
                          return;
                        }
                        setModalState(() => sending = true);
                        try {
                          final issueId =
                              await FrappeClient.instance.raiseComplaint(
                            customer: c.name,
                            complaintType: selectedType,
                            description: descController.text.trim(),
                            cylinderType: selectedSize,
                            photoBase64: photoBase64,
                          );
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                          }
                          if (mounted) {
                            await showAppleAlert(
                              context,
                              title: 'Complaint Sent',
                              message: 'Issue $issueId sent to the office.',
                            );
                          }
                        } on FrappeException catch (e) {
                          if (ctx.mounted) {
                            await showAppleAlert(
                              ctx,
                              title: 'Failed',
                              message: e.message,
                            );
                          }
                        } finally {
                          if (ctx.mounted) setModalState(() => sending = false);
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
  }

  Future<void> _openCreditRequest() async {
    final c = _customer;
    if (c == null) return;
    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    bool sending = false;

    await showCupertinoModalPopup<void>(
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ask for Credit Approval',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  CupertinoTextField(
                    controller: amountController,
                    placeholder: 'Amount (LKR)',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 10),
                  CupertinoTextField(
                    controller: reasonController,
                    placeholder: 'Why should this customer get credit?',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  ApplePrimaryButton(
                    label: 'Send for Approval',
                    loading: sending,
                    onPressed: () async {
                      final amt = double.tryParse(amountController.text.trim());
                      if (amt == null ||
                          amt <= 0 ||
                          reasonController.text.trim().isEmpty) {
                        await showAppleAlert(
                          ctx,
                          title: 'Missing Details',
                          message: 'Enter a valid amount and reason.',
                        );
                        return;
                      }
                      setModalState(() => sending = true);
                      try {
                        final id = await FrappeClient.instance.requestCredit(
                          trip: widget.trip,
                          customer: c.name,
                          amount: amt,
                          reason: reasonController.text.trim(),
                        );
                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        if (mounted) {
                          await showAppleAlert(
                            context,
                            title: 'Request Sent',
                            message:
                                'Credit request $id sent to the credit controller.',
                          );
                          await _load();
                        }
                      } on FrappeException catch (e) {
                        if (ctx.mounted) {
                          await showAppleAlert(
                            ctx,
                            title: 'Failed',
                            message: e.message,
                          );
                        }
                      } finally {
                        if (ctx.mounted) setModalState(() => sending = false);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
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
        middle: Text(_customer?.customerName ?? 'Customer'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _loading ? null : _load,
          child: const Icon(CupertinoIcons.refresh, size: 20),
        ),
      ),
      child: SafeArea(
        child: _loading && _customer == null
            ? const Center(child: CupertinoActivityIndicator())
            : _error != null && _customer == null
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
                              children: [
                                if (_customer!.canBuyOnCredit)
                                  ApplePill(
                                    text:
                                        'Credit class ${_customer!.credit.creditClass ?? ''} • ${AppleFormat.money(_customer!.credit.limit)}',
                                    color: AppleColors.success,
                                  )
                                else
                                  const ApplePill(
                                    text: 'Cash or cheque only',
                                    color: AppleColors.warning,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _customer!.priceList,
                              style: TextStyle(fontSize: 13.5, color: secondary),
                            ),
                            if (_customer!.canBuyOnCredit &&
                                _customer!.credit.left != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Credit left: ${AppleFormat.money(_customer!.credit.left)}',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ApplePrimaryButton(
                        label: 'Sell Gas',
                        icon: CupertinoIcons.flame_fill,
                        onPressed: () => _openSale(),
                      ),
                      if (_customer!.lastOrder.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        CupertinoButton(
                          color: CupertinoDynamicColor.resolve(
                            AppleColors.cardBg,
                            context,
                          ),
                          borderRadius: BorderRadius.circular(13),
                          onPressed: () =>
                              _openSale(preset: _customer!.lastOrder),
                          child: Text(
                            'Repeat last order: ${_customer!.lastOrder.map((e) => '${e.qty} × ${e.cylinderType}').join(', ')}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppleColors.primary,
                            ),
                          ),
                        ),
                      ],
                      if (!_customer!.canBuyOnCredit) ...[
                        const SizedBox(height: 10),
                        CupertinoButton(
                          color: CupertinoDynamicColor.resolve(
                            AppleColors.cardBg,
                            context,
                          ),
                          borderRadius: BorderRadius.circular(13),
                          onPressed: _openCreditRequest,
                          child: const Text(
                            'Ask for Credit Approval',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppleColors.primary,
                            ),
                          ),
                        ),
                      ],
                      if (_creditRequests.isNotEmpty) ...[
                        const AppleSectionHeader(title: 'Credit Requests'),
                        ..._creditRequests.map((req) {
                          final approved = req['docstatus'] == 1;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AppleCard(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          AppleFormat.money(
                                            req['amount'] as num?,
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          (req['reason'] ?? '').toString(),
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: secondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ApplePill(
                                    text: approved ? 'Approved' : 'Pending',
                                    color: approved
                                        ? AppleColors.success
                                        : AppleColors.warning,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                      if (_customer!.loans.isNotEmpty) ...[
                        const AppleSectionHeader(title: 'Cylinders on Loan'),
                        ..._customer!.loans.map(
                          (loan) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppleCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${loan.loanType} loan',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      ApplePill(
                                        text: loan.status,
                                        color: loan.status == 'Overdue'
                                            ? AppleColors.danger
                                            : AppleColors.warning,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Due ${loan.dueDate}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ...loan.items.map(
                                    (item) => Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${item.cylinderType}: ${item.outstanding} out',
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          CupertinoButton(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 6,
                                            ),
                                            minimumSize: const Size(0, 32),
                                            color: AppleColors.primary,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            onPressed: () =>
                                                _openLoanReturn(loan, item),
                                            child: const Text(
                                              'Take Back',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: CupertinoColors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      CupertinoButton(
                        color: CupertinoDynamicColor.resolve(
                          AppleColors.cardBg,
                          context,
                        ),
                        borderRadius: BorderRadius.circular(13),
                        onPressed: _openComplaint,
                        child: const Text(
                          'Report a Complaint',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppleColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
