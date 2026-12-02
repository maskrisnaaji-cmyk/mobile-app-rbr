import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/core/widgets/user_avatar_widget.dart';
import 'package:mobile_app/features/pustaka/models/book_model.dart';
import 'package:mobile_app/features/pustaka/viewmodels/pustaka_viewmodel.dart';
import 'package:mobile_app/features/pustaka/views/book_detail_view.dart';
import 'package:mobile_app/features/pustaka/widgets/book_card_grid_item.dart';
import 'package:mobile_app/features/pustaka/widgets/librarian_help_banner.dart';
import 'package:mobile_app/features/pustaka/widgets/pustaka_filter_chip.dart';
import 'package:mobile_app/features/profil/views/pusat_bantuan_screen.dart';
import 'package:mobile_app/features/notification/viewmodels/notification_viewmodel.dart';
import 'package:mobile_app/features/notification/views/notification_view.dart';

class PustakaView extends StatefulWidget {
  final PustakaViewModel? viewModel;

  const PustakaView({super.key, this.viewModel});

  @override
  State<PustakaView> createState() => _PustakaViewState();
}

class _PustakaViewState extends State<PustakaView> {
  late final PustakaViewModel _viewModel;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isHandlingPendingBook = false;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? PustakaViewModel();
    if (_viewModel.searchQuery.isNotEmpty) {
      _searchController.text = _viewModel.searchQuery;
    }
    _viewModel.addListener(_onViewModelChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndOpenPendingBook();
    });
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onViewModelChanged() {
    if (!mounted) return;
    if (!_viewModel.isLoading && _viewModel.hasPendingBook) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAndOpenPendingBook();
      });
    }
  }

  Future<void> _checkAndOpenPendingBook() async {
    if (!mounted ||
        _isHandlingPendingBook ||
        _viewModel.isLoading ||
        !_viewModel.hasPendingBook) {
      return;
    }

    _isHandlingPendingBook = true;
    try {
      Book? matchedBook;
      final target = _viewModel.consumePendingBookTarget();
      if (target != null && target.isNotEmpty && _viewModel.allBooks.isNotEmpty) {
        matchedBook = _findMatchingBook(id: target, title: target);
      } else {
        final pending = _viewModel.consumePendingBook();
        if (pending == null) return;
        matchedBook = _findMatchingBook(
          id: pending.id,
          title: pending.title,
        );
      }
      if (matchedBook == null || !mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BookDetailView(book: matchedBook!),
        ),
      );
    } finally {
      _isHandlingPendingBook = false;
    }
  }

  Book? _findMatchingBook({String? id, String? title}) {
    final books = _viewModel.allBooks;
    if (books.isEmpty) return null;

    final targetId = id?.trim().toLowerCase();
    if (targetId != null && targetId.isNotEmpty) {
      for (final book in books) {
        if (book.id.trim().toLowerCase() == targetId) {
          return book;
        }
      }
    }

    final targetTitle = title?.trim().toLowerCase();
    if (targetTitle != null && targetTitle.isNotEmpty) {
      for (final book in books) {
        if (book.title.trim().toLowerCase() == targetTitle) {
          return book;
        }
      }
      for (final book in books) {
        final bookTitle = book.title.trim().toLowerCase();
        if (bookTitle.contains(targetTitle) || targetTitle.contains(bookTitle)) {
          return book;
        }
      }
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final filteredBooks = _viewModel.filteredBooks;

        return RefreshIndicator(
          onRefresh: _viewModel.fetchBooks,
          color: AppColors.maroon,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: AppColors.maroon,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.menu_book, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Pustaka Ratna',
                          style: GoogleFonts.lora(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => _searchFocusNode.requestFocus(),
                          icon: const Icon(Icons.search, color: AppColors.textMain),
                        ),
                        ListenableBuilder(
                          listenable: NotificationViewModel.instance,
                          builder: (context, _) {
                            final unread = NotificationViewModel.instance.unreadCount;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                IconButton(
                                  onPressed: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const NotificationView(),
                                      ),
                                    );
                                    NotificationViewModel.instance.fetchNotifications();
                                  },
                                  icon: const Icon(Icons.notifications_none, color: AppColors.textMain),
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
                const SizedBox(height: 8),

                Text(
                  'Katalog Pustaka',
                  style: GoogleFonts.lora(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
                Text(
                  'Koleksi naskah, sastra, & sejarah Nusantara',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
                if (_viewModel.isLoading) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(
                    color: AppColors.maroon,
                    backgroundColor: AppColors.border,
                    minHeight: 2,
                  ),
                ],
                const SizedBox(height: 12),

                // Search Field
                TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) => _viewModel.filterBooks(value),
                  onChanged: (value) => _viewModel.filterBooks(value),
                  style: GoogleFonts.plusJakartaSans(fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Cari judul buku, pengarang, naskah...',
                    hintStyle: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textMuted),
                    prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textMuted),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              _viewModel.filterBooks('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Category Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: _viewModel.categories.map((cat) {
                      return PustakaFilterChip(
                        label: cat,
                        isSelected: _viewModel.selectedCategory == cat,
                        onTap: () => _viewModel.selectCategory(cat),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                // Grid Koleksi Buku
                if (filteredBooks.isEmpty && !_viewModel.isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          Text(
                            'Buku tidak ditemukan',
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
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.58,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: filteredBooks.length,
                    itemBuilder: (context, index) {
                      final book = filteredBooks[index];
                      return BookCardGridItem(book: book);
                    },
                  ),
                const SizedBox(height: 20),

                // Banner Bantuan Pustakawan
                LibrarianHelpBanner(
                  onAskLibrarian: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PusatBantuanScreen(),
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
  }
}
