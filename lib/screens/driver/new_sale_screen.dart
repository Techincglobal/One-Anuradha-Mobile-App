import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:signature/signature.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';

class _SaleLineDraft {
  final String cylinderType;
  int qty = 0;
  String saleType = 'Refill';
  int empties = 0;
  int loaned = 0;

  _SaleLineDraft({required this.cylinderType});

  void syncEmptiesAndLoans() {
    if (saleType == 'Refill') {
      empties = qty;
      loaned = 0;
    } else if (saleType == 'New Cylinder') {
      empties = 0;
      loaned = 0;
    } else {
      if (empties + loaned != qty) {
        if (empties > qty) empties = qty;
        loaned = qty - empties;
      }
    }
  }
}

class NewSaleScreen extends StatefulWidget {
  final String trip;
  final CustomerDetail customer;
  final HomeState home;
  final List<LastOrderLine>? presetOrder;
  final bool hasApprovedCreditOverride;
  final VoidCallback onSaleSaved;

  const NewSaleScreen({
    super.key,
    required this.trip,
    required this.customer,
    required this.home,
    this.presetOrder,
    required this.hasApprovedCreditOverride,
    required this.onSaleSaved,
  });

  @override
  State<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends State<NewSaleScreen> {
  late final List<_SaleLineDraft> _lines;
  String _paymentMethod = 'Cash';
  final _chequeNoController = TextEditingController();
  final _chequeDateController = TextEditingController(
    text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
  );
  final _voucherController = TextEditingController();
  VoucherPreview? _voucherPreview;
  String? _voucherImageBase64;
  late final SignatureController _sigController;
  bool _submitting = false;
  bool _checkingVoucher = false;

  @override
  void initState() {
    super.initState();
    _lines = widget.home.cylinderTypes
        .map((c) => _SaleLineDraft(cylinderType: c))
        .toList();
    if (widget.presetOrder != null) {
      for (final preset in widget.presetOrder!) {
        final match = _lines.where((l) => l.cylinderType == preset.cylinderType);
        if (match.isNotEmpty) {
          match.first.qty = preset.qty;
          match.first.saleType = preset.saleType;
          match.first.syncEmptiesAndLoans();
        }
      }
    }
    _sigController = SignatureController(
      penStrokeWidth: 2.5,
      penColor: CupertinoColors.black,
      exportBackgroundColor: CupertinoColors.white,
    );
  }

  @override
  void dispose() {
    _chequeNoController.dispose();
    _chequeDateController.dispose();
    _voucherController.dispose();
    _sigController.dispose();
    super.dispose();
  }

  double get _subtotal {
    double total = 0;
    for (final line in _lines) {
      if (line.qty <= 0) continue;
      final fullRate = widget.customer.prices[line.cylinderType] ?? 0;
      total += line.qty * fullRate;
      if (line.saleType == 'New Cylinder') {
        final newRate = widget.customer.newPrices[line.cylinderType] ?? 0;
        total += line.qty * newRate;
      }
    }
    return total;
  }

  double get _grandTotal {
    final discount = _voucherPreview?.discountAmount ?? 0;
    final net = _subtotal - discount;
    return net < 0 ? 0 : net;
  }

  Future<void> _applyVoucher() async {
    final code = _voucherController.text.trim();
    if (code.isEmpty) return;
    setState(() => _checkingVoucher = true);
    try {
      final preview = await FrappeClient.instance.validateVoucher(code);
      if (mounted) {
        setState(() => _voucherPreview = preview);
      }
    } on FrappeException catch (e) {
      if (mounted) {
        setState(() => _voucherPreview = null);
        await showAppleAlert(
          context,
          title: 'Invalid Voucher',
          message: e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _checkingVoucher = false);
    }
  }

  Future<void> _submit() async {
    final activeLines = _lines.where((l) => l.qty > 0).toList();
    if (activeLines.isEmpty) {
      await showAppleAlert(
        context,
        title: 'No Cylinders',
        message: 'Add at least one cylinder to complete the sale.',
      );
      return;
    }
    for (final l in activeLines) {
      if ((l.saleType == 'Refill + Temporary Loan' ||
              l.saleType == 'Refill + Permanent Loan') &&
          l.empties + l.loaned != l.qty) {
        await showAppleAlert(
          context,
          title: 'Check Counts',
          message:
              '${l.cylinderType}: empties (${l.empties}) + loaned (${l.loaned}) must equal full delivered (${l.qty}).',
        );
        return;
      }
    }
    if (_paymentMethod == 'Cheque' && _chequeNoController.text.trim().isEmpty) {
      await showAppleAlert(
        context,
        title: 'Cheque Details',
        message: 'Enter the cheque number and date.',
      );
      return;
    }

    String? sigDataUri;
    if (_sigController.isNotEmpty) {
      final image = await _sigController.toImage();
      final bytes = await image?.toByteData(format: ui.ImageByteFormat.png);
      if (bytes != null) {
        sigDataUri =
            'data:image/png;base64,${base64Encode(bytes.buffer.asUint8List())}';
      }
    }

    setState(() => _submitting = true);
    try {
      final receipt = await FrappeClient.instance.createSale(
        trip: widget.trip,
        customer: widget.customer.name,
        lines: activeLines
            .map(
              (l) => {
                'cylinder_type': l.cylinderType,
                'qty': l.qty,
                'sale_type': l.saleType,
                'empties': l.empties,
                'loaned': l.loaned,
              },
            )
            .toList(),
        paymentMethod: _paymentMethod,
        chequeNumber: _chequeNoController.text.trim(),
        chequeDate: _chequeDateController.text.trim(),
        voucherCode: _voucherPreview?.code ?? _voucherController.text.trim(),
        voucherImage: _voucherImageBase64,
        signature: sigDataUri,
      );
      widget.onSaleSaved();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute(
          builder: (_) => _SaleSavedScreen(receipt: receipt),
        ),
      );
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(
          context,
          title: 'Could Not Save Sale',
          message: e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canCredit =
        widget.customer.canBuyOnCredit || widget.hasApprovedCreditOverride;
    final secondary = CupertinoDynamicColor.resolve(
      AppleColors.secondaryLabel,
      context,
    );

    return CupertinoPageScaffold(
      backgroundColor: CupertinoDynamicColor.resolve(
        AppleColors.groupedBg,
        context,
      ),
      navigationBar: const CupertinoNavigationBar(middle: Text('Sale')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            ..._lines.map((line) {
              final rate = widget.customer.prices[line.cylinderType];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            line.cylinderType,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            rate == null
                                ? 'No price'
                                : '${AppleFormat.number(rate)} each',
                            style: TextStyle(fontSize: 13.5, color: secondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Full delivered',
                            style: TextStyle(fontSize: 15),
                          ),
                          AppleStepper(
                            value: line.qty,
                            onChanged: (v) {
                              setState(() {
                                line.qty = v;
                                line.syncEmptiesAndLoans();
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        color: CupertinoDynamicColor.resolve(
                          AppleColors.fill,
                          context,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        onPressed: () {
                          showCupertinoModalPopup<void>(
                            context: context,
                            builder: (ctx) => CupertinoActionSheet(
                              title: Text('${line.cylinderType} Sale Type'),
                              actions: widget.home.saleTypes.map((type) {
                                return CupertinoActionSheetAction(
                                  onPressed: () {
                                    setState(() {
                                      line.saleType = type;
                                      line.syncEmptiesAndLoans();
                                    });
                                    Navigator.of(ctx).pop();
                                  },
                                  child: Text(type),
                                );
                              }).toList(),
                              cancelButton: CupertinoActionSheetAction(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Cancel'),
                              ),
                            ),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              line.saleType,
                              style: TextStyle(
                                fontSize: 14.5,
                                color: CupertinoDynamicColor.resolve(
                                  AppleColors.label,
                                  context,
                                ),
                              ),
                            ),
                            Icon(
                              CupertinoIcons.chevron_down,
                              size: 16,
                              color: secondary,
                            ),
                          ],
                        ),
                      ),
                      if (line.saleType == 'Refill + Temporary Loan' ||
                          line.saleType == 'Refill + Permanent Loan') ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Empties collected'),
                            AppleStepper(
                              value: line.empties,
                              max: line.qty,
                              onChanged: (v) {
                                setState(() {
                                  line.empties = v;
                                  line.loaned = line.qty - v;
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Cylinders loaned'),
                            AppleStepper(
                              value: line.loaned,
                              max: line.qty,
                              onChanged: (v) {
                                setState(() {
                                  line.loaned = v;
                                  line.empties = line.qty - v;
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
            AppleCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    AppleFormat.money(_grandTotal),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const AppleSectionHeader(title: 'Payment'),
            CupertinoSlidingSegmentedControl<String>(
              groupValue: _paymentMethod,
              children: {
                'Cash': const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Cash'),
                ),
                'Cheque': const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Cheque'),
                ),
                'Credit': Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Credit',
                    style: TextStyle(
                      color: canCredit ? null : AppleColors.tertiaryLabel,
                    ),
                  ),
                ),
              },
              onValueChanged: (v) {
                if (v == null) return;
                if (v == 'Credit' && !canCredit) {
                  showAppleAlert(
                    context,
                    title: 'Credit Not Allowed',
                    message:
                        'This customer is Cash Only. Ask for credit approval first.',
                  );
                  return;
                }
                setState(() => _paymentMethod = v);
              },
            ),
            if (_paymentMethod == 'Cheque') ...[
              const SizedBox(height: 12),
              AppleCard(
                child: Column(
                  children: [
                    CupertinoTextField(
                      controller: _chequeNoController,
                      placeholder: 'Cheque number',
                    ),
                    const SizedBox(height: 10),
                    CupertinoTextField(
                      controller: _chequeDateController,
                      placeholder: 'Cheque date (YYYY-MM-DD)',
                    ),
                  ],
                ),
              ),
            ],
            const AppleSectionHeader(title: 'Voucher (Optional)'),
            AppleCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CupertinoTextField(
                          controller: _voucherController,
                          placeholder: 'Voucher code',
                          textCapitalization: TextCapitalization.characters,
                        ),
                      ),
                      const SizedBox(width: 8),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        color: AppleColors.primary,
                        borderRadius: BorderRadius.circular(10),
                        onPressed: _checkingVoucher ? null : _applyVoucher,
                        child: _checkingVoucher
                            ? const CupertinoActivityIndicator(
                                color: CupertinoColors.white,
                              )
                            : const Text(
                                'Apply',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.white,
                                ),
                              ),
                      ),
                    ],
                  ),
                  if (_voucherPreview != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _voucherPreview!.campaign,
                          style: const TextStyle(
                            color: AppleColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '- ${AppleFormat.money(_voucherPreview!.discountAmount)}',
                          style: const TextStyle(
                            color: AppleColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    color: CupertinoDynamicColor.resolve(
                      AppleColors.fill,
                      context,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    onPressed: () async {
                      final file = await ImagePicker().pickImage(
                        source: ImageSource.camera,
                        imageQuality: 65,
                        maxWidth: 1200,
                      );
                      if (file != null) {
                        final bytes = await file.readAsBytes();
                        setState(
                          () => _voucherImageBase64 =
                              'data:image/jpeg;base64,${base64Encode(bytes)}',
                        );
                      }
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.camera, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          _voucherImageBase64 == null
                              ? 'Attach Voucher Photo'
                              : 'Voucher Photo Attached',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AppleSectionHeader(
              title: 'Customer Signature',
              trailing: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 24),
                onPressed: () => _sigController.clear(),
                child: const Text('Clear', style: TextStyle(fontSize: 13)),
              ),
            ),
            AppleCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  children: [
                    SizedBox(
                      height: 150,
                      child: Signature(
                        controller: _sigController,
                        backgroundColor: CupertinoColors.white,
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      color: CupertinoDynamicColor.resolve(
                        AppleColors.fill,
                        context,
                      ),
                      child: Text(
                        'Ask customer to sign above with their finger',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: secondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ApplePrimaryButton(
              label: 'Submit Sale',
              loading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _SaleSavedScreen extends StatefulWidget {
  final SaleReceipt receipt;

  const _SaleSavedScreen({required this.receipt});

  @override
  State<_SaleSavedScreen> createState() => _SaleSavedScreenState();
}

class _SaleSavedScreenState extends State<_SaleSavedScreen> {
  bool _sharing = false;

  Future<void> _sharePdf() async {
    setState(() => _sharing = true);
    try {
      final path = await FrappeClient.instance.downloadFile(
        widget.receipt.pdfUrl,
        '${widget.receipt.name}.pdf',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          text: 'Invoice ${widget.receipt.name}',
        ),
      );
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(
          context,
          title: 'Could Not Share PDF',
          message: e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _openUrl(String relativeOrAbs) async {
    final uri = Uri.parse(FrappeClient.instance.absoluteUrl(relativeOrAbs));
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoDynamicColor.resolve(
        AppleColors.groupedBg,
        context,
      ),
      navigationBar: const CupertinoNavigationBar(middle: Text('Sale Saved')),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppleCard(
                child: Column(
                  children: [
                    const Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: AppleColors.success,
                      size: 54,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.receipt.name,
                      style: TextStyle(
                        fontSize: 14,
                        color: CupertinoDynamicColor.resolve(
                          AppleColors.secondaryLabel,
                          context,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppleFormat.money(
                        widget.receipt.grandTotal,
                        currency: widget.receipt.currency,
                      ),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ApplePrimaryButton(
                label: 'Share Invoice PDF',
                icon: CupertinoIcons.share,
                loading: _sharing,
                onPressed: _sharePdf,
              ),
              const SizedBox(height: 10),
              CupertinoButton(
                color: CupertinoDynamicColor.resolve(
                  AppleColors.cardBg,
                  context,
                ),
                borderRadius: BorderRadius.circular(13),
                onPressed: () => _openUrl(widget.receipt.receiptUrl),
                child: const Text('Print Receipt'),
              ),
              const Spacer(),
              CupertinoButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
