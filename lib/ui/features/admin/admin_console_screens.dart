import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../data/services/admin_api_service.dart';

const _adminInk = Color(0xFF24352B);
const _adminLeaf = Color(0xFF3D6B4A);
const _adminCream = Color(0xFFF8F5ED);
const _adminError = Color(0xFFB3261E);

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    super.key,
    required this.fullName,
    required this.onManageProducts,
    required this.onLogout,
  });

  final String fullName;
  final VoidCallback onManageProducts;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _adminCream,
      appBar: AppBar(
        title: const Text('Rupa Rempah · Admin'),
        backgroundColor: _adminCream,
        surfaceTintColor: _adminCream,
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: onLogout,
            icon: const Icon(Icons.logout, color: _adminInk),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(
            'Halo, $fullName',
            style: const TextStyle(
              color: _adminLeaf,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pilih pekerjaan yang ingin dikelola.',
            style: TextStyle(
              color: _adminInk,
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          _AdminAction(
            icon: Icons.inventory_2_outlined,
            title: 'Kelola produk',
            subtitle: 'Tambah, ubah, dan hapus katalog.',
            onTap: onManageProducts,
          ),
          const SizedBox(height: 10),
          _AdminAction(
            icon: Icons.people_outline,
            title: 'Data konsumen',
            subtitle: 'Buat akun dan ubah status akun konsumen.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerManagementScreen(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _AdminAction(
            icon: Icons.fact_check_outlined,
            title: 'Verifikasi pembayaran',
            subtitle: 'Periksa bukti transfer yang dikirim konsumen.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SalesReviewScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _AdminAction(
            icon: Icons.summarize_outlined,
            title: 'Laporan penjualan',
            subtitle: 'Tinjau periode tertentu dan ekspor laporan.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SalesReportsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminAction extends StatelessWidget {
  const _AdminAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        minVerticalPadding: 14,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(icon, color: _adminLeaf, size: 27),
        title: Text(
          title,
          style: const TextStyle(color: _adminInk, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, color: _adminInk),
        onTap: onTap,
      ),
    );
  }
}

class CustomerManagementScreen extends StatefulWidget {
  const CustomerManagementScreen({super.key});

  @override
  State<CustomerManagementScreen> createState() =>
      _CustomerManagementScreenState();
}

class _CustomerManagementScreenState extends State<CustomerManagementScreen> {
  final _api = AdminApiService();
  late Future<List<Map<String, dynamic>>> _customers = _api.customers();

  void _reload() => setState(() => _customers = _api.customers());

  Future<void> _addCustomer() async {
    final result = await showDialog<_NewCustomer>(
      context: context,
      builder: (context) => const _CustomerFormDialog(),
    );
    if (result == null) return;
    try {
      await _api.createCustomer(
        fullName: result.fullName,
        username: result.username,
        password: result.password,
      );
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun konsumen berhasil dibuat.')),
      );
    } catch (error) {
      if (!mounted) return;
      _showError(error);
    }
  }

  Future<void> _editCustomer(Map<String, dynamic> customer) async {
    final name = TextEditingController(
      text: customer['full_name']?.toString() ?? '',
    );
    var active = _isActive(customer['is_active']);
    final id = _asInt(customer['id']);
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: _adminCream,
          title: const Text('Ubah data konsumen'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Akun aktif'),
                value: active,
                onChanged: (value) => setDialogState(() => active = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (save != true) {
      name.dispose();
      return;
    }
    try {
      await _api.updateCustomer(id: id, fullName: name.text, isActive: active);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      name.dispose();
    }
  }

  Future<void> _deactivate(Map<String, dynamic> customer) async {
    final id = _asInt(customer['id']);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nonaktifkan akun?'),
        content: Text(
          'Akun ${customer['username'] ?? ''} tidak dapat digunakan untuk masuk.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _api.deactivateCustomer(id);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _adminCream,
      appBar: AppBar(
        title: const Text('Data konsumen'),
        backgroundColor: _adminCream,
        surfaceTintColor: _adminCream,
        actions: [
          IconButton(
            tooltip: 'Tambah konsumen',
            onPressed: _addCustomer,
            icon: const Icon(Icons.person_add_alt_1, color: _adminInk),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _customers,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingState(label: 'Memuat data konsumen');
          }
          if (snapshot.hasError) {
            return _ErrorState(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final customers = snapshot.data ?? [];
          if (customers.isEmpty) {
            return const _EmptyState(
              icon: Icons.people_outline,
              title: 'Belum ada akun konsumen',
              detail: 'Buat akun untuk menambahkan konsumen ke database.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: customers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final customer = customers[index];
                final active = _isActive(customer['is_active']);
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    title: Text(
                      customer['full_name']?.toString() ?? '',
                      style: const TextStyle(
                        color: _adminInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '@${customer['username'] ?? ''} · '
                      '${active ? 'Aktif' : 'Nonaktif'}'
                      '${customer['email'] == null ? '' : '\n${customer['email']}'}',
                    ),
                    isThreeLine: customer['email'] != null,
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Aksi konsumen',
                      onSelected: (action) {
                        if (action == 'edit') _editCustomer(customer);
                        if (action == 'deactivate') _deactivate(customer);
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Ubah data'),
                        ),
                        if (active)
                          const PopupMenuItem(
                            value: 'deactivate',
                            child: Text('Nonaktifkan'),
                          ),
                      ],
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

class _NewCustomer {
  const _NewCustomer(this.fullName, this.username, this.password);
  final String fullName;
  final String username;
  final String password;
}

class _CustomerFormDialog extends StatefulWidget {
  const _CustomerFormDialog();

  @override
  State<_CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<_CustomerFormDialog> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty ||
        _username.text.trim().length < 3 ||
        _password.text.length < 10) {
      setState(() {
        _error =
            'Isi nama, username minimal 3 karakter, dan password minimal 10 karakter.';
      });
      return;
    }
    Navigator.pop(
      context,
      _NewCustomer(_name.text.trim(), _username.text.trim(), _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _adminCream,
      title: const Text('Tambah konsumen'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama lengkap'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _username,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (minimal 10 karakter)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: _adminError)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Buat akun')),
      ],
    );
  }
}

class SalesReviewScreen extends StatefulWidget {
  const SalesReviewScreen({super.key});

  @override
  State<SalesReviewScreen> createState() => _SalesReviewScreenState();
}

class _SalesReviewScreenState extends State<SalesReviewScreen> {
  final _api = AdminApiService();
  late Future<List<Map<String, dynamic>>> _sales = _api.sales();
  bool _busy = false;

  void _reload() => setState(() => _sales = _api.sales());

  Future<void> _review(Map<String, dynamic> sale) async {
    final saleId = _asInt(sale['id']);
    setState(() => _busy = true);
    try {
      final proof = await _api.paymentProof(saleId);
      if (!mounted) return;
      final approve = await showDialog<bool>(
        context: context,
        builder: (context) => _ProofReviewDialog(sale: sale, proof: proof),
      );
      if (approve == null) return;
      await _api.reviewPayment(saleId: saleId, approve: approve);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Pembayaran ditandai lunas.'
                : 'Bukti pembayaran ditolak.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _adminCream,
      appBar: AppBar(
        title: const Text('Verifikasi pembayaran'),
        backgroundColor: _adminCream,
        surfaceTintColor: _adminCream,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _sales,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingState(label: 'Memuat transaksi');
          }
          if (snapshot.hasError) {
            return _ErrorState(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final pending = (snapshot.data ?? [])
              .where(
                (sale) =>
                    sale['payment_status'] == 'pending' &&
                    (sale['has_proof'] == true || sale['has_proof'] == 1),
              )
              .toList();
          if (pending.isEmpty) {
            return const _EmptyState(
              icon: Icons.fact_check_outlined,
              title: 'Tidak ada bukti menunggu',
              detail: 'Transaksi yang mengirim bukti akan muncul di sini.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: pending.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final sale = pending[index];
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  title: Text(
                    sale['order_id']?.toString() ?? 'Transaksi',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${sale['customer_name'] ?? 'Konsumen'} · '
                    '${_formatMoney(_asInt(sale['total']))}',
                  ),
                  trailing: const Icon(
                    Icons.receipt_long_outlined,
                    color: _adminLeaf,
                  ),
                  onTap: _busy ? null : () => _review(sale),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ProofReviewDialog extends StatelessWidget {
  const _ProofReviewDialog({required this.sale, required this.proof});

  final Map<String, dynamic> sale;
  final Uint8List proof;

  bool get _isPdf =>
      proof.length >= 4 && String.fromCharCodes(proof.take(4)) == '%PDF';

  @override
  Widget build(BuildContext context) {
    final saleId = _asInt(sale['id']);
    return AlertDialog(
      backgroundColor: _adminCream,
      title: Text('Bukti ${sale['order_id'] ?? ''}'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: _isPdf
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 50,
                      color: _adminLeaf,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Bukti berupa PDF. Buka pratinjau cetak untuk memeriksa.',
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Printing.layoutPdf(
                        onLayout: (_) async => proof,
                        name: 'bukti-pembayaran-$saleId',
                      ),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Buka PDF'),
                    ),
                  ],
                )
              : Image.memory(
                  proof,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Text(
                    'Bukti tidak dapat ditampilkan sebagai gambar.',
                  ),
                ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Tolak bukti'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Terima pembayaran'),
        ),
      ],
    );
  }
}

class SalesReportsScreen extends StatefulWidget {
  const SalesReportsScreen({super.key});

  @override
  State<SalesReportsScreen> createState() => _SalesReportsScreenState();
}

class _SalesReportsScreenState extends State<SalesReportsScreen> {
  final _api = AdminApiService();
  late DateTimeRange _range = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month),
    end: DateTime.now(),
  );
  Map<String, dynamic>? _report;
  bool _loading = true;
  String? _error;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _api.report(
        from: _date(_range.start),
        to: _date(_range.end),
      );
      if (mounted) setState(() => _report = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _chooseRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _range,
      helpText: 'Pilih periode laporan',
    );
    if (range == null) return;
    setState(() => _range = range);
    await _load();
  }

  Future<void> _exportExcel() async {
    final report = _report;
    if (report == null) return;
    setState(() => _exporting = true);
    try {
      final bytes = _xlsxBytes(report);
      final fileName = 'laporan-penjualan-${_date(_range.start)}.xlsx';
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan laporan Excel',
        fileName: fileName,
        bytes: Uint8List.fromList(bytes),
      );
      if (!mounted || savedPath == null) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Laporan disimpan: $savedPath')));
    } catch (error) {
      if (mounted) _showExportError(error);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportPdf() async {
    final report = _report;
    if (report == null) return;
    setState(() => _exporting = true);
    try {
      final document = _reportPdf(report);
      await Printing.layoutPdf(
        name: 'laporan-penjualan-${_date(_range.start)}',
        onLayout: (_) => document.save(),
      );
    } catch (error) {
      if (mounted) _showExportError(error);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showExportError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final sales = report?['data'] is List
        ? (report!['data'] as List).whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];
    return Scaffold(
      backgroundColor: _adminCream,
      appBar: AppBar(
        title: const Text('Laporan penjualan'),
        backgroundColor: _adminCream,
        surfaceTintColor: _adminCream,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          OutlinedButton.icon(
            onPressed: _loading ? null : _chooseRange,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text('${_date(_range.start)} s.d. ${_date(_range.end)}'),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const _LoadingState(label: 'Memuat laporan penjualan')
          else if (_error != null)
            _ErrorState(message: _error!, onRetry: _load)
          else if (sales.isEmpty)
            const _EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Belum ada penjualan pada periode ini',
              detail: 'Pilih periode lain untuk melihat transaksi yang lunas.',
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _adminLeaf,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${report?['count'] ?? sales.length} transaksi lunas',
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatMoney(_asInt(report?['total'])),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _exporting ? null : _exportExcel,
                    icon: const Icon(Icons.table_view_outlined),
                    label: const Text('Excel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _exporting ? null : _exportPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('PDF'),
                  ),
                ),
              ],
            ),
            if (_exporting)
              const Padding(
                padding: EdgeInsets.all(12),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 10),
            for (final sale in sales) ...[
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                title: Text(
                  sale['order_id']?.toString() ?? 'Transaksi',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${sale['customer_name'] ?? 'Konsumen'}\n'
                  '${sale['created_at'] ?? ''}',
                ),
                isThreeLine: true,
                trailing: Text(
                  _formatMoney(_asInt(sale['total'])),
                  style: const TextStyle(
                    color: _adminInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

pw.Document _reportPdf(Map<String, dynamic> report) {
  final document = pw.Document();
  final sales = (report['data'] as List).whereType<Map<String, dynamic>>();
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (_) => [
        pw.Text(
          'Laporan Penjualan Rupa Rempah',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Text('Periode: ${report['from']} sampai ${report['to']}'),
        pw.Text('Transaksi: ${report['count']}'),
        pw.Text('Total: ${_formatMoney(_asInt(report['total']))}'),
        pw.SizedBox(height: 16),
        for (final sale in sales) ...[
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(vertical: 7),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide()),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${sale['order_id']} · ${sale['customer_name']}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  '${sale['created_at']} · ${sale['payment_method']} · '
                  '${_formatMoney(_asInt(sale['total']))}',
                ),
                for (final item
                    in (sale['items'] as List)
                        .whereType<Map<String, dynamic>>())
                  pw.Text(
                    '${item['name']} x${item['quantity']} '
                    '(${_formatMoney(_asInt(item['price']))})',
                  ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
  return document;
}

List<int> _xlsxBytes(Map<String, dynamic> report) {
  final sales = (report['data'] as List).whereType<Map<String, dynamic>>();
  final rows = <List<Object?>>[
    [
      'Order ID',
      'Konsumen',
      'Tanggal',
      'Produk',
      'Subtotal',
      'Ongkir',
      'Total',
      'Status',
    ],
    for (final sale in sales)
      [
        sale['order_id'],
        sale['customer_name'],
        sale['created_at'],
        (sale['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map((item) => '${item['name']} x${item['quantity']}')
            .join(', '),
        _asInt(sale['subtotal']),
        _asInt(sale['shipping_cost']),
        _asInt(sale['total']),
        sale['payment_status'],
      ],
  ];
  String columnName(int index) {
    var value = index + 1;
    var result = '';
    while (value > 0) {
      final remainder = (value - 1) % 26;
      result = String.fromCharCode(65 + remainder) + result;
      value = (value - remainder - 1) ~/ 26;
    }
    return result;
  }

  String escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  final sheetRows = <String>[];
  for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) {
    final cells = <String>[];
    for (
      var columnIndex = 0;
      columnIndex < rows[rowIndex].length;
      columnIndex++
    ) {
      final value = rows[rowIndex][columnIndex];
      final ref = '${columnName(columnIndex)}${rowIndex + 1}';
      if (value is num) {
        cells.add('<c r="$ref"><v>$value</v></c>');
      } else {
        cells.add(
          '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">'
          '${escapeXml(value?.toString() ?? '')}</t></is></c>',
        );
      }
    }
    sheetRows.add('<row r="${rowIndex + 1}">${cells.join()}</row>');
  }
  final files = <String, String>{
    '[Content_Types].xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '</Types>',
    '_rels/.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="Penjualan" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '</Relationships>',
    'xl/worksheets/sheet1.xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<sheetData>${sheetRows.join()}</sheetData></worksheet>',
  };
  final archive = Archive();
  for (final entry in files.entries) {
    final bytes = utf8.encode(entry.value);
    archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive);
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 12),
        Text(label, style: const TextStyle(color: _adminInk)),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 40, color: _adminLeaf),
          const SizedBox(height: 12),
          const Text(
            'Data tidak dapat dimuat.',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: _adminLeaf),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _adminInk,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(detail, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

String _formatMoney(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}';

int _asInt(Object? value) =>
    value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;

bool _isActive(Object? value) =>
    value == true || value == 1 || value?.toString() == '1';
