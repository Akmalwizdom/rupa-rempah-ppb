part of '../../../main.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.catalog,
    required this.historyService,
    required this.repository,
  });

  final CatalogViewModel catalog;
  final PurchaseHistoryService historyService;
  final AuthRepository repository;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const List<Map<String, String>> _couriers = [
    {'code': 'jne', 'label': 'JNE'},
    {'code': 'pos', 'label': 'POS Indonesia'},
    {'code': 'tiki', 'label': 'TIKI'},
    {'code': 'jnt', 'label': 'J&T Express'},
    {'code': 'sicepat', 'label': 'SiCepat'},
  ];

  static const Map<String, String> _channelLogos = {
    'qris': 'assets/logos/qris.svg',
    'gopay': 'assets/logos/gopay.svg',
    'shopeepay': 'assets/logos/shopeepay.svg',
    'bca': 'assets/logos/bank-central-asia.svg',
    'bni': 'assets/logos/bank-negara-indonesia-bni.svg',
    'bri': 'assets/logos/bank-bri.svg',
    'mandiri': 'assets/logos/bank-mandiri-2016.svg',
    'permata': 'assets/logos/Permata_Bank_(2024).svg',
    'cimb': 'assets/logos/CIMB_Niaga_logo.svg',
    'alfamart': 'assets/logos/Alfamart_logo.svg',
    'indomaret': 'assets/logos/Indomaret.svg',
  };

  Widget _channelLogo(String code, String type) {
    final asset = _channelLogos[code];
    return Container(
      width: 48,
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: ink.withValues(alpha: 0.1)),
      ),
      alignment: Alignment.center,
      child: asset != null
          ? SvgPicture.asset(asset, fit: BoxFit.contain)
          : Icon(_channelIcon(type), color: leaf, size: 18),
    );
  }

  static const List<Map<String, String>> _paymentChannels = [
    {
      'code': 'qris',
      'label': 'QRIS',
      'subtitle': 'Scan dari GoPay, ShopeePay, DANA, OVO, m-banking',
      'type': 'ewallet',
    },
    {
      'code': 'gopay',
      'label': 'GoPay',
      'subtitle': 'Bayar lewat aplikasi Gojek / QR GoPay',
      'type': 'ewallet',
    },
    {
      'code': 'shopeepay',
      'label': 'ShopeePay',
      'subtitle': 'Bayar lewat aplikasi Shopee',
      'type': 'ewallet',
    },
    {
      'code': 'bca',
      'label': 'BCA Virtual Account',
      'subtitle': 'Transfer otomatis via BCA',
      'type': 'bank',
    },
    {
      'code': 'bni',
      'label': 'BNI Virtual Account',
      'subtitle': 'Transfer otomatis via BNI',
      'type': 'bank',
    },
    {
      'code': 'bri',
      'label': 'BRI Virtual Account',
      'subtitle': 'Transfer otomatis via BRI',
      'type': 'bank',
    },
    {
      'code': 'mandiri',
      'label': 'Mandiri Bill',
      'subtitle': 'Transfer via Mandiri e-Channel / Livin',
      'type': 'bank',
    },
    {
      'code': 'permata',
      'label': 'Permata Virtual Account',
      'subtitle': 'Transfer otomatis via Permata',
      'type': 'bank',
    },
    {
      'code': 'cimb',
      'label': 'CIMB Niaga Virtual Account',
      'subtitle': 'Transfer otomatis via CIMB Niaga',
      'type': 'bank',
    },
    {
      'code': 'alfamart',
      'label': 'Alfamart',
      'subtitle': 'Bayar tunai di gerai Alfamart / Alfamidi',
      'type': 'store',
    },
    {
      'code': 'indomaret',
      'label': 'Indomaret',
      'subtitle': 'Bayar tunai di gerai Indomaret',
      'type': 'store',
    },
    {
      'code': 'manual_transfer',
      'label': 'Transfer Bank Manual',
      'subtitle': 'Transfer ke rekening toko & unggah bukti bayar',
      'type': 'manual',
    },
  ];

  final destinationQuery = TextEditingController();
  final RajaOngkirService _rajaOngkir = RajaOngkirService();
  late final MidtransService _midtrans = MidtransService(
    tokenProvider: () => widget.repository.token,
  );
  Timer? _searchDebounce;
  bool isCreatingMidtrans = false;

  String selectedCourier = 'jne';
  String selectedPaymentChannel = 'qris';

  List<RajaOngkirDestination> destinationResults = [];
  RajaOngkirDestination? selectedDestination;
  bool isSearchingDestination = false;

  List<RajaOngkirCostOption> shippingOptions = [];
  RajaOngkirCostOption? selectedShipping;
  bool isCheckingCost = false;
  String? shippingError;

  int get _estimatedWeightGrams {
    final totalQty = selectedItems(
      widget.catalog,
    ).values.fold<int>(0, (sum, qty) => sum + qty);
    return (totalQty * 250).clamp(250, 30000);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    destinationQuery.dispose();
    super.dispose();
  }

  void _onDestinationChanged(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    setState(() {
      selectedDestination = null;
      shippingOptions = [];
      selectedShipping = null;
      shippingError = null;
      if (trimmed.length < 3) {
        destinationResults = [];
        isSearchingDestination = false;
      }
    });
    if (trimmed.length < 3) return;
    _searchDebounce = Timer(
      const Duration(milliseconds: 600),
      _searchDestination,
    );
  }

  Future<void> _searchDestination() async {
    final query = destinationQuery.text.trim();
    if (query.length < 3) {
      setState(
        () => shippingError = 'Masukkan minimal 3 huruf kota/kecamatan.',
      );
      return;
    }

    setState(() {
      isSearchingDestination = true;
      shippingError = null;
      destinationResults = [];
      selectedDestination = null;
      shippingOptions = [];
      selectedShipping = null;
    });

    try {
      final results = await _rajaOngkir.searchDestinations(query);
      if (!mounted) return;
      setState(() {
        destinationResults = results;
        if (results.isEmpty) {
          shippingError = 'Tujuan "$query" tidak ditemukan.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        shippingError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => isSearchingDestination = false);
    }
  }

  Future<void> _checkShippingCost() async {
    final destination = selectedDestination;
    if (destination == null) {
      setState(() => shippingError = 'Pilih lokasi tujuan terlebih dahulu.');
      return;
    }

    setState(() {
      isCheckingCost = true;
      shippingError = null;
      shippingOptions = [];
      selectedShipping = null;
    });

    try {
      final options = await _rajaOngkir.calculateCost(
        destinationId: destination.id,
        weightGrams: _estimatedWeightGrams,
        courier: selectedCourier,
      );
      if (!mounted) return;
      final sorted = [...options]..sort((a, b) => a.cost.compareTo(b.cost));
      setState(() {
        shippingOptions = sorted;
        if (sorted.isNotEmpty) {
          selectedShipping = sorted.first;
        } else {
          shippingError = 'Layanan ongkir tidak tersedia untuk kurir ini.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        shippingError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => isCheckingCost = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = widget.catalog.total;
    final shippingCost = selectedShipping?.cost ?? 0;
    final total = subtotal + shippingCost;
    final canConfirm = selectedShipping != null;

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
          const Text(
            'Produk yang dipilih',
            style: TextStyle(
              color: ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...selectedItems(widget.catalog).entries.map(
            (entry) => _PaymentItem(product: entry.key, quantity: entry.value),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ink.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pengiriman',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                        color: ink,
                      ),
                    ),
                    Text(
                      'RajaOngkir',
                      style: TextStyle(
                        color: ink.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Dari Kadipiro, Banjarsari, Surakarta Â· Berat ${_estimatedWeightGrams}g',
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.78),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: destinationQuery,
                  textInputAction: TextInputAction.search,
                  onChanged: _onDestinationChanged,
                  onSubmitted: (_) {
                    _searchDebounce?.cancel();
                    _searchDestination();
                  },
                  decoration: InputDecoration(
                    labelText: 'Kota atau kecamatan tujuan',
                    hintText: 'Ketik minimal 3 huruf, mis. Semarang',
                    fillColor: cream,
                    prefixIcon: Icon(
                      Icons.location_on_outlined,
                      color: ink.withValues(alpha: 0.72),
                    ),
                    suffixIcon: isSearchingDestination
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: leaf,
                              ),
                            ),
                          )
                        : (destinationQuery.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Hapus',
                                  icon: Icon(
                                    Icons.close,
                                    size: 18,
                                    color: ink.withValues(alpha: 0.72),
                                  ),
                                  onPressed: () {
                                    _searchDebounce?.cancel();
                                    destinationQuery.clear();
                                    setState(() {
                                      destinationResults = [];
                                      selectedDestination = null;
                                      shippingOptions = [];
                                      selectedShipping = null;
                                      shippingError = null;
                                    });
                                  },
                                )
                              : null),
                    labelStyle: TextStyle(color: ink.withValues(alpha: 0.78)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: ink.withValues(alpha: 0.16),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: leaf, width: 1.5),
                    ),
                  ),
                ),
                if (destinationResults.isNotEmpty &&
                    selectedDestination == null) ...[
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ink.withValues(alpha: 0.14)),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: destinationResults.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: ink.withValues(alpha: 0.08),
                      ),
                      itemBuilder: (context, index) {
                        final dest = destinationResults[index];
                        return InkWell(
                          onTap: () {
                            _searchDebounce?.cancel();
                            destinationQuery.text = dest.label;
                            FocusScope.of(context).unfocus();
                            setState(() {
                              selectedDestination = dest;
                              destinationResults = [];
                              shippingOptions = [];
                              selectedShipping = null;
                            });
                            _checkShippingCost();
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            alignment: Alignment.centerLeft,
                            child: Text(
                              dest.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: ink),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCourier,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kurir',
                    fillColor: cream,
                    labelStyle: TextStyle(color: ink.withValues(alpha: 0.78)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: ink.withValues(alpha: 0.16),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: leaf, width: 1.5),
                    ),
                  ),
                  items: _couriers
                      .map(
                        (c) => DropdownMenuItem(
                          value: c['code'],
                          child: Text(c['label']!),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      selectedCourier = value;
                      shippingOptions = [];
                      selectedShipping = null;
                    });
                    if (selectedDestination != null) _checkShippingCost();
                  },
                ),
                if (isCheckingCost) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: leaf,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Menghitung ongkos kirim...',
                        style: TextStyle(
                          color: ink.withValues(alpha: 0.78),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
                if (shippingError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    shippingError!,
                    style: const TextStyle(
                      color: Color(0xFFB3261E),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (shippingOptions.isNotEmpty && selectedShipping != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Layanan ongkir',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ink.withValues(alpha: 0.85),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final active = selectedShipping!;
                      final subtitleParts = [
                        active.formattedEtd,
                        if (active.cleanDescription != null)
                          active.cleanDescription!,
                      ];
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: shippingOptions.length > 1
                            ? _showShippingOptionSheet
                            : null,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F7F3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: leaf, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.local_shipping_outlined,
                                color: leaf,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${active.cleanServiceName} Â· ${formatRupiah(active.cost)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: ink,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitleParts.join(' Â· '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: ink.withValues(alpha: 0.78),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (shippingOptions.length > 1) ...[
                                const SizedBox(width: 8),
                                const Text(
                                  'Ubah',
                                  style: TextStyle(
                                    color: leaf,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.chevron_right,
                                  color: leaf,
                                  size: 18,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                summaryRow('Subtotal produk', formatRupiah(subtotal)),
                const SizedBox(height: 8),
                summaryRow('Ongkos kirim', formatRupiah(shippingCost)),
                const Divider(height: 24),
                summaryRow('Total pembayaran', formatRupiah(total)),
                const Divider(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Metode pembayaran',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ink,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final selected = _paymentChannels.firstWhere(
                      (c) => c['code'] == selectedPaymentChannel,
                    );
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _showPaymentMethodSheet,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: cream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: ink.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: [
                            _channelLogo(
                              selected['code']!,
                              selected['type']!,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selected['label']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    selected['subtitle']!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: ink.withValues(alpha: 0.78),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Ubah',
                              style: TextStyle(
                                color: leaf,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right,
                              color: leaf,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: (canConfirm && !isCreatingMidtrans)
                ? (selectedPaymentChannel == 'manual_transfer'
                      ? _startManualTransferPayment
                      : _startMidtransPayment)
                : null,
            child: isCreatingMidtrans
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Bayar sekarang'),
          ),
        ],
      ),
    );
  }

  Future<void> _showShippingOptionSheet() async {
    final picked = await showModalBottomSheet<RajaOngkirCostOption>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.72;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text(
                'Pilih layanan ongkir',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 14),
              ...shippingOptions.map((option) {
                final isSelected = selectedShipping == option;
                final subtitleParts = [
                  option.formattedEtd,
                  if (option.cleanDescription != null) option.cleanDescription!,
                ];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(sheetContext, option),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFF2F7F3)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? leaf
                              : ink.withValues(alpha: 0.14),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: isSelected
                                ? leaf
                                : ink.withValues(alpha: 0.7),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  option.cleanServiceName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  subtitleParts.join(' Â· '),
                                  style: TextStyle(
                                    color: ink.withValues(alpha: 0.78),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            formatRupiah(option.cost),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: isSelected ? leaf : ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => selectedShipping = picked);
    }
  }

  IconData _channelIcon(String type) {
    return switch (type) {
      'ewallet' => Icons.qr_code_2,
      'store' => Icons.storefront_outlined,
      'manual' => Icons.upload_file_outlined,
      _ => Icons.account_balance_outlined,
    };
  }

  Future<void> _showPaymentMethodSheet() async {
    const groups = [
      ('ewallet', 'E-Wallet & QRIS'),
      ('bank', 'Virtual Account / Bank (Otomatis)'),
      ('store', 'Minimarket'),
      ('manual', 'Transfer Manual (Verifikasi Admin)'),
    ];

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.78;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text(
                'Pilih metode pembayaran',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 16),
              for (final (type, title) in groups) ...[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ink.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 8),
                ..._paymentChannels.where((c) => c['type'] == type).map((ch) {
                  final code = ch['code']!;
                  final isSelected = selectedPaymentChannel == code;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(sheetContext, code),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 54),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFF2F7F3)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? leaf
                                : ink.withValues(alpha: 0.14),
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: isSelected
                                  ? leaf
                                  : ink.withValues(alpha: 0.7),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            _channelLogo(code, ch['type']!),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ch['label']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    ch['subtitle']!,
                                    style: TextStyle(
                                      color: ink.withValues(alpha: 0.78),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              _channelIcon(type),
                              color: isSelected
                                  ? leaf
                                  : ink.withValues(alpha: 0.7),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => selectedPaymentChannel = picked);
    }
  }

  Future<void> _startManualTransferPayment() async {
    setState(() => isCreatingMidtrans = true);
    try {
      final orderId = 'RR-${DateTime.now().millisecondsSinceEpoch}';
      final purchased = selectedItems(widget.catalog);
      final items = <Map<String, dynamic>>[
        for (final entry in purchased.entries)
          {'id': entry.key.id, 'quantity': entry.value},
      ];

      final res = await widget.historyService.createManualOrder(
        orderId: orderId,
        items: items,
        shippingCost: selectedShipping?.cost ?? 0,
        destinationId: selectedDestination?.id ?? 0,
        courier: selectedShipping?.code ?? '',
        shippingService: selectedShipping?.service ?? '',
        shippingDestination: selectedDestination?.label ?? '',
      );
      final saleId = res['sale_id'] is int
          ? res['sale_id'] as int
          : int.tryParse(res['sale_id']?.toString() ?? '') ?? 0;
      final total = res['total'] is int
          ? res['total'] as int
          : int.tryParse(res['total']?.toString() ?? '') ?? 0;

      if (!mounted) return;
      widget.catalog.clear();
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => ManualTransferScreen(
            orderId: orderId,
            saleId: saleId,
            totalAmount: total,
            formatRupiah: formatRupiah,
            historyService: widget.historyService,
          ),
        ),
      );
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => isCreatingMidtrans = false);
    }
  }

  Future<void> _startMidtransPayment() async {
    setState(() => isCreatingMidtrans = true);
    try {
      final orderId = 'RR-${DateTime.now().millisecondsSinceEpoch}';
      final purchased = selectedItems(widget.catalog);
      final items = <Map<String, dynamic>>[
        for (final entry in purchased.entries)
          {'id': entry.key.id, 'quantity': entry.value},
      ];

      final charge = await _midtrans.charge(
        orderId: orderId,
        channel: selectedPaymentChannel,
        items: items,
        destinationId: selectedDestination!.id,
        courier: selectedCourier,
        shippingService: selectedShipping!.service,
        destination: selectedDestination!.label,
      );

      final channelLabel = _paymentChannels.firstWhere(
        (c) => c['code'] == selectedPaymentChannel,
      )['label']!;

      if (!mounted) return;
      final paid = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => MidtransCorePaymentScreen(
            charge: charge,
            channelLabel: channelLabel,
            midtrans: _midtrans,
            formatRupiah: formatRupiah,
            historyService: widget.historyService,
          ),
        ),
      );
      if (paid == true && mounted) {
        await confirmPayment(charge);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => isCreatingMidtrans = false);
    }
  }

  Future<void> confirmPayment(MidtransChargeResponse charge) async {
    final purchasedQuantities = selectedItems(widget.catalog);

    final purchase = Purchase(
      id: charge.orderId,
      saleId: charge.saleId,
      createdAt: DateTime.now(),
      items: purchasedQuantities,
      total: charge.grossAmount,
      paid: charge.grossAmount,
      change: 0,
      shippingCost: charge.shippingCost,
      shippingService: selectedShipping?.displayLabel,
      shippingDestination: selectedDestination?.label,
      paymentStatus: 'settlement',
    );
    if (!mounted) return;
    widget.catalog.clear();
    showDialog(
      context: context,
      builder: (_) => PaymentReceipt(
        purchase: purchase,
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
            style: TextStyle(color: ink.withValues(alpha: .75)),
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

Map<Product, int> selectedItems(CatalogViewModel catalog) => {
  for (final product in catalog.products)
    if (catalog.quantityOf(product) > 0) product: catalog.quantityOf(product),
};

