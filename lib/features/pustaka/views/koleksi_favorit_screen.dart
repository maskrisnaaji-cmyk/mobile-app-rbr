import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/core/widgets/mobile_frame.dart';
import 'package:mobile_app/core/widgets/user_avatar_widget.dart';
import 'package:mobile_app/features/pustaka/models/book_model.dart';
import 'package:mobile_app/features/pustaka/models/favorite_model.dart';
import 'package:mobile_app/features/pustaka/viewmodels/pustaka_viewmodel.dart';
import 'package:mobile_app/features/pustaka/views/book_detail_view.dart';

class KoleksiFavoritScreen extends StatefulWidget {
  final PustakaViewModel? viewModel;

  const KoleksiFavoritScreen({super.key, this.viewModel});

  @override
  State<KoleksiFavoritScreen> createState() => _KoleksiFavoritScreenState();
}

class _KoleksiFavoritScreenState extends State<KoleksiFavoritScreen> {
  late final PustakaViewModel _viewModel;
  int _selectedFilter = 0;
  final List<String> _filters = ['Semua', 'Naskah Drama', 'Manuskrip & Arsip', 'Prosa Budaya'];
  bool _isSearchOpen = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? PustakaViewModel();
    _viewModel.fetchFavorites();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final favorites = _viewModel.favorites.isNotEmpty
            ? _viewModel.favorites
            : FavoriteBook.demoFavorites;

        final filteredList = favorites.where((item) {
          final matchCategory = _selectedFilter == 0
              ? true
              : _selectedFilter == 1
              ? item.category == 'Naskah Drama'
              : _selectedFilter == 2
              ? item.category == 'Manuskrip & Arsip'
              : item.category == 'Prosa Budaya';

          final matchSearch = _searchQuery.isEmpty ||
              item.title.toLowerCase().contains(_searchQuery) ||
              item.shelf.toLowerCase().contains(_searchQuery) ||
              item.category.toLowerCase().contains(_searchQuery);

          return matchCategory && matchSearch;
        }).toList();

        return MobileFrame(
          child: Scaffold(
            backgroundColor: AppColors.bgCanvas,
            appBar: AppBar(
              backgroundColor: AppColors.bgCanvas,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textMain),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                'Koleksi Favorit Saya',
                style: GoogleFonts.lora(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.maroonDark,
                ),
              ),
              centerTitle: false,
              actions: [
                IconButton(
                  icon: Icon(
                    _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
                    color: AppColors.textMain,
                  ),
                  tooltip: _isSearchOpen ? 'Tutup pencarian' : 'Cari koleksi favorit',
                  onPressed: () {
                    setState(() {
                      _isSearchOpen = !_isSearchOpen;
                      if (!_isSearchOpen) {
                        _searchController.clear();
                        _searchQuery = '';
                      }
                    });
                  },
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 14),
                  child: Center(child: UserAvatarWidget(radius: 13)),
                ),
              ],
            ),
            body: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search Input Bar jika aktif
                  if (_isSearchOpen) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.lightBorder),
                      ),
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        onChanged: (val) =>
                            setState(() => _searchQuery = val.toLowerCase().trim()),
                        style: GoogleFonts.plusJakartaSans(fontSize: 12),
                        decoration: InputDecoration(
                          hintText: 'Cari judul, shelf, atau kategori...',
                          hintStyle: GoogleFonts.plusJakartaSans(
                              fontSize: 11, color: AppColors.textMuted),
                          prefixIcon: const Icon(Icons.search,
                              size: 18, color: AppColors.textMuted),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 16),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 12),
                        ),
                      ),
                    ),
                  ],

                  // Filter Kategori
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: List.generate(_filters.length, (index) {
                        final isSelected = _selectedFilter == index;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedFilter = index),
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.maroon : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected ? AppColors.maroon : AppColors.lightBorder,
                              ),
                            ),
                            child: Text(
                              index == 0 ? 'Semua (${favorites.length})' : _filters[index],
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? Colors.white : AppColors.darkText,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Daftar Favorit
                  if (filteredList.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.search_off_rounded,
                                size: 44, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            Text(
                              'Koleksi favorit tidak ditemukan',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...filteredList.map((item) => _buildFavoriteItem(item)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFavoriteItem(FavoriteBook item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Book targetBook;
            try {
              targetBook = _viewModel.allBooks.firstWhere(
                (b) =>
                    b.title.toLowerCase().trim() == item.title.toLowerCase().trim() ||
                    (item.bookId != null && b.id == item.bookId),
              );
            } catch (_) {
              targetBook = Book(
                id: item.bookId ?? '',
                title: item.title,
                author: item.author,
                coverImage: item.coverImage ?? '',
                status: 'TERSEDIA',
                shelfLocation: item.shelf,
                category: item.category,
                year: item.year,
                pageCount: '150',
                language: 'IDN',
                condition: 'Baik',
                synopsis: item.desc,
                rating: item.rating,
                reviewCount: 50,
              );
            }
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BookDetailView(book: targetBook),
              ),
            ).then((_) => _viewModel.fetchFavorites());
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.maroon.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(item.icon, color: AppColors.maroon, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.goldLight.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.shelf,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AppColors.maroon,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFEAB308), size: 14),
                              const SizedBox(width: 2),
                              Text(
                                '${item.rating}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkText,
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () async {
                                  await _viewModel.toggleFavorite(Book(
                                    id: item.bookId ?? '',
                                    title: item.title,
                                    author: item.author,
                                    coverImage: item.coverImage ?? '',
                                    status: 'TERSEDIA',
                                    shelfLocation: item.shelf,
                                    category: item.category,
                                    year: item.year,
                                    pageCount: '150',
                                    language: 'IDN',
                                    condition: 'Baik',
                                    synopsis: item.desc,
                                    rating: item.rating,
                                    reviewCount: 50,
                                  ));
                                },
                                child: const Icon(
                                  Icons.bookmark_remove_rounded,
                                  color: AppColors.maroon,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.title,
                        style: GoogleFonts.lora(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.author} (${item.year})',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppColors.greyText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppColors.darkText.withValues(alpha: 0.8),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
