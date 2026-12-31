part of '../../../main.dart';

class AdminProductScreen extends StatefulWidget {
  const AdminProductScreen({super.key, this.onProductsChanged});

  final VoidCallback? onProductsChanged;

  @override
  State<AdminProductScreen> createState() => _AdminProductScreenState();
}

class _AdminProductScreenState extends State<AdminProductScreen> {
  final _productRepository = ProductRepository();
  List<Product> _products = [];
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final products = await _productRepository.getProducts();
      if (mounted) setState(() => _products = products);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _errorMessage = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notifyProductsChanged() => widget.onProductsChanged?.call();

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('${product.name} akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: errorInk),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _productRepository.deleteProduct(product.id!);
      _notifyProductsChanged();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  void _openForm({Product? product}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(
          product: product,
          onSaved: _notifyProductsChanged,
        ),
      ),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Produk'),
        backgroundColor: cream,
        surfaceTintColor: cream,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: ink),
            tooltip: 'Tambah produk',
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Produk tidak dapat dimuat: $_errorMessage',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : _products.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 64, color: leaf),
                  const SizedBox(height: 12),
                  const Text('Belum ada produk.'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah produk'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: leaf,
              onRefresh: _load,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
              itemCount: _products.length,
              separatorBuilder: (context, idx) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final p = _products[index];
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 54,
                      height: 54,
                      child: ProductImage(
                        imagePath: p.imagePath,
                        accent: p.accent,
                        fit: BoxFit.cover,
                        iconSize: 26,
                      ),
                    ),
                  ),
                  title: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  subtitle: Text(
                    '${p.category} · ${formatRupiah(p.price)}',
                    style: TextStyle(color: ink.withValues(alpha: .75)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: leaf),
                        tooltip: 'Edit',
                        onPressed: () => _openForm(product: p),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: errorInk),
                        tooltip: 'Hapus',
                        onPressed: () => _delete(p),
                      ),
                    ],
                  ),
                );
              },
            ),
            ),
    );
  }
}

// â”€â”€ Product Form Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product, required this.onSaved});

  final Product? product;
  final VoidCallback onSaved;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productRepository = ProductRepository();

  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _description;
  late final TextEditingController _price;

  /// Data URI gambar hasil upload ("data:image/jpeg;base64,...").
  /// Null berarti belum ada gambar baru yang dipilih.
  String? _imageData;

  /// Path gambar yang sudah tersimpan (aset atau data URI) saat mode edit.
  late final String _existingImagePath;

  bool _saving = false;
  String? _imageError;
  String? _saveError;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _category = TextEditingController(text: p?.category ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(text: p != null ? p.price.toString() : '');
    _existingImagePath = p?.imagePath ?? '';
    // Saat edit, jika gambar lama hasil upload (data URI), tampilkan langsung.
    if (_existingImagePath.startsWith('data:image/')) {
      _imageData = _existingImagePath;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final imagePath = _resolveImagePath();
    if (imagePath == null) {
      setState(() {
        _imageError = 'Gambar produk wajib diunggah.';
        _saving = false;
      });
      return;
    }

    setState(() {
      _saving = true;
      _imageError = null;
      _saveError = null;
    });

    try {
      final product = Product(
        id: widget.product?.id,
        name: _name.text.trim(),
        category: _category.text.trim(),
        description: _description.text.trim(),
        price: int.parse(_price.text.trim()),
        imagePath: imagePath,
        accent: widget.product?.accent ?? 0xFF3D6B4A,
      );

      if (_isEditing) {
        await _productRepository.updateProduct(product);
      } else {
        await _productRepository.addProduct(product);
      }

      widget.onSaved();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  /// Menentukan path gambar yang akan disimpan:
  /// - ada upload baru â†’ gunakan data URI baru,
  /// - sedang edit tanpa upload baru â†’ pertahankan gambar lama,
  /// - produk baru tanpa gambar â†’ null (validasi gagal).
  String? _resolveImagePath() {
    if (_imageData != null && _imageData!.isNotEmpty) return _imageData;
    if (_isEditing && _existingImagePath.isNotEmpty) return _existingImagePath;
    return null;
  }

  bool get _hasImage =>
      (_imageData != null && _imageData!.isNotEmpty) ||
      (_isEditing && _existingImagePath.isNotEmpty);

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final bytes = result.files.single.bytes;
    if (bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membaca berkas gambar.')),
      );
      return;
    }

    final dataUri = _encodeImageToDataUri(bytes);
    if (dataUri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Format gambar tidak didukung.')),
      );
      return;
    }

    setState(() {
      _imageData = dataUri;
      _imageError = null;
    });
  }

  void _clearImage() {
    // Menghapus hanya membuang pilihan baru; saat edit tetap memakai gambar lama.
    setState(() => _imageData = null);
  }

  /// Mengecilkan & mengompres gambar, lalu mengembalikannya sebagai data URI
  /// agar ukurannya kecil untuk disimpan di database.
  String? _encodeImageToDataUri(Uint8List raw) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) return null;

    const maxSide = 600;
    img.Image resized = decoded;
    if (decoded.width > maxSide || decoded.height > maxSide) {
      final landscape = decoded.width >= decoded.height;
      resized = img.copyResize(
        decoded,
        width: landscape ? maxSide : null,
        height: landscape ? null : maxSide,
      );
    }

    final jpg = img.encodeJpg(resized, quality: 82);
    return 'data:image/jpeg;base64,${base64Encode(Uint8List.fromList(jpg))}';
  }

  Widget _buildImagePreview() {
    final current = (_imageData != null && _imageData!.isNotEmpty)
        ? _imageData
        : (_isEditing ? _existingImagePath : '');
    if (current != null && current.isNotEmpty) {
      return ProductImage(
        imagePath: current,
        accent: widget.product?.accent ?? 0xFF3D6B4A,
        fit: BoxFit.contain,
        iconSize: 48,
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 40,
          color: ink.withValues(alpha: .75),
        ),
        const SizedBox(height: 8),
        Text(
          'Pilih gambar produk',
          style: TextStyle(color: ink.withValues(alpha: .75)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Produk' : 'Tambah Produk'),
        backgroundColor: cream,
        surfaceTintColor: cream,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(
                controller: _name,
                label: 'Nama produk',
                hint: 'cth: Sabun Cair Herbal',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              _field(
                controller: _category,
                label: 'Kategori',
                hint: 'cth: Perawatan tubuh',
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              _field(
                controller: _description,
                label: 'Deskripsi',
                hint: 'Jelaskan produk secara singkat',
                maxLines: 3,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              _field(
                controller: _price,
                label: 'Harga (Rp)',
                hint: 'cth: 25000',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                  if (int.tryParse(v.trim()) == null) {
                    return 'Masukkan angka';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Unggah gambar dari lokal alih-alih mengetik path.
              const Text(
                'Gambar produk',
                style: TextStyle(fontWeight: FontWeight.w600, color: ink),
              ),
              const SizedBox(height: 8),
              Semantics(
                button: true,
                label: 'Pilih gambar produk',
                child: InkWell(
                  onTap: _saving ? null : _pickImage,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 180,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: leaf, width: 1.5),
                    ),
                    child: _buildImagePreview(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickImage,
                    icon: const Icon(Icons.upload_outlined),
                    label: Text(_hasImage ? 'Ganti gambar' : 'Pilih gambar'),
                  ),
                  if (_imageData != null && _imageData!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _saving ? null : _clearImage,
                      style: TextButton.styleFrom(foregroundColor: errorInk),
                      child: const Text('Hapus'),
                    ),
                  ],
                ],
              ),
              if (_imageError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _imageError!,
                    style: const TextStyle(color: errorInk),
                  ),
                ),
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _saveError!,
                    style: const TextStyle(color: errorInk),
                  ),
                ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(backgroundColor: leaf),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEditing ? 'Simpan perubahan' : 'Tambah produk'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, color: ink),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}
