import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/repositories/auth_repository.dart';
import 'data/services/preferences_service.dart';
import 'domain/models/product.dart';
import 'ui/features/auth/view_models/auth_view_model.dart';
import 'ui/features/catalog/view_models/catalog_view_model.dart';

const ink = Color(0xFF24352B);
const leaf = Color(0xFF3D6B4A);
const cream = Color(0xFFF8F5ED);
const callCenterNumber = '0856-4223-6040';
const storeAddress =
    'Jl. Samudra Pasai IX, Kadipiro, Kec. Banjarsari, Kota Surakarta, Jawa Tengah 57136';
const smsMessage =
    'Halo Rupa Rempah Manisha Solo, saya ingin memesan produk. Mohon informasinya, terima kasih.';

void main() => runApp(const RupaRempahApp());

class RupaRempahApp extends StatelessWidget {
  const RupaRempahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rupa Rempah',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: leaf),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: leaf, width: 1.5),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () async {
      final repository = AuthRepository(preferences: PreferencesService());
      final hasAccount = await repository.hasAccount();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              LoginScreen(repository: repository, hasAccount: hasAccount),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEAF1DD), cream],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  color: leaf,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Rupa Rempah',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Racikan baik untuk hari yang lebih baik',
                style: TextStyle(color: ink.withOpacity(.65)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.repository,
    required this.hasAccount,
  });

  final AuthRepository repository;
  final bool hasAccount;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final fullName = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  late bool isRegisterMode = !widget.hasAccount;
  late final AuthViewModel viewModel = AuthViewModel(
    repository: widget.repository,
  );

  @override
  void initState() {
    super.initState();
    isRegisterMode = !widget.hasAccount;
  }

  @override
  void dispose() {
    fullName.dispose();
    username.dispose();
    password.dispose();
    viewModel.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (isRegisterMode && !validateRegistration()) return;

    if (isRegisterMode) {
      await widget.repository.save(
        fullName.text.trim(),
        username.text.trim(),
        password.text,
      );
    }

    final valid = await viewModel.login(username.text, password.text);
    if (!mounted || !valid) return;
    final savedFullName = await widget.repository.fullName;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardScreen(
          fullName: savedFullName ?? username.text.trim(),
          repository: widget.repository,
        ),
      ),
    );
  }

  bool validateRegistration() {
    final validationMessage = switch ((
      fullName.text.trim().isEmpty,
      username.text.trim().isEmpty,
      password.text.isEmpty,
    )) {
      (true, _, _) => 'Nama lengkap wajib diisi.',
      (_, true, _) => 'Username wajib diisi.',
      (_, _, true) => 'Password wajib diisi.',
      _ => null,
    };

    if (validationMessage == null) return true;
    viewModel.showError(validationMessage);
    return false;
  }

  void resetForm() {
    fullName.clear();
    username.clear();
    password.clear();
    viewModel.errorMessage = null;
    if (mounted) setState(() {});
  }

  Widget buildSubmitButton(String label) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: viewModel.isLoading ? null : submit,
        style: FilledButton.styleFrom(
          backgroundColor: leaf,
          fixedSize: const Size.fromHeight(54),
          minimumSize: Size.zero,
          maximumSize: const Size.fromHeight(54),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: viewModel.isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }

  Widget buildResetButton() {
    return OutlinedButton(
      onPressed: viewModel.isLoading ? null : resetForm,
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        fixedSize: const Size.fromHeight(54),
        minimumSize: Size.zero,
        maximumSize: const Size.fromHeight(54),
        padding: EdgeInsets.zero,
        side: const BorderSide(color: leaf),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Text('Reset'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Rupa Rempah',
                        style: TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isRegisterMode
                            ? 'Buat akun untuk mulai berbelanja.'
                            : 'Masuk untuk melanjutkan belanja.',
                        style: TextStyle(color: ink.withOpacity(.62)),
                      ),
                      const SizedBox(height: 36),
                      if (isRegisterMode) ...[
                        const Text(
                          'Nama lengkap',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: fullName,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'contoh: Akmal Pratama',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      const Text(
                        'Username',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: username,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'contoh: pelanggan01',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Password',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: password,
                        obscureText: true,
                        onSubmitted: (_) => submit(),
                        decoration: const InputDecoration(
                          hintText: 'Masukkan password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      if (viewModel.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            viewModel.errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      const SizedBox(height: 26),
                      if (isRegisterMode)
                        Row(
                          children: [
                            Expanded(child: buildSubmitButton('Daftar')),
                            const SizedBox(width: 12),
                            Expanded(child: buildResetButton()),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(child: buildSubmitButton('Masuk')),
                            const SizedBox(width: 12),
                            Expanded(child: buildResetButton()),
                          ],
                        ),
                      const SizedBox(height: 14),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            setState(() {
                              isRegisterMode = !isRegisterMode;
                              viewModel.errorMessage = null;
                            });
                          },
                          child: Text(
                            isRegisterMode
                                ? 'Sudah punya akun? Masuk'
                                : 'Belum punya akun? Daftar',
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Center(
                        child: Text(
                          'Data login tersimpan di perangkat ini.',
                          style: TextStyle(
                            fontSize: 12,
                            color: ink.withOpacity(.52),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.fullName,
    required this.repository,
  });

  final String fullName;
  final AuthRepository repository;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final catalog = CatalogViewModel();
  String query = '';

  @override
  void dispose() {
    catalog.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleProducts = catalog.products.where((product) {
      final term = query.toLowerCase();
      return product.name.toLowerCase().contains(term) ||
          product.category.toLowerCase().contains(term);
    }).toList();

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        backgroundColor: cream,
        surfaceTintColor: cream,
        title: Semantics(
          label: 'Rupa Rempah',
          image: true,
          child: const Icon(Icons.spa_rounded, color: leaf, size: 29),
        ),
        actions: [
          IconButton(
            onPressed: () => showMenuSheet(context),
            icon: const Icon(Icons.more_horiz, color: ink),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${widget.fullName}',
                        style: const TextStyle(
                          color: leaf,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Temukan racikan favoritmu.',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        onChanged: (value) => setState(() => query = value),
                        decoration: const InputDecoration(
                          hintText: 'Cari produk atau kategori',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Produk pilihan',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                          Text(
                            '${visibleProducts.length} produk',
                            style: TextStyle(color: ink.withOpacity(.55)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                sliver: SliverToBoxAdapter(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columnCount = constraints.maxWidth >= 700 ? 3 : 2;
                      final columns = List.generate(
                        columnCount,
                        (_) => <Product>[],
                      );
                      for (
                        var index = 0;
                        index < visibleProducts.length;
                        index++
                      ) {
                        columns[index % columnCount].add(
                          visibleProducts[index],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (
                            var columnIndex = 0;
                            columnIndex < columns.length;
                            columnIndex++
                          ) ...[
                            if (columnIndex > 0) const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                children: [
                                  for (
                                    var productIndex = 0;
                                    productIndex < columns[columnIndex].length;
                                    productIndex++
                                  ) ...[
                                    if (productIndex > 0)
                                      const SizedBox(height: 16),
                                    buildProductCard(
                                      context,
                                      columns[columnIndex][productIndex],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          return Material(
            color: Colors.transparent,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Semantics(
                  button: catalog.itemCount > 0,
                  label: catalog.itemCount == 0
                      ? 'Total jual belum ada produk'
                      : 'Buka pembayaran, total ${formatRupiah(catalog.total)}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: catalog.itemCount == 0
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PaymentScreen(catalog: catalog),
                            ),
                          ),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: catalog.itemCount == 0
                            ? const Color(0xFFD8DED5)
                            : leaf,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              catalog.itemCount == 0
                                  ? 'Total Jual: belum ada produk'
                                  : 'Total Jual (${catalog.itemCount} item)',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            formatRupiah(catalog.total),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildProductCard(BuildContext context, Product product) {
    return ProductCard(
      product: product,
      quantity: catalog.quantityOf(product),
      onTapImage: () {
        catalog.add(product);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name} ditambahkan ke Total Jual.'),
            duration: const Duration(milliseconds: 900),
          ),
        );
      },
      onAdd: () => catalog.add(product),
      onRemove: () => catalog.remove(product),
      onTapName: () => showProduct(context, product),
    );
  }

  void showMenuSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 4, 24, 10),
              child: Text(
                'Bantuan & akun',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            menuTile(
              Icons.call_outlined,
              'Call Center',
              callCenterNumber,
              () => launchExternal(Uri(scheme: 'tel', path: callCenterNumber)),
            ),
            menuTile(
              Icons.sms_outlined,
              'SMS Center',
              'Kirim pesan ke Rupa Rempah',
              () => launchExternal(
                Uri(
                  scheme: 'sms',
                  path: callCenterNumber,
                  queryParameters: {'body': smsMessage},
                ),
              ),
            ),
            menuTile(
              Icons.location_on_outlined,
              'Lokasi / Maps',
              storeAddress,
              () => launchExternal(
                Uri.https('www.google.com', '/maps/search/', {
                  'api': '1',
                  'query': 'Rumah Rempah Manisha Solo, $storeAddress',
                }),
              ),
            ),
            menuTile(
              Icons.manage_accounts_outlined,
              'Update User & Password',
              'Kelola data login',
              () => showUpdate(context),
            ),
            menuTile(
              Icons.logout,
              'Logout',
              'Keluar dari akun',
              () => logout(context),
            ),
          ],
        ),
      ),
    );
  }

  ListTile menuTile(
    IconData icon,
    String title,
    String subtitle, [
    VoidCallback? action,
  ]) {
    return ListTile(
      leading: Icon(icon, color: leaf),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () {
        Navigator.pop(context);
        if (action != null) {
          action();
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(subtitle)));
        }
      },
    );
  }

  Future<void> launchExternal(Uri uri) async {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (launched || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Aplikasi yang diperlukan tidak tersedia.')),
    );
  }

  void logout(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) =>
            LoginScreen(repository: widget.repository, hasAccount: true),
      ),
      (_) => false,
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.quantity,
    required this.onTapImage,
    required this.onAdd,
    required this.onRemove,
    required this.onTapName,
  });

  final Product product;
  final int quantity;
  final VoidCallback onTapImage;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final VoidCallback onTapName;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: ink.withOpacity(.07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: onTapImage,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                  child: SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: ColoredBox(
                      color: const Color(0xFFFDFCF8),
                      child: Image.asset(
                        product.imagePath,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return ColoredBox(
                            color: Color(product.accent),
                            child: const Icon(
                              Icons.spa_outlined,
                              size: 48,
                              color: Colors.white,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              if (quantity > 0)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: leaf,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Dipilih $quantity',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.category,
                  style: const TextStyle(
                    color: leaf,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onTapName,
                  child: Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formatRupiah(product.price),
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (quantity > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _QuantityButton(icon: Icons.remove, onPressed: onRemove),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$quantity terpilih',
                            style: const TextStyle(
                              color: ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      _QuantityButton(icon: Icons.add, onPressed: onAdd),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: IconButton.filledTonal(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        color: leaf,
        tooltip: icon == Icons.add ? 'Tambah produk' : 'Kurangi produk',
      ),
    );
  }
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.catalog});

  final CatalogViewModel catalog;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final payment = TextEditingController();

  @override
  void dispose() {
    payment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.catalog.total;
    final paid =
        int.tryParse(payment.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        backgroundColor: cream,
        surfaceTintColor: cream,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Ringkasan pembelian',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                summaryRow('Total transaksi', formatRupiah(total)),
                const Divider(height: 28),
                TextField(
                  controller: payment,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Jumlah pembayaran',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 18),
                summaryRow(
                  'Kembalian',
                  paid >= total ? formatRupiah(paid - total) : 'Belum cukup',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: paid >= total ? () => confirmPayment(total, paid) : null,
            child: const Text('Konfirmasi pembayaran'),
          ),
        ],
      ),
    );
  }

  void confirmPayment(int total, int paid) {
    final purchasedQuantities = {
      for (final product in widget.catalog.products)
        if (widget.catalog.quantityOf(product) > 0)
          product: widget.catalog.quantityOf(product),
    };
    final change = paid - total;

    widget.catalog.clear();
    showDialog(
      context: context,
      builder: (_) => PaymentReceipt(
        purchasedQuantities: purchasedQuantities,
        total: total,
        paid: paid,
        change: change,
        onDone: () => Navigator.popUntil(context, (route) => route.isFirst),
      ),
    );
  }

  Widget summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: ink.withOpacity(.65)),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: const TextStyle(
            color: ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class PaymentReceipt extends StatelessWidget {
  const PaymentReceipt({
    super.key,
    required this.purchasedQuantities,
    required this.total,
    required this.paid,
    required this.change,
    required this.onDone,
  });

  final Map<Product, int> purchasedQuantities;
  final int total;
  final int paid;
  final int change;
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
                style: TextStyle(color: ink.withOpacity(.6), fontSize: 12),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Divider(height: 1),
              ),
              ...purchasedQuantities.entries.map(
                (entry) =>
                    _ReceiptItem(product: entry.key, quantity: entry.value),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1),
              ),
              _ReceiptTotal(label: 'Total', value: formatRupiah(total)),
              _ReceiptTotal(label: 'Pembayaran', value: formatRupiah(paid)),
              _ReceiptTotal(label: 'Kembalian', value: formatRupiah(change)),
              const SizedBox(height: 18),
              Text(
                'Terima kasih sudah berbelanja bersama kami.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ink.withOpacity(.7), fontSize: 12),
              ),
              const SizedBox(height: 14),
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

String formatRupiah(int value) {
  return 'Rp ${value.toString().replaceAllMapped(RegExp(r'(?=(\d{3})+(?!\d))'), (match) => '.')}';
}

void showProduct(BuildContext context, Product product) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.category,
            style: const TextStyle(color: leaf, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Text(
            product.description,
            style: TextStyle(color: ink.withOpacity(.72), height: 1.5),
          ),
          const SizedBox(height: 18),
          Text(
            formatRupiah(product.price),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
      ),
    ),
  );
}

void showUpdate(BuildContext context) {
  final user = TextEditingController();
  final pass = TextEditingController();

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Update User & Password',
        style: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: user,
            decoration: const InputDecoration(
              labelText: 'User',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: pass,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Password',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
      actions: [
        FilledButton(
          onPressed: () async {
            if (user.text.isEmpty || pass.text.isEmpty) return;
            final repository = AuthRepository(
              preferences: PreferencesService(),
            );
            final savedFullName = await repository.fullName;
            await repository.save(
              savedFullName ?? user.text,
              user.text,
              pass.text,
            );
            if (!context.mounted) return;
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Data akun berhasil diperbarui.')),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: leaf,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Update'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: ink),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}
