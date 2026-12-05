import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_app/features/kedai_kopi/models/cart_item_model.dart';
import 'package:mobile_app/features/kedai_kopi/models/coupon_model.dart';
import 'package:mobile_app/features/kedai_kopi/models/menu_model.dart';
import 'package:mobile_app/features/booking_payment/models/payment_model.dart';
import 'package:mobile_app/features/kedai_kopi/repositories/kedai_kopi_repository.dart';
import 'package:mobile_app/features/kedai_kopi/models/table_model.dart';

/// ViewModel untuk mengelola seluruh state dan logika bisnis fitur Kedai Kopi
class KedaiKopiViewModel extends ChangeNotifier {
  final KedaiKopiRepository repository;
  Timer? _autoRefreshTimer;

  KedaiKopiViewModel({KedaiKopiRepository? repository})
      : repository = repository ?? KedaiKopiRepositoryImpl();

  // ── State Menu & Filter ───────────────────────────────────────────────────
  bool _isLoading = true;
  String? _errorMessage;
  int? _selectedTableNumber;
  bool _isTakeAway = false;
  int? _activeTableNumber;
  int _availableTableCount = 8;
  int _totalTableCount = 8;
  List<KedaiTable> _tables = [];
  String _searchQuery = '';
  int _selectedCategoryIndex = 0;

  List<MenuModel> _allMenuList = [];
  List<MenuModel> _filteredMenuList = [];
  List<CultureCoupon> _coupons = [];
  List<String> _categories = [
    'Semua',
    'Kopi Nusantara',
    'Manual Brew',
    'Non-Kopi',
    'Camilan Nusantara',
  ];

  // ── State Keranjang Belanja ───────────────────────────────────────────────
  final Map<String, int> _itemCounts = {};
  final Map<String, int> _itemPrices = {};

  // ── State Transaksi Pembayaran ────────────────────────────────────────────
  int _selectedPaymentMethod =
      0; // 0: QRIS, 1: Bayar di Kasir (Tunai), 2: Transfer Bank (Virtual Account)
  String _selectedBank = 'bca'; // Bank aktif saat memilih VA
  bool _isSubmittingOrder = false;

  // ── Menu Fallback Default ─────────────────────────────────────────────────
  static final List<MenuModel> _defaultMenus = [
    MenuModel(
      name: 'Kopi Tubruk Nusantara',
      category: 'Manual Brew',
      price: 18000,
      image: 'assets/images/kopi_tubruk.jpg',
      description: 'Single Origin • Tubruk Tradisional',
    ),
    MenuModel(
      name: 'V60 Manual Brew',
      category: 'Manual Brew',
      price: 25000,
      image: 'assets/images/americano.jpg',
      description: 'Light Roast • Fruity Notes',
    ),
    MenuModel(
      name: 'Kopi Susu Creamy',
      category: 'Kopi Nusantara',
      price: 18000,
      image: 'assets/images/kopi_susu.jpg',
      description: 'Less Sugar • Less Ice',
    ),
    MenuModel(
      name: 'Americano Signature',
      category: 'Kopi Nusantara',
      price: 17000,
      image: 'assets/images/americano.jpg',
      description: 'Single Origin • Hot',
    ),
    MenuModel(
      name: 'Wedang Uwuh Kraton',
      category: 'Non-Kopi',
      price: 15000,
      image: 'assets/images/wedang_uwuh.jpg',
      description: 'Rempah Hangat Tradisional',
    ),
    MenuModel(
      name: 'Pisang Goreng Wijen',
      category: 'Camilan Nusantara',
      price: 15000,
      image: 'assets/images/pisang_goreng_keju.jpg',
      description: 'Garing & Manis Legit',
    ),
  ];

  // ── Getters ───────────────────────────────────────────────────────────────
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int? get selectedTableNumber => _selectedTableNumber;
  bool get isTakeAway => _isTakeAway;
  int? get activeTableNumber => _activeTableNumber;
  int get availableTableCount => _availableTableCount;
  int get totalTableCount => _totalTableCount;
  bool get hasSelection => _isTakeAway || _selectedTableNumber != null;
  List<KedaiTable> get tables => List.unmodifiable(_tables);
  String get searchQuery => _searchQuery;
  int get selectedCategoryIndex => _selectedCategoryIndex;
  List<MenuModel> get allMenuList => _allMenuList;
  List<MenuModel> get filteredMenuList => _filteredMenuList;
  List<CultureCoupon> get coupons => List.unmodifiable(_coupons);
  List<String> get categories => _categories;
  Map<String, int> get itemCounts => Map.unmodifiable(_itemCounts);
  int get selectedPaymentMethod => _selectedPaymentMethod;
  String get selectedBank => _selectedBank;
  bool get isSubmittingOrder => _isSubmittingOrder;

  int get totalItems {
    int total = 0;
    _itemCounts.forEach((_, value) => total += value);
    return total;
  }

  int get totalPrice {
    int total = 0;
    _itemCounts.forEach((key, count) {
      total += (_itemPrices[key] ?? 0) * count;
    });
    return total;
  }

  /// Menghasilkan list [CartItem] dari item yang telah dipilih
  List<CartItem> get cartItems {
    final List<CartItem> items = [];
    for (var menu in _allMenuList) {
      final count = _itemCounts[menu.name] ?? 0;
      if (count > 0) {
        items.add(CartItem(
          name: menu.name,
          price: menu.price,
          quantity: count,
          note: menu.description.isNotEmpty
              ? menu.description
              : (menu.category == 'Manual Brew'
                  ? 'Single Origin • Panas'
                  : 'Pilihan Favorit'),
          image: menu.image,
          category: menu.category,
        ));
      }
    }
    // Item ekstra yang mungkin ada di _itemCounts namun tidak di _allMenuList
    _itemCounts.forEach((name, count) {
      if (count > 0 && !items.any((item) => item.name == name)) {
        items.add(CartItem(
          name: name,
          price: _itemPrices[name] ?? 0,
          quantity: count,
          note: 'Menu Pilihan',
        ));
      }
    });
    return items;
  }

  // ── Inisialisasi & Lifecycle ─────────────────────────────────────────────
  void init() {
    _allMenuList = List.from(_defaultMenus);
    for (var item in _defaultMenus) {
      _itemPrices[item.name] = item.price;
      _itemCounts[item.name] = 0;
    }
    _applyFilter();
    fetchMenus();
    fetchTables();
  }

  /// Memulai sinkronisasi otomatis status menu secara berkala
  void startAutoRefresh([Duration interval = const Duration(seconds: 4)]) {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(interval, (_) {
      fetchMenus(silent: true);
      fetchTables(silent: true);
    });
  }

  Future<void> fetchTables({bool silent = false}) async {
    try {
      final result = await repository.getTables();
      if (result.tables.isNotEmpty) {
        _tables = result.tables;
        _availableTableCount = result.availableCount;
        _totalTableCount = result.totalCount;

        if (result.activeTable != null && result.activeTable!.number > 0) {
          _activeTableNumber = result.activeTable!.number;
          if (!_isTakeAway && _selectedTableNumber == null) {
            _selectedTableNumber = _activeTableNumber;
          }
        } else {
          _activeTableNumber = null;
          if (_selectedTableNumber != null &&
              !_tables.any((table) =>
                  table.number == _selectedTableNumber && table.isAvailable)) {
            _selectedTableNumber = null;
          }
        }
        notifyListeners();
      }
    } catch (_) {
      // Meja tetap menampilkan state terakhir jika API sedang tidak tersedia.
    }
  }

  /// Menghentikan sinkronisasi otomatis
  void stopAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
  }

  @override
  void dispose() {
    stopAutoRefresh();
    super.dispose();
  }

  // ── Aksi & Logika Menu ────────────────────────────────────────────────────

  /// Mengambil daftar menu dari API (mendukung silent refresh agar UI tidak berkedip)
  Future<void> fetchMenus({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final menus = await repository.getMenus();
      if (menus.isNotEmpty) {
        final Set<String> cats = {'Semua'};
        for (var menu in menus) {
          cats.add(menu.category);
          _itemPrices[menu.name] = menu.price;
          _itemCounts.putIfAbsent(menu.name, () => 0);

          // Jika status menu berubah menjadi Habis, nolkan jumlah di keranjang
          if (!menu.isAvailable && (_itemCounts[menu.name] ?? 0) > 0) {
            _itemCounts[menu.name] = 0;
          }
        }
        _allMenuList = menus;
        _categories = cats.toList();
        _applyFilter();
      }
    } catch (_) {
      // Jika backend gagal, default menus / data yang sudah ada tetap dipakai
    } finally {
      if (!silent) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<void> fetchCoupons() async {
    try {
      _coupons = await repository.getCoupons();
      notifyListeners();
    } catch (_) {
      // Checkout tetap dapat berjalan tanpa kupon jika API sedang tidak tersedia.
    }
  }

  /// Memvalidasi kode kupon yang dimasukkan secara manual untuk konteks **Kedai Kopi**.
  ///
  /// Mengembalikan:
  /// - `null` jika kode ditemukan dan valid untuk kedai.
  /// - Pesan error `String` jika kode tidak ditemukan, tidak aktif, atau bukan
  ///   kupon kedai (misalnya kupon agenda seperti `BUDAYAKU20` tidak akan diterima).
  String? validateKedaiCouponCode(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return 'Kode kupon tidak boleh kosong.';

    final found = _coupons.cast<CultureCoupon?>().firstWhere(
          (c) => c?.code == normalized,
          orElse: () => null,
        );

    if (found == null) {
      return 'Kode kupon "$normalized" tidak ditemukan atau tidak aktif.';
    }

    final scope = found.applicableTo.toLowerCase();
    final validForKedai =
        scope == 'all' || scope.isEmpty ? found.isForKedai : scope == 'kedai';
    if (!validForKedai) {
      return 'Kupon "$normalized" hanya berlaku untuk Tiket Agenda, bukan Kedai Kopi.';
    }

    return null; // valid
  }

  /// Memperbarui query pencarian
  void updateSearch(String query) {
    _searchQuery = query.toLowerCase();
    if (_searchQuery.isNotEmpty && _selectedCategoryIndex != 0) {
      _selectedCategoryIndex = 0;
    }
    _applyFilter();
    notifyListeners();
  }

  /// Menghapus query pencarian
  void clearSearch() {
    _searchQuery = '';
    _applyFilter();
    notifyListeners();
  }

  /// Memilih kategori menu
  void selectCategory(int index) {
    _selectedCategoryIndex = index;
    _applyFilter();
    notifyListeners();
  }

  /// Menyetel nomor meja (Dine In)
  void selectTable(int? tableNumber) {
    _selectedTableNumber = tableNumber;
    _isTakeAway = false;
    notifyListeners();
  }

  /// Memilih opsi Take Away / Bawa Pulang
  void selectTakeAway() {
    _isTakeAway = true;
    _selectedTableNumber = null;
    notifyListeners();
  }

  /// Mengosongkan meja aktif milik user saat ini
  Future<bool> releaseActiveTable() async {
    final tableNum = _activeTableNumber;
    if (tableNum == null) return false;
    final formatted = 'Meja ${tableNum.toString().padLeft(2, '0')}';
    final ok = await repository.releaseTable(tableNumber: formatted);
    if (ok) {
      if (_selectedTableNumber == _activeTableNumber) {
        _selectedTableNumber = null;
      }
      _activeTableNumber = null;
      await fetchTables(silent: true);
      notifyListeners();
    }
    return ok;
  }

  /// Menambah jumlah menu ke keranjang (dicegah jika menu berstatus habis)
  void incrementItem(String name) {
    final menu = _allMenuList.cast<MenuModel?>().firstWhere(
          (m) => m?.name == name,
          orElse: () => null,
        );
    // Cegah penambahan jika menu habis
    if (menu != null && !menu.isAvailable) {
      return;
    }
    _itemCounts[name] = (_itemCounts[name] ?? 0) + 1;
    notifyListeners();
  }

  /// Menambahkan menu ke keranjang (hanya jika menu tersedia)
  void addToCart(MenuModel menu) {
    if (!menu.isAvailable) return;
    incrementItem(menu.name);
  }

  /// Mengurangi jumlah menu dari keranjang
  void decrementItem(String name) {
    if ((_itemCounts[name] ?? 0) > 0) {
      _itemCounts[name] = (_itemCounts[name] ?? 0) - 1;
      notifyListeners();
    }
  }

  /// Mengosongkan keranjang
  void clearCart() {
    _itemCounts.clear();
    notifyListeners();
  }

  // ── Aksi & Logika Transaksi Pesanan Meja ───────────────────────────────────

  /// Memilih metode pembayaran
  void selectPaymentMethod(int method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  /// Memilih bank untuk Virtual Account
  void selectBank(String bank) {
    if (_selectedBank != bank) {
      _selectedBank = bank;
      notifyListeners();
    }
  }

  /// Mengirim transaksi charge pesanan kedai
  Future<Map<String, dynamic>?> submitOrderTransaction({
    required String orderId,
    required int grossAmount,
    required String customerName,
    required String paymentType,
    String bank = '',
    required List<CartItem> items,
    String? couponCode,
    dynamic userId,
  }) async {
    _isSubmittingOrder = true;
    notifyListeners();
    try {
      final result = await repository.submitOrder(
        orderId: orderId,
        grossAmount: grossAmount,
        customerName: customerName,
        paymentType: paymentType,
        bank: bank,
        items: items,
        couponCode: couponCode,
        userId: userId,
      );
      if (result != null) {
        final qrisData = QrisPaymentData.fromMap(result);
        if (qrisData.qrCodeUrl != null) {
          result['qr_code_url'] = qrisData.qrCodeUrl;
          result['qr_url'] = qrisData.qrCodeUrl;
        }
        if (qrisData.qrString != null) {
          result['qr_string'] = qrisData.qrString;
        }
      }
      return result;
    } finally {
      _isSubmittingOrder = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> submitSnapOrderTransaction({
    required String orderId,
    required int grossAmount,
    required String customerName,
    required List<CartItem> items,
    String? couponCode,
    dynamic userId,
  }) async {
    _isSubmittingOrder = true;
    notifyListeners();
    try {
      return await repository.submitSnapOrder(
        orderId: orderId,
        grossAmount: grossAmount,
        customerName: customerName,
        items: items,
        couponCode: couponCode,
        userId: userId,
      );
    } finally {
      _isSubmittingOrder = false;
      notifyListeners();
    }
  }

  /// Mendaftarkan pesanan baru ke backend kedai (status: UNPAID)
  Future<Map<String, dynamic>?> createKedaiOrder({
    required String orderCode,
    String? tableNumber,
    String orderType = 'DINE IN',
    required List<CartItem> items,
    required int totalPrice,
    String paymentMethod = 'kasir',
  }) async {
    try {
      final res = await repository.createKedaiOrder(
        orderCode: orderCode,
        tableNumber: tableNumber,
        orderType: orderType,
        items: items,
        totalPrice: totalPrice,
        paymentMethod: paymentMethod,
      );
      if (res != null) {
        await fetchTables(silent: true);
      }
      return res;
    } catch (_) {
      return null;
    }
  }

  /// Mengkonfirmasi pembayaran pesanan kedai (payment_status → PAID)
  Future<bool> confirmKedaiOrderPayment(String orderCode) async {
    try {
      return await repository.confirmKedaiOrderPayment(orderCode);
    } catch (_) {
      return false;
    }
  }

  // ── Helper Internal ───────────────────────────────────────────────────────
  void _applyFilter() {
    final selectedCat = _selectedCategoryIndex < _categories.length
        ? _categories[_selectedCategoryIndex]
        : 'Semua';
    _filteredMenuList = _allMenuList.where((menu) {
      final nameMatches = menu.name.toLowerCase().contains(_searchQuery);
      final categoryMatches =
          menu.category.toLowerCase().contains(_searchQuery);
      final descMatches = menu.description.toLowerCase().contains(_searchQuery);
      final matchesSearch =
          _searchQuery.isEmpty || nameMatches || categoryMatches || descMatches;
      final matchesCategory =
          selectedCat == 'Semua' || menu.category == selectedCat;
      return matchesSearch && matchesCategory;
    }).toList();
  }
}
