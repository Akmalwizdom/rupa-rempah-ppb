part of '../../../main.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key, required this.service});

  final PurchaseHistoryService service;

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  late Future<List<Purchase>> _history = widget.service.load();
  int? _uploadingSaleId;

  Future<void> _reload() async {
    setState(() => _history = widget.service.load());
    await _history;
  }

  Future<void> _uploadProof(Purchase purchase) async {
    if (_uploadingSaleId != null) return;
    final selected = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      withData: true,
    );
    if (selected == null || selected.files.isEmpty) return;
    final file = selected.files.single;
    if (file.bytes == null || file.bytes!.isEmpty || purchase.saleId == null) {
      _showMessage('File tidak dapat dibaca untuk transaksi ini.');
      return;
    }
    setState(() => _uploadingSaleId = purchase.saleId);
    try {
      await widget.service.uploadProof(
        saleId: purchase.saleId!,
        fileName: file.name,
        bytes: file.bytes!,
      );
      if (!mounted) return;
      await _reload();
      _showMessage('Bukti pembayaran terkirim untuk diperiksa admin.');
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _uploadingSaleId = null);
      }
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
      appBar: AppBar(
        title: const Text('Riwayat pembelian'),
        backgroundColor: cream,
        surfaceTintColor: cream,
        actions: [
          IconButton(
            tooltip: 'Muat ulang riwayat',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Purchase>>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Riwayat pembelian tidak dapat dimuat.'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final purchases = snapshot.data ?? [];
          if (purchases.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 48,
                      color: leaf.withValues(alpha: .7),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Belum ada transaksi pembelian',
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Transaksi Anda akan muncul di sini setelah checkout.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: purchases.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final purchase = purchases[index];
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    '${purchase.items.length} jenis produk',
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        '${formatPurchaseDate(purchase.createdAt)} · ${formatRupiah(purchase.total)}',
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _PaymentStatusBadge(status: purchase.paymentStatus),
                          if (purchase.hasProof)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: leaf.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Bukti terkirim',
                                style: TextStyle(
                                  color: leaf,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing:
                      purchase.paymentStatus == 'pending' ||
                          purchase.paymentStatus == 'proof_rejected'
                      ? _uploadingSaleId == purchase.saleId
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : IconButton(
                                tooltip: purchase.hasProof
                                    ? purchase.paymentStatus == 'proof_rejected'
                                          ? 'Unggah ulang bukti pembayaran'
                                          : 'Bukti menunggu pemeriksaan'
                                    : 'Unggah bukti pembayaran',
                                onPressed:
                                    _uploadingSaleId != null ||
                                        (purchase.hasProof &&
                                            purchase.paymentStatus !=
                                                'proof_rejected')
                                    ? null
                                    : () => _uploadProof(purchase),
                                icon: Icon(
                                  purchase.hasProof
                                      ? Icons.hourglass_top
                                      : Icons.upload_file_outlined,
                                  color: leaf,
                                ),
                              )
                      : const Icon(Icons.chevron_right, color: leaf),
                  onTap:
                      purchase.paymentStatus == 'pending' ||
                          purchase.paymentStatus == 'proof_rejected'
                      ? () => showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Pembayaran menunggu'),
                            content: Text(
                              purchase.paymentStatus == 'proof_rejected'
                                  ? 'Bukti sebelumnya ditolak. Unggah bukti pembayaran yang benar.'
                                  : purchase.hasProof
                                  ? 'Bukti pembayaran sudah dikirim dan sedang menunggu pemeriksaan admin.'
                                  : 'Transaksi ini belum lunas. Unggah bukti pembayaran setelah melakukan transfer.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                        )
                      : () => showDialog(
                          context: context,
                          builder: (_) => PaymentReceipt(
                            purchase: purchase,
                            onDone: () => Navigator.pop(context),
                          ),
                        ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

String _paymentStatusLabel(String status) => switch (status) {
  'settlement' || 'capture' || 'manual_paid' => 'Lunas',
  'pending' => 'Menunggu pembayaran',
  'proof_rejected' => 'Bukti ditolak',
  _ => status,
};

class _PaymentStatusBadge extends StatelessWidget {
  const _PaymentStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'settlement' || 'capture' || 'manual_paid' => (
        const Color(0xFFE6F4EA),
        const Color(0xFF1E7E34),
      ),
      'pending' => (const Color(0xFFFFF4E0), const Color(0xFF9C5700)),
      'proof_rejected' => (const Color(0xFFFCE8E6), errorInk),
      _ => (Colors.black12, ink),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _paymentStatusLabel(status),
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String formatPurchaseDate(DateTime date) {
  final localDate = date.toLocal();
  return '${localDate.day.toString().padLeft(2, '0')}/'
      '${localDate.month.toString().padLeft(2, '0')}/'
      '${localDate.year} ${localDate.hour.toString().padLeft(2, '0')}:'
      '${localDate.minute.toString().padLeft(2, '0')}';
}

class _PaymentItem extends StatelessWidget {
  const _PaymentItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 48,
          height: 48,
          color: Color(product.accent).withValues(alpha: 0.16),
          child: ProductImage(
            imagePath: product.imagePath,
            accent: product.accent,
            fit: BoxFit.cover,
            iconSize: 22,
          ),
        ),
      ),
      title: Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('$quantity x ${formatRupiah(product.price)}'),
      trailing: Text(
        formatRupiah(product.price * quantity),
        style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
      ),
    );
  }
}

class PaymentReceipt extends StatelessWidget {
  const PaymentReceipt({
    super.key,
    required this.purchase,
    required this.onDone,
  });

  final Purchase purchase;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.receipt_long_outlined, color: leaf, size: 34),
              const SizedBox(height: 8),
              const Text(
                'RUPA REMPAH MANISHA SOLO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Struk pembayaran',
                textAlign: TextAlign.center,
                style: TextStyle(color: ink.withValues(alpha: .75), fontSize: 12),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Divider(height: 1),
              ),
              ...purchase.items.entries.map(
                (entry) =>
                    _ReceiptItem(product: entry.key, quantity: entry.value),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),
              if (purchase.shippingCost > 0) ...[
                _ReceiptTotal(
                  label: 'Subtotal',
                  value: formatRupiah(purchase.subtotal),
                ),
                _ReceiptTotal(
                  label: 'Ongkir (${purchase.shippingService ?? '-'})',
                  value: formatRupiah(purchase.shippingCost),
                ),
              ],
              _ReceiptTotal(
                label: 'Total',
                value: formatRupiah(purchase.total),
              ),
              _ReceiptTotal(
                label: 'Pembayaran',
                value: formatRupiah(purchase.paid),
              ),
              _ReceiptTotal(
                label: 'Kembalian',
                value: formatRupiah(purchase.change),
              ),
              const SizedBox(height: 18),
              Text(
                'Terima kasih sudah berbelanja bersama kami.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ink.withValues(alpha: .75), fontSize: 12),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => printReceipt(purchase),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Cetak struk'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: onDone,
                style: OutlinedButton.styleFrom(
                  foregroundColor: leaf,
                  side: const BorderSide(color: leaf),
                ),
                child: const Text('Selesai'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> printReceipt(Purchase purchase) async {
    final document = pw.Document();
    final receiptFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      (76 + purchase.items.length * 10) * PdfPageFormat.mm,
      marginTop: 4 * PdfPageFormat.mm,
      marginBottom: 4 * PdfPageFormat.mm,
      marginLeft: 4 * PdfPageFormat.mm,
      marginRight: 4 * PdfPageFormat.mm,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: receiptFormat,
        build: (_) => [
          pw.Center(
            child: pw.Text(
              'Rupa Rempah Manisha Solo',
              style: pw.TextStyle(font: pw.Font.courierBold(), fontSize: 12),
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Center(
            child: pw.Text(
              'Struk pembayaran',
              style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'No: ${purchase.id}',
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
          pw.Text(
            'Tanggal: ${formatPurchaseDate(purchase.createdAt)}',
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
          pw.Divider(thickness: .6),
          for (final entry in purchase.items.entries)
            _printReceiptItem(entry.key, entry.value),
          pw.Divider(thickness: .6),
          if (purchase.shippingCost > 0) ...[
            _printReceiptTotal('Subtotal', purchase.subtotal),
            _printReceiptTotal(
              'Ongkir (${purchase.shippingService ?? '-'})',
              purchase.shippingCost,
            ),
          ],
          _printReceiptTotal('Total', purchase.total),
          _printReceiptTotal('Pembayaran', purchase.paid),
          _printReceiptTotal('Kembalian', purchase.change),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'Terima kasih sudah berbelanja',
              style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
            ),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(
      format: receiptFormat,
      dynamicLayout: false,
      forceCustomPrintPaper: true,
      onLayout: (_) => document.save(),
      name: 'struk-rupa-rempah-${purchase.id}',
    );
  }

  pw.Widget _printReceiptItem(Product product, int quantity) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Text(
              '${product.name} x$quantity',
              style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
            ),
          ),
          pw.SizedBox(width: 4),
          pw.Text(
            formatRupiah(product.price * quantity),
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
        ],
      ),
    );
  }

  pw.Widget _printReceiptTotal(String label, int value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(font: pw.Font.courier(), fontSize: 10),
          ),
          pw.Text(
            formatRupiah(value),
            style: pw.TextStyle(font: pw.Font.courierBold(), fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItem extends StatelessWidget {
  const _ReceiptItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              '${product.name} x$quantity',
              style: const TextStyle(color: ink, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatRupiah(product.price * quantity),
            style: const TextStyle(
              color: ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptTotal extends StatelessWidget {
  const _ReceiptTotal({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: ink, fontSize: 13)),
          Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

