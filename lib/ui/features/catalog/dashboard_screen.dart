part of '../../../main.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.repository,
    required this.historyService,
    required this.firebaseConfigured,
  });

  final AppUser user;
  final AuthRepository repository;
  final PurchaseHistoryService historyService;
  final bool firebaseConfigured;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final catalog = CatalogViewModel();
  String query = '';
  late AppUser _user;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
  }

  @override
  void dispose() {
    catalog.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            tooltip: 'Bantuan dan akun',
            onPressed: () => showMenuSheet(context),
            icon: const Icon(Icons.more_horiz, color: ink),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          if (catalog.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (catalog.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: leaf, size: 48),
                  const SizedBox(height: 12),
                  Text(catalog.errorMessage!),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: catalog.loadProducts,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final visibleProducts = catalog.products.where((product) {
            final term = query.toLowerCase();
            return product.name.toLowerCase().contains(term) ||
                product.category.toLowerCase().contains(term);
          }).toList();

          return RefreshIndicator(
            color: leaf,
            onRefresh: () => catalog.loadProducts(),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${_user.fullName}',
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
                          labelText: 'Cari produk',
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
                            style: TextStyle(color: ink.withValues(alpha: .75)),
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

                      if (visibleProducts.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 54),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                color: leaf,
                                size: 44,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                query.isEmpty
                                    ? 'Belum ada produk di katalog.'
                                    : 'Produk tidak ditemukan.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (query.isNotEmpty)
                                TextButton(
                                  onPressed: () => setState(() => query = ''),
                                  child: const Text('Hapus pencarian'),
                                ),
                            ],
                          ),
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
          ),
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
                              builder: (_) => PaymentScreen(
                                catalog: catalog,
                                historyService: widget.historyService,
                                repository: widget.repository,
                              ),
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
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                                  scale: animation,
                                  child: FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                                ),
                            child: Text(
                              formatRupiah(catalog.total),
                              key: ValueKey(catalog.total),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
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
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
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
              Icons.history,
              'Riwayat pembelian',
              'Lihat transaksi yang pernah dibuat',
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      PurchaseHistoryScreen(service: widget.historyService),
                ),
              ),
            ),
            menuTile(
              Icons.manage_accounts_outlined,
              'Perbarui akun',
              'Ubah nama, username, atau password',
              () async {
                final updated = await showUpdate(
                  context,
                  widget.repository,
                  _user,
                );
                if (updated != null && mounted) {
                  setState(() => _user = updated);
                }
              },
            ),
            menuTile(
              Icons.logout,
              'Logout',
              'Keluar dari akun',
              () => _logout(
                Navigator.of(context),
                widget.repository,
                widget.firebaseConfigured,
              ),
            ),
            ],
          ),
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
}

/// Menampilkan gambar produk dari beberapa sumber:
/// - path aset (cth: `assets/products/...`) â†’ [Image.asset]
/// - data URI hasil upload (cth: `data:image/jpeg;base64,...`) â†’ [Image.memory]
/// - kosong / gagal dimuat â†’ fallback kotas warna aksen + ikon.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imagePath,
    required this.accent,
    this.fit = BoxFit.contain,
    this.iconSize = 40,
    this.placeholder,
  });

  final String imagePath;
  final int accent;
  final BoxFit fit;
  final double iconSize;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context) {
    if (imagePath.isEmpty) return placeholder ?? _fallback();

    if (imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder ?? _fallback(),
      );
    }

    if (imagePath.startsWith('data:image/')) {
      final bytes = decodeDataUri(imagePath);
      if (bytes == null) return placeholder ?? _fallback();
      return Image.memory(
        bytes,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder ?? _fallback(),
      );
    }

    // Path tidak dikenali.
    return placeholder ?? _fallback();
  }

  Widget _fallback() {
    return ColoredBox(
      color: Color(accent),
      child: Icon(Icons.spa_outlined, size: iconSize, color: Colors.white),
    );
  }
}

/// Mendekode data URI `data:image/...;base64,XXXX` menjadi [Uint8List].
Uint8List? decodeDataUri(String uri) {
  final comma = uri.indexOf(',');
  if (comma < 0) return null;
  final b64 = uri.substring(comma + 1).replaceAll(RegExp(r'\s'), '');
  if (b64.isEmpty) return null;
  try {
    return base64Decode(b64);
  } catch (_) {
    return null;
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
            color: ink.withValues(alpha: .07),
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
              Material(
                color: const Color(0xFFFDFCF8),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTapImage,
                  child: SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: ProductImage(
                      imagePath: product.imagePath,
                      accent: product.accent,
                      fit: BoxFit.contain,
                      iconSize: 48,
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
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: onTapName,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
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

