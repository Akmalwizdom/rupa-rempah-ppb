import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/services/purchase_history_service.dart';

/// Dedicated screen for manual bank transfer orders where the customer sees
/// store bank details and uploads payment proof for admin verification.
class ManualTransferScreen extends StatefulWidget {
  const ManualTransferScreen({
    super.key,
    required this.orderId,
    required this.saleId,
    required this.totalAmount,
    required this.formatRupiah,
    required this.historyService,
  });

  final String orderId;
  final int saleId;
  final int totalAmount;
  final String Function(int) formatRupiah;
  final PurchaseHistoryService historyService;

  // Placeholder store bank details — replace with real seller account data.
  static const String bankName = 'Bank BCA';
  static const String accountNumber = '1234567890';
  static const String accountHolder = 'Rupa Rempah';

  @override
  State<ManualTransferScreen> createState() => _ManualTransferScreenState();
}

class _ManualTransferScreenState extends State<ManualTransferScreen> {
  static const _ink = Color(0xFF24352B);
  static const _leaf = Color(0xFF3D6B4A);
  static const _cream = Color(0xFFF8F5ED);

  bool _isUploading = false;
  bool _proofSent = false;

  Future<void> _copy(String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label disalin.')));
  }

  Future<void> _uploadProof() async {
    final selected = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      withData: true,
    );
    if (selected == null || selected.files.isEmpty) return;
    final file = selected.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      _showMessage('File tidak dapat dibaca. Pilih file lain.');
      return;
    }
    setState(() => _isUploading = true);
    try {
      await widget.historyService.uploadProof(
        saleId: widget.saleId,
        fileName: file.name,
        bytes: bytes,
      );
      if (!mounted) return;
      setState(() => _proofSent = true);
      _showMessage('Bukti terkirim. Menunggu pemeriksaan admin.');
    } catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        title: const Text('Transfer Manual'),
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
                    const Text(
                      'Transfer Bank Manual',
                      style: TextStyle(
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
                        color: _proofSent
                            ? const Color(0xFFEAF4EC)
                            : const Color(0xFFFFF4E5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _proofSent ? 'Menunggu verifikasi' : 'Menunggu transfer',
                        style: TextStyle(
                          color: _proofSent ? _leaf : const Color(0xFF9A5B00),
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
                  widget.formatRupiah(widget.totalAmount),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _leaf,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Order ID: ${widget.orderId}',
                  style: TextStyle(
                    color: _ink.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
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
                const Text(
                  'Rekening Tujuan',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  ManualTransferScreen.bankName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Expanded(
                      child: SelectableText(
                        ManualTransferScreen.accountNumber,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: _ink,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _copy(
                        ManualTransferScreen.accountNumber,
                        'Nomor rekening',
                      ),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Salin'),
                    ),
                  ],
                ),
                Text(
                  'a.n. ${ManualTransferScreen.accountHolder}',
                  style: TextStyle(
                    color: _ink.withValues(alpha: 0.75),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Setelah melakukan transfer sesuai nominal di atas, unggah foto atau PDF bukti pembayaran. Admin akan memverifikasi dan memperbarui status pesanan di Riwayat Pembelian.',
                  style: TextStyle(
                    color: _ink.withValues(alpha: 0.72),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _isUploading || _proofSent ? null : _uploadProof,
            style: FilledButton.styleFrom(
              backgroundColor: _leaf,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _isUploading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    _proofSent
                        ? Icons.check_circle_outline
                        : Icons.upload_file_outlined,
                  ),
            label: Text(
              _proofSent ? 'Bukti terkirim' : 'Unggah bukti pembayaran',
            ),
          ),
          if (_proofSent)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Bukti sudah dikirim. Admin akan memeriksa bukti sebelum status transaksi berubah menjadi Lunas.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: _ink),
              ),
            ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, _proofSent),
            style: OutlinedButton.styleFrom(
              foregroundColor: _leaf,
              side: const BorderSide(color: _leaf),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Selesai & Kembali ke Katalog'),
          ),
        ],
      ),
    );
  }
}
