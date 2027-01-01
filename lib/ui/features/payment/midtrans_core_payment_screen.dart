import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/services/purchase_history_service.dart';
import '../../../data/services/midtrans_service.dart';

class MidtransCorePaymentScreen extends StatefulWidget {
  const MidtransCorePaymentScreen({
    super.key,
    required this.charge,
    required this.channelLabel,
    required this.midtrans,
    required this.formatRupiah,
    required this.historyService,
  });

  final MidtransChargeResponse charge;
  final String channelLabel;
  final MidtransService midtrans;
  final String Function(int) formatRupiah;
  final PurchaseHistoryService historyService;

  @override
  State<MidtransCorePaymentScreen> createState() =>
      _MidtransCorePaymentScreenState();
}

class _MidtransCorePaymentScreenState extends State<MidtransCorePaymentScreen> {
  static const _ink = Color(0xFF24352B);
  static const _leaf = Color(0xFF3D6B4A);
  static const _cream = Color(0xFFF8F5ED);

  Timer? _pollTimer;
  bool _isChecking = false;
  bool _handledFailure = false;
  String _status = 'pending';

  static const _failedStatuses = {'deny', 'cancel', 'expire', 'failure'};

  bool get _isFailed => _failedStatuses.contains(_status);

  String get _statusLabel => switch (_status) {
    'pending' => 'Menunggu bayar',
    'settlement' || 'capture' => 'Lunas',
    'expire' => 'Kedaluwarsa',
    'cancel' => 'Dibatalkan',
    'deny' || 'failure' => 'Gagal',
    _ => _status,
  };

  @override
  void initState() {
    super.initState();
    _status = widget.charge.transactionStatus;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkStatus(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStatus({bool silent = false}) async {
    if (_isChecking) return;
    if (!silent) setState(() => _isChecking = true);
    try {
      final res = await widget.midtrans.checkStatus(widget.charge.orderId);
      if (!mounted) return;
      setState(() => _status = res.transactionStatus);
      if (res.isPaid) {
        _pollTimer?.cancel();
        Navigator.pop(context, true);
        return;
      }
      if (_failedStatuses.contains(res.transactionStatus)) {
        _pollTimer?.cancel();
        if (!_handledFailure) {
          _handledFailure = true;
          await _showFailedDialog(res.transactionStatus);
        }
        return;
      }
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Status saat ini: $_statusLabel. Selesaikan pembayaran terlebih dahulu.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted || silent) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted && !silent) setState(() => _isChecking = false);
    }
  }

  Future<void> _copyText(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label disalin.')));
  }

  String get _simulatorUrl {
    if (widget.charge.paymentType == 'gopay') {
      return 'https://simulator.sandbox.midtrans.com/gopay/ui/index';
    }
    if (widget.charge.qrUrl != null) {
      return 'https://simulator.sandbox.midtrans.com/qris/index';
    }
    if (widget.charge.billerCode != null) {
      return 'https://simulator.sandbox.midtrans.com/openapi/va/index?bank=mandiri';
    }
    if (widget.charge.paymentCode != null) {
      return widget.charge.store?.toLowerCase() == 'indomaret'
          ? 'https://simulator.sandbox.midtrans.com/indomaret/index'
          : 'https://simulator.sandbox.midtrans.com/alfamart/index';
    }
    return switch (widget.charge.bank?.toLowerCase()) {
      'bca' => 'https://simulator.sandbox.midtrans.com/bca/va/index',
      'bni' => 'https://simulator.sandbox.midtrans.com/bni/va/index',
      'bri' => 'https://simulator.sandbox.midtrans.com/bri/va/index',
      'cimb' => 'https://simulator.sandbox.midtrans.com/cimb/va/index',
      'permata' => 'https://simulator.sandbox.midtrans.com/permata/va/index',
      _ => 'https://simulator.sandbox.midtrans.com/',
    };
  }

  Future<void> _showFailedDialog(String status) async {
    final message = switch (status) {
      'expire' =>
        'Batas waktu pembayaran telah habis. Silakan buat pesanan baru dari keranjang.',
      'cancel' =>
        'Transaksi ini telah dibatalkan. Silakan buat pesanan baru jika ingin melanjutkan.',
      _ =>
        'Pembayaran gagal diproses oleh sistem. Silakan coba lagi atau pilih metode lain.',
    };
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: Colors.red, size: 44),
        title: const Text('Pembayaran Tidak Berhasil'),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context, false);
  }

  Future<bool> _confirmLeave() async {
    if (_isFailed) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Pembayaran?'),
        content: const Text(
          'Pesanan ini masih berstatus Menunggu bayar. Kamu bisa mengecek statusnya nanti di menu Riwayat Pembelian.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tetap di sini'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.charge;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldLeave = await _confirmLeave();
        if (shouldLeave && context.mounted) {
          _pollTimer?.cancel();
          Navigator.pop(context, false);
        }
      },
      child: Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        title: const Text('Selesaikan Pembayaran'),
        backgroundColor: _cream,
        surfaceTintColor: _cream,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _ink.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.channelLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: _ink,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _isFailed
                            ? const Color(0xFFFDECEC)
                            : const Color(0xFFFFF4E5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusLabel,
                        style: TextStyle(
                          color: _isFailed
                              ? const Color(0xFFB3261E)
                              : const Color(0xFF9A5B00),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Total pembayaran',
                  style: TextStyle(
                    color: _ink.withValues(alpha: 0.72),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.formatRupiah(c.grossAmount),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _leaf,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Order ID: ${c.orderId}',
                  style: TextStyle(
                    color: _ink.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
                if (c.expiryTime != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Batas waktu: ${c.expiryTime}',
                    style: TextStyle(
                      color: _ink.withValues(alpha: 0.72),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (c.vaNumber != null) _buildVaCard(c),
          if (c.billerCode != null && c.billKey != null)
            _buildMandiriBillCard(c),
          if (c.paymentCode != null) _buildCstoreCard(c),
          if (c.qrUrl != null) _buildQrCard(c),
          if (c.qrUrl == null && c.deeplinkUrl != null) _buildDeeplinkCard(c),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: (_isChecking || _isFailed) ? null : () => _checkStatus(),
            style: FilledButton.styleFrom(
              backgroundColor: _leaf,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isChecking
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Saya Sudah Bayar (Cek Status)'),
          ),
          if (c.deeplinkUrl == null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(_simulatorUrl),
                mode: LaunchMode.externalApplication,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _leaf,
                side: const BorderSide(color: _leaf),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Selesaikan Pembayaran'),
            ),
          ],
        ],
      ),
    ),
    );
  }

  Widget _buildMandiriBillCard(MidtransChargeResponse c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCopyField('Biller Code (Kode Perusahaan)', c.billerCode!),
          const SizedBox(height: 12),
          _buildCopyField('Bill Key (Kode Bayar)', c.billKey!),
        ],
      ),
    );
  }

  Widget _buildCstoreCard(MidtransChargeResponse c) {
    final storeName = (c.store ?? 'Minimarket').toUpperCase();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCopyField('Kode Pembayaran ($storeName)', c.paymentCode!),
          const SizedBox(height: 10),
          Text(
            'Tunjukkan kode pembayaran di atas ke kasir $storeName atau gunakan Simulator Sandbox Midtrans.',
            style: TextStyle(
              color: _ink.withValues(alpha: 0.72),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeeplinkCard(MidtransChargeResponse c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Text(
            'Lanjutkan pembayaran di aplikasi ${widget.channelLabel}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: _ink,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => launchUrl(
              Uri.parse(c.deeplinkUrl!),
              mode: LaunchMode.externalApplication,
            ),
            style: FilledButton.styleFrom(backgroundColor: _leaf),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: Text('Buka ${widget.channelLabel}'),
          ),
          const SizedBox(height: 10),
          Text(
            'Untuk simulasi Sandbox, klik tombol di atas lalu masukkan PIN 123456.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _ink.withValues(alpha: 0.72), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCopyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _ink.withValues(alpha: 0.78),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _cream,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                    letterSpacing: 1.1,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _copyText(value, label),
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Salin'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVaCard(MidtransChargeResponse c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nomor Virtual Account (${c.bank ?? 'Bank'})',
            style: TextStyle(
              color: _ink.withValues(alpha: 0.78),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    c.vaNumber!,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      letterSpacing: 1.1,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _copyText(c.vaNumber!, 'Nomor VA'),
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Salin'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Salin nomor VA di atas, bayar lewat Simulator Sandbox Midtrans, lalu halaman ini akan otomatis memverifikasi status pembayaran setiap 5 detik.',
            style: TextStyle(
              color: _ink.withValues(alpha: 0.72),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrCard(MidtransChargeResponse c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          const Text(
            'Scan QRIS untuk membayar',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: _ink,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              kIsWeb
                  ? '${widget.midtrans.baseUrl}?action=qr&url=${Uri.encodeComponent(c.qrUrl!)}'
                  : c.qrUrl!,
              width: 220,
              height: 220,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Container(
                width: 220,
                height: 220,
                color: _cream,
                alignment: Alignment.center,
                child: const Text(
                  'QR tidak dapat dimuat',
                  style: TextStyle(color: _ink),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => _copyText(c.qrUrl!, 'URL QRIS'),
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Salin URL QR untuk Simulator'),
          ),
          if (c.deeplinkUrl != null) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(c.deeplinkUrl!),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Buka Aplikasi GoPay'),
            ),
          ],
        ],
      ),
    );
  }
}
