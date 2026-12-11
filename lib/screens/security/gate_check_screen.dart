import 'package:flutter/cupertino.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/frappe_client.dart';
import '../../core/theme.dart';
import '../../models/gas_models.dart';

class GateCheckScreen extends StatefulWidget {
  const GateCheckScreen({super.key});

  @override
  State<GateCheckScreen> createState() => _GateCheckScreenState();
}

class _GateCheckScreenState extends State<GateCheckScreen> {
  final _codeController = TextEditingController();
  GateStatus? _status;
  bool _checking = false;
  bool _recording = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _checkCode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return;
    setState(() => _checking = true);
    try {
      final res = await FrappeClient.instance.getGateStatus(trimmed);
      if (mounted) setState(() => _status = res);
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Check Failed', message: e.message);
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _openScanner() async {
    final scanned = await Navigator.of(context).push<String>(
      CupertinoPageRoute(builder: (_) => const _QrScannerPage()),
    );
    if (scanned != null && scanned.isNotEmpty) {
      _codeController.text = scanned;
      await _checkCode(scanned);
    }
  }

  Future<void> _recordExit() async {
    final trip = _status?.trip;
    if (trip == null) return;
    setState(() => _recording = true);
    try {
      await FrappeClient.instance.confirmGateExit(trip);
      if (!mounted) return;
      await _checkCode(trip);
    } on FrappeException catch (e) {
      if (mounted) {
        await showAppleAlert(context, title: 'Failed', message: e.message);
      }
    } finally {
      if (mounted) setState(() => _recording = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoDynamicColor.resolve(
        AppleColors.groupedBg,
        context,
      ),
      navigationBar: const CupertinoNavigationBar(middle: Text('Gate Check')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            ApplePrimaryButton(
              label: 'Scan Gate Pass',
              icon: CupertinoIcons.qrcode_viewfinder,
              onPressed: _openScanner,
            ),
            const SizedBox(height: 14),
            AppleCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        CupertinoIcons.doc_text_search,
                        size: 16,
                        color: AppleColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Or type the trip number',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CupertinoDynamicColor.resolve(
                            AppleColors.secondaryLabel,
                            context,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  CupertinoTextField(
                    controller: _codeController,
                    placeholder: 'TRIP-2026-00001',
                    textInputAction: TextInputAction.search,
                    onSubmitted: _checkCode,
                  ),
                  const SizedBox(height: 10),
                  CupertinoButton(
                    color: CupertinoDynamicColor.resolve(
                      AppleColors.fill,
                      context,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    onPressed: _checking
                        ? null
                        : () => _checkCode(_codeController.text),
                    child: _checking
                        ? const CupertinoActivityIndicator()
                        : const Text('Check'),
                  ),
                ],
              ),
            ),
            if (_status != null) ...[
              const SizedBox(height: 16),
              AppleCard(
                backgroundColor: _status!.ok
                    ? const Color(0xFFE8F8EE)
                    : const Color(0xFFFDECEC),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _status!.ok
                              ? CupertinoIcons.checkmark_seal_fill
                              : CupertinoIcons.xmark_octagon_fill,
                          color: _status!.ok
                              ? AppleColors.success
                              : AppleColors.danger,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _status!.ok ? 'OK to leave' : 'STOP',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: _status!.ok
                                ? AppleColors.success
                                : AppleColors.danger,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _status!.message,
                      style: const TextStyle(
                        fontSize: 15,
                        color: CupertinoColors.black,
                      ),
                    ),
                    if (_status!.vehicle != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${_status!.vehicle} • ${_status!.driver ?? ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.black,
                        ),
                      ),
                    ],
                    if (_status!.loaded.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        _status!.loaded
                            .map((e) => '${e.full} × ${e.cylinderType}')
                            .join(', '),
                        style: const TextStyle(
                          fontSize: 14,
                          color: CupertinoColors.black,
                        ),
                      ),
                    ],
                    if (_status!.ok) ...[
                      const SizedBox(height: 14),
                      ApplePrimaryButton(
                        label: 'Record Exit',
                        color: AppleColors.success,
                        loading: _recording,
                        onPressed: _recordExit,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QrScannerPage extends StatefulWidget {
  const _QrScannerPage();

  @override
  State<_QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<_QrScannerPage> {
  bool _handled = false;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Scan Gate Pass'),
      ),
      child: MobileScanner(
        onDetect: (capture) {
          if (_handled) return;
          for (final barcode in capture.barcodes) {
            final value = barcode.rawValue;
            if (value != null && value.isNotEmpty) {
              _handled = true;
              Navigator.of(context).pop(value);
              return;
            }
          }
        },
      ),
    );
  }
}
