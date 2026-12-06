import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/core/widgets/user_avatar_widget.dart';
import 'package:mobile_app/features/kedai_kopi/viewmodels/kedai_kopi_viewmodel.dart';
import 'package:mobile_app/features/kedai_kopi/views/pesanan_meja_view.dart';
import 'package:mobile_app/features/kedai_kopi/widgets/menu_item_card.dart';
import 'package:mobile_app/features/notification/viewmodels/notification_viewmodel.dart';
import 'package:mobile_app/features/notification/views/notification_view.dart';

class KedaiKopiView extends StatefulWidget {
  final KedaiKopiViewModel? viewModel;

  const KedaiKopiView({super.key, this.viewModel});

  @override
  State<KedaiKopiView> createState() => _KedaiKopiViewState();
}

class _KedaiKopiViewState extends State<KedaiKopiView> {
  late final KedaiKopiViewModel _viewModel;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? KedaiKopiViewModel();
    _viewModel.init();
    _viewModel.startAutoRefresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _viewModel.selectedTableNumber == null) {
        _showTableSelection();
      }
    });
  }

  @override
  void dispose() {
    _viewModel.stopAutoRefresh();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Color _colorForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'kopi nusantara':
      case 'espresso-based':
        return Colors.brown.shade700;
      case 'manual brew':
        return Colors.brown.shade900;
      case 'non-kopi':
      case 'non-coffee':
        return Colors.teal.shade800;
      case 'camilan nusantara':
      case 'snack':
        return Colors.orange.shade800;
      default:
        return AppColors.maroon;
    }
  }

  String _formatRupiah(int price) {
    return 'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }

  Future<void> _showTableSelection() async {
    final selectedTable = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final currentSelected = _viewModel.selectedTableNumber;
            final tables = _viewModel.tables;
            return SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.lightBorder,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pilih Nomor Meja',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkText,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh status meja',
                          icon: const Icon(Icons.refresh_rounded),
                          onPressed: () => _viewModel.fetchTables(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Pilih meja yang kosong untuk menikmati pesanan di kedai.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppColors.greyText,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _buildTableLegend(
                          color: AppColors.accentGreen,
                          label: 'Kosong',
                        ),
                        _buildTableLegend(
                          color: const Color(0xFFE5E7EB),
                          label: 'Terisi',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.pop(context, -1),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: _viewModel.isTakeAway
                              ? AppColors.maroon.withValues(alpha: 0.1)
                              : const Color(0xFFFDF8F5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _viewModel.isTakeAway
                                ? AppColors.maroon
                                : AppColors.lightBorder,
                            width: _viewModel.isTakeAway ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.takeout_dining_outlined,
                              color: _viewModel.isTakeAway
                                  ? AppColors.maroon
                                  : AppColors.darkText,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Take Away / Bawa Pulang',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: _viewModel.isTakeAway
                                          ? AppColors.maroon
                                          : AppColors.darkText,
                                    ),
                                  ),
                                  Text(
                                    'Ambil di Meja Barista tanpa mengunci meja',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: AppColors.greyText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: _viewModel.isTakeAway
                                  ? AppColors.maroon
                                  : AppColors.greyText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: tables.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.95,
                      ),
                      itemBuilder: (context, index) {
                        final table = tables[index];
                        final isMine = table
                            .isOccupiedBy(UserSession.instance.userEmail);
                        final isSelected = !_viewModel.isTakeAway &&
                            table.number == currentSelected;
                        final isAvailable = table.isAvailable;
                        final canSelect = isAvailable || isMine;
                        final color = isSelected
                            ? AppColors.maroon
                            : isMine
                                ? AppColors.maroon
                                : isAvailable
                                    ? AppColors.accentGreen
                                    : const Color(0xFFE5E7EB);
                        final statusLabel = isMine
                            ? 'Meja Anda'
                            : isAvailable
                                ? 'Kosong'
                                : (table.occupiedSince != null &&
                                        table.occupiedSince!.isNotEmpty)
                                    ? 'Terisi • sejak ${table.occupiedSince}'
                                    : 'Terisi';

                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: canSelect
                              ? () => Navigator.pop(context, table.number)
                              : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: color.withValues(
                                  alpha: canSelect || isSelected ? 0.12 : 0.7),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: color, width: isSelected ? 2 : 1),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.table_restaurant_outlined,
                                  color: canSelect || isSelected
                                      ? color
                                      : AppColors.greyText,
                                  size: 20,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Meja ${table.number.toString().padLeft(2, '0')}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: canSelect || isSelected
                                        ? color
                                        : AppColors.greyText,
                                  ),
                                ),
                                Text(
                                  statusLabel,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 8.5,
                                    fontWeight: isMine
                                        ? FontWeight.w700
                                        : FontWeight.normal,
                                    color: canSelect || isSelected
                                        ? color
                                        : AppColors.greyText,
                                  ),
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
            );
          },
        );
      },
    );

    if (selectedTable != null && mounted) {
      if (selectedTable == -1) {
        _viewModel.selectTakeAway();
      } else {
        _viewModel.selectTable(selectedTable);
      }
    }
  }

  Future<void> _confirmReleaseTable() async {
    final tableNum = _viewModel.activeTableNumber;
    if (tableNum == null) return;
    final formatted = 'Meja ${tableNum.toString().padLeft(2, '0')}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Tinggalkan $formatted?',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Meja akan dikosongkan dan tersedia kembali untuk pengunjung lain.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.maroon,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Tinggalkan'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _viewModel.releaseActiveTable();
    }
  }

  Widget _buildTableLegend({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 11, color: AppColors.greyText),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final vm = _viewModel;
        return Scaffold(
          backgroundColor: AppColors.bgCanvas,
          body: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    // Header Top Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.maroon,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Kedai Kopi',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkText,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.search_rounded,
                                    color: AppColors.darkText),
                                tooltip: 'Cari menu',
                                onPressed: () =>
                                    _searchFocusNode.requestFocus(),
                              ),
                              ListenableBuilder(
                                listenable: NotificationViewModel.instance,
                                builder: (context, _) {
                                  final unread = NotificationViewModel
                                      .instance.unreadCount;
                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                            Icons.notifications_none_rounded,
                                            color: AppColors.darkText),
                                        onPressed: () async {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const NotificationView(),
                                            ),
                                          );
                                          NotificationViewModel.instance
                                              .fetchNotifications();
                                        },
                                      ),
                                      if (unread > 0)
                                        Positioned(
                                          right: 6,
                                          top: 6,
                                          child: Container(
                                            padding: const EdgeInsets.all(2),
                                            decoration: const BoxDecoration(
                                              color: AppColors.maroon,
                                              shape: BoxShape.circle,
                                            ),
                                            constraints: const BoxConstraints(
                                              minWidth: 16,
                                              minHeight: 16,
                                            ),
                                            child: Center(
                                              child: Text(
                                                unread > 99 ? '99+' : '$unread',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(width: 4),
                              const UserAvatarWidget(radius: 13),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Card pemilihan meja
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _showTableSelection,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.goldLight.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(Icons.chair_alt_rounded,
                                        color: AppColors.maroon, size: 20),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'KEDAI & GALERI',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.greyText,
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                          Text(
                                            vm.activeTableNumber != null &&
                                                    !vm.isTakeAway
                                                ? 'Anda sedang menempati Meja ${vm.activeTableNumber.toString().padLeft(2, '0')}'
                                                : vm.isTakeAway
                                                    ? 'Pesanan Take Away • Ambil di Meja Barista'
                                                    : vm.selectedTableNumber !=
                                                            null
                                                        ? 'Meja No. ${vm.selectedTableNumber.toString().padLeft(2, '0')}'
                                                        : 'Tersedia ${vm.availableTableCount} dari ${vm.totalTableCount} meja kosong',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.darkText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (vm.activeTableNumber != null && !vm.isTakeAway)
                                TextButton(
                                  onPressed: _confirmReleaseTable,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    foregroundColor: AppColors.maroon,
                                    backgroundColor:
                                        AppColors.maroon.withValues(alpha: 0.1),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: Text(
                                    'Tinggalkan Meja',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    Text(
                                      vm.isTakeAway
                                          ? 'Ubah'
                                          : vm.selectedTableNumber == null
                                              ? 'Pilih meja'
                                              : 'Ganti meja',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.maroon,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.chevron_right_rounded,
                                        color: AppColors.maroon, size: 18),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Search Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.lightBorder),
                        ),
                        child: TextField(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          textInputAction: TextInputAction.search,
                          onSubmitted: _viewModel.updateSearch,
                          onChanged: _viewModel.updateSearch,
                          decoration: InputDecoration(
                            icon: const Icon(Icons.search_rounded,
                                color: AppColors.greyText, size: 20),
                            hintText: 'Cari menu kopi atau camilan...',
                            hintStyle: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              color: AppColors.greyText,
                            ),
                            border: InputBorder.none,
                            suffixIcon: vm.searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear,
                                        color: AppColors.greyText, size: 18),
                                    splashRadius: 18,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      _searchController.clear();
                                      _viewModel.clearSearch();
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Kategori Filter
                    SizedBox(
                      height: 38,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: vm.categories.length,
                        itemBuilder: (context, index) {
                          final isSelected = vm.selectedCategoryIndex == index;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(vm.categories[index]),
                              selected: isSelected,
                              onSelected: (_) =>
                                  _viewModel.selectCategory(index),
                              selectedColor: AppColors.maroon,
                              backgroundColor: Colors.white,
                              labelStyle: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.darkText,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.maroon
                                      : AppColors.lightBorder,
                                ),
                              ),
                              showCheckmark: false,
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Daftar Menu List
                    Expanded(
                      child: vm.isLoading && vm.allMenuList.isEmpty
                          ? const Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.maroon),
                            )
                          : RefreshIndicator(
                              onRefresh: _viewModel.fetchMenus,
                              color: AppColors.maroon,
                              child: vm.filteredMenuList.isEmpty
                                  ? ListView(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 32, vertical: 48),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color: AppColors.cardBg,
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                      color: AppColors
                                                          .lightBorder),
                                                ),
                                                child: const Icon(
                                                  Icons.search_off_rounded,
                                                  size: 36,
                                                  color: AppColors.greyText,
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'Menu tidak ditemukan',
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.darkText,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                vm.searchQuery.isNotEmpty
                                                    ? 'Menu dengan kata kunci "${vm.searchQuery}" tidak ditemukan. Coba kata kunci lain.'
                                                    : 'Tidak ada menu pada kategori ini.',
                                                textAlign: TextAlign.center,
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  fontSize: 12,
                                                  color: AppColors.greyText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  : ListView.builder(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(
                                              parent: BouncingScrollPhysics()),
                                      padding: const EdgeInsets.only(
                                          left: 20, right: 20, bottom: 90),
                                      itemCount: vm.filteredMenuList.length,
                                      itemBuilder: (context, index) {
                                        final menu = vm.filteredMenuList[index];
                                        return MenuItemCard(
                                          name: menu.name,
                                          price: menu.price,
                                          image: menu.image,
                                          imageColor:
                                              _colorForCategory(menu.category),
                                          count: vm.itemCounts[menu.name] ?? 0,
                                          isAvailable: menu.isAvailable,
                                          onAdd: () =>
                                              _viewModel.addToCart(menu),
                                          onRemove: () => _viewModel
                                              .decrementItem(menu.name),
                                        );
                                      },
                                    ),
                            ),
                    ),
                  ],
                ),

                // Floating Bottom Bar untuk BAYAR
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    offset:
                        vm.totalItems > 0 ? Offset.zero : const Offset(0, 1.5),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: vm.totalItems > 0 ? 1.0 : 0.0,
                      child: IgnorePointer(
                        ignoring: vm.totalItems == 0,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              if (!vm.hasSelection) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                        'Silakan pilih meja atau Take Away terlebih dahulu.'),
                                    action: SnackBarAction(
                                      label: 'PILIH MEJA',
                                      onPressed: _showTableSelection,
                                    ),
                                  ),
                                );
                                return;
                              }

                              final cartItems = _viewModel.cartItems;
                              if (cartItems.isEmpty) return;

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PesananMejaView(
                                    cartItems: cartItems,
                                    tableName: vm.isTakeAway
                                        ? 'Take Away'
                                        : 'Meja No. ${vm.selectedTableNumber.toString().padLeft(2, '0')}',
                                    orderNumber:
                                        '#ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7, 12)}',
                                    viewModel: _viewModel,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 14),
                              decoration: BoxDecoration(
                                color: AppColors.maroon,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.maroon
                                        .withValues(alpha: 0.35),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${vm.totalItems} Item • ${vm.isTakeAway ? 'Take Away' : (vm.selectedTableNumber == null ? 'Pilih meja' : 'Meja ${vm.selectedTableNumber.toString().padLeft(2, '0')}')}',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          color: Colors.white70,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _formatRupiah(vm.totalPrice),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        'BAYAR',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right_rounded,
                                          color: Colors.white, size: 20),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
