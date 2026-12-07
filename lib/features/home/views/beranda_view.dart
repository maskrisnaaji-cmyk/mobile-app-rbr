import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/di/injection.dart';
import 'package:mobile_app/core/services/user_session.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/agenda/models/event_model.dart';
import 'package:mobile_app/features/agenda/repositories/agenda_repository.dart';
import 'package:mobile_app/features/booking_payment/views/booking_checkout_view.dart';
import 'package:mobile_app/features/home/models/home_model.dart';
import 'package:mobile_app/features/home/viewmodels/home_viewmodel.dart';
import 'package:mobile_app/features/notification/viewmodels/notification_viewmodel.dart';
import 'package:mobile_app/features/notification/views/notification_view.dart';
import 'package:mobile_app/features/profil/viewmodels/profil_viewmodel.dart';
import 'package:mobile_app/features/profil/views/tentang_view.dart';
import 'package:mobile_app/features/pustaka/models/book_model.dart';
import 'package:mobile_app/features/pustaka/viewmodels/pustaka_viewmodel.dart';
import 'package:mobile_app/features/pustaka/views/book_detail_view.dart';

class BerandaView extends StatefulWidget {
  final Function(int)? onNavigateTab;
  final HomeViewModel? viewModel;

  const BerandaView({
    super.key,
    this.onNavigateTab,
    this.viewModel,
  });

  @override
  State<BerandaView> createState() => _BerandaViewState();
}

class _BerandaViewState extends State<BerandaView> with WidgetsBindingObserver {
  late final HomeViewModel _viewModel;
  final ProfilViewModel _profilViewModel = ProfilViewModel();
  final NotificationViewModel _notificationViewModel = NotificationViewModel.instance;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final PageController _bannerController = PageController();
  int _currentBannerIndex = 0;
  EventModel? _upcomingEvent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel = widget.viewModel ?? AppInjection.createHomeViewModel();
    _notificationViewModel.fetchNotifications();
    _loadUpcomingEvent();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final activeEmail = UserSession.instance.userEmail.trim().toLowerCase();
      final loadedEmail =
          (_profilViewModel.profile?.email ?? '').trim().toLowerCase();
      if (_profilViewModel.profile == null ||
          (activeEmail.isNotEmpty && loadedEmail != activeEmail)) {
        _profilViewModel.loadProfile();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _notificationViewModel.fetchNotifications();
      _loadUpcomingEvent();
    }
  }

  Future<void> _loadUpcomingEvent() async {
    try {
      final events = await AgendaRepositoryImpl().getEvents();
      final activeEvents = events.where((event) {
        final st = event.status.toLowerCase();
        return !st.contains('menunggu') &&
            st != 'pending' &&
            st != 'ditolak';
      }).toList();
      final candidates = activeEvents.isNotEmpty ? activeEvents : events;
      if (candidates.isEmpty) return;

      candidates.sort((a, b) {
        if (a.dateTime != null && b.dateTime != null) {
          return a.dateTime!.compareTo(b.dateTime!);
        }
        if (a.dateTime != null) return -1;
        if (b.dateTime != null) return 1;
        return 0;
      });

      final available = candidates.where((e) => !e.isSoldOut).toList();
      final selected = available.isNotEmpty ? available.first : candidates.first;

      if (mounted) {
        setState(() {
          _upcomingEvent = selected;
        });
      }
    } catch (_) {
      // Abaikan error jaringan agar Beranda tetap menampilkan fallback agenda
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Bar Beranda
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: ListenableBuilder(
                    listenable: _notificationViewModel,
                    builder: (context, _) {
                      return Row(
                        children: [
                          // Kiri: Lingkaran Deep Maroon + Judul & Subjudul
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFF58131B),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFD8B25A)
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Icon(
                              Icons.home_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Beranda',
                                  style: GoogleFonts.notoSerif(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF2B211E),
                                  ),
                                ),
                                Text(
                                  'RUMAH BUDAYA RATNA',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    color: const Color(0xFF6B5E57),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Kanan: Pill Profil + Tombol Notifikasi
                          Flexible(
                            child: ListenableBuilder(
                              listenable: _profilViewModel,
                              builder: (context, _) {
                                final rawName =
                                    _profilViewModel.userName.trim().isNotEmpty
                                        ? _profilViewModel.userName.trim()
                                        : UserSession.instance.userName.trim();
                                final displayName = rawName.isNotEmpty
                                    ? rawName
                                    : _viewModel.userName;
                                final initials =
                                    UserSession.parseInitials(displayName);
                                return GestureDetector(
                                  onTap: () => widget.onNavigateTab?.call(4),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.fromLTRB(4, 4, 10, 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFAF6F0),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFE8DFD3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF58131B),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: const Color(0xFFD8B25A)
                                                  .withValues(alpha: 0.5),
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            initials,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF2B211E),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const NotificationView(),
                                ),
                              );
                              _notificationViewModel.fetchNotifications();
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFDF9),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFE8DFD3),
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Icon(
                                    Icons.notifications_none_rounded,
                                    size: 18,
                                    color: Color(0xFF2B211E),
                                  ),
                                  if (_notificationViewModel.unreadCount > 0)
                                    Positioned(
                                      top: 8,
                                      right: 9,
                                      child: Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFC69B2B),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Search Bar Beranda
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE8DFD3)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  textInputAction: TextInputAction.search,
                  onChanged: _viewModel.updateSearch,
                  style: GoogleFonts.plusJakartaSans(fontSize: 12),
                  decoration: InputDecoration(
                    icon: const Icon(Icons.search,
                        color: AppColors.maroon, size: 20),
                    hintText: 'Cari layanan, agenda, atau fitur Beranda...',
                    hintStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                    border: InputBorder.none,
                    suffixIcon: _viewModel.isSearching
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded,
                                size: 18, color: AppColors.textMuted),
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
              const SizedBox(height: 16),

              // Jika sedang dalam mode pencarian, tampilkan hasil pencarian fitur & konten Beranda
              if (_viewModel.isSearching) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hasil Pencarian Beranda',
                      style: GoogleFonts.lora(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                    ),
                    Text(
                      '${_viewModel.searchResults.length} ditemukan',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_viewModel.searchResults.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 36, horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 40, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        Text(
                          'Fitur atau konten tidak ditemukan',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Coba cari dengan kata kunci seperti "kopi", "agenda", "workshop", atau "profil".',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    children: _viewModel.searchResults.map((result) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ListTile(
                          onTap: () {
                            if (result.targetTab > 0) {
                              widget.onNavigateTab?.call(result.targetTab);
                            }
                          },
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.maroon.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(result.icon,
                                color: AppColors.maroon, size: 20),
                          ),
                          title: Text(
                            result.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                result.subtitle,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.tagBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  result.category,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.maroon,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          trailing: result.targetTab > 0
                              ? const Icon(Icons.arrow_forward_ios_rounded,
                                  size: 14, color: AppColors.maroon)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 20),
              ] else ...[
                // Banner Hero Utama (Carousel 3 Slide)
                _buildHeroBannerCarousel(),
                const SizedBox(height: 20),

                // Akses Cepat Grid
                _buildQuickAccessSection(),
                const SizedBox(height: 24),

                // Koleksi Populer
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Koleksi Populer',
                      style: GoogleFonts.lora(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => widget.onNavigateTab?.call(2),
                      child: Text(
                        'Lihat Semua >',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppColors.maroon,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: _viewModel.popularBooks.map((book) {
                      final isLast = book == _viewModel.popularBooks.last;
                      return Padding(
                        padding: EdgeInsets.only(right: isLast ? 0 : 12),
                        child: _buildPopularBookCard(book),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 24),

                // Agenda Mendatang
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Agenda Mendatang',
                      style: GoogleFonts.lora(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => widget.onNavigateTab?.call(3),
                      child: Text(
                        'Kalender >',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppColors.maroon,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildUpcomingAgendaCard(_viewModel.upcomingAgenda),
                const SizedBox(height: 20),

                // Quote Card
                _buildQuoteCard(
                  _viewModel.quote.isNotEmpty
                      ? _viewModel.quote
                      : ' Selalu terbuka berbagi makanan, tempat tinggal, atau bantuan kepada siapa saja dengan prinsip kesederhanaan.',
                ),
                const SizedBox(height: 24),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroBannerCarousel() {
    const slides = [
      (
        title: 'Rumah Budaya Ratna',
        subtitle:
            'Ruang temu seni, pemikiran, dan rasa di tengah kehangatan tradisi Jawa.',
        image: 'assets/images/welcome_rbr.jpg',
      ),
      (
        title: 'Seduhan Kopi Nusantara',
        subtitle:
            'Nikmati racikan kopi sangrai tradisional di beranda pendopo yang teduh.',
        image: 'assets/images/wedang_uwuh.jpg',
      ),
      (
        title: 'Pustaka Sastra & Arsip',
        subtitle:
            'Ribuan koleksi buku sastra Indonesia dan manuskrip budaya siap dibaca.',
        image: 'assets/images/ruang_literasi.jpg',
      ),
    ];

    return Container(
      constraints: const BoxConstraints(minHeight: 216),
      height: 216,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF58131B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD8B25A).withValues(alpha: 0.45),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            PageView.builder(
              controller: _bannerController,
              itemCount: slides.length,
              onPageChanged: (index) {
                setState(() {
                  _currentBannerIndex = index;
                });
              },
              itemBuilder: (context, index) {
                final slide = slides[index];
                final isFirstSlide = index == 0;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (isFirstSlide) ...[
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        width: 215,
                        child: Transform.scale(
                          scale: 1.32,
                          alignment: const Alignment(0.15, -0.05),
                          child: Image.asset(
                            slide.image,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              color: const Color(0xFF58131B),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            stops: const [0.0, 0.42, 0.68, 0.90],
                            colors: [
                              const Color(0xFF58131B),
                              const Color(0xFF58131B).withValues(alpha: 0.92),
                              const Color(0xFF58131B).withValues(alpha: 0.42),
                              const Color(0xFF58131B).withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      Image.asset(
                        slide.image,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.35, 0.0),
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: const Color(0xFF58131B),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            stops: const [0.0, 0.44, 0.75, 1.0],
                            colors: [
                              const Color(0xFF58131B).withValues(alpha: 0.98),
                              const Color(0xFF58131B).withValues(alpha: 0.92),
                              const Color(0xFF58131B).withValues(alpha: 0.45),
                              const Color(0xFF58131B).withValues(alpha: 0.08),
                            ],
                          ),
                        ),
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF58131B)
                                  .withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFD8B25A)
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFD8B25A),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'CAGAR BUDAYA & LITERASI',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    color: const Color(0xFFFFFDF9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                slide.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.notoSerif(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: isFirstSlide
                                      ? 180
                                      : MediaQuery.of(context).size.width * 0.6,
                                ),
                                child: Text(
                                  slide.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    height: 1.35,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TentangView(),
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC69B2B),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Pelajari Selengkapnya >',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF2B211E),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(slides.length, (index) {
                  final isActive = index == _currentBannerIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(left: 5),
                    width: isActive ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFFD8B25A)
                          : Colors.white.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAccessSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AKSES CEPAT',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildQuickAccessCard(
              Icons.coffee_outlined,
              'Pesan Kopi',
              () => widget.onNavigateTab?.call(1),
            ),
            _buildQuickAccessCard(
              Icons.menu_book_outlined,
              'Katalog Buku',
              () => widget.onNavigateTab?.call(2),
            ),
            _buildQuickAccessCard(
              Icons.calendar_month_outlined,
              'Event',
              () => widget.onNavigateTab?.call(3),
            ),
            _buildQuickAccessCard(
              Icons.person_outline,
              'Profil',
              () => widget.onNavigateTab?.call(4),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickAccessCard(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8DFD3)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF5EFE6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF58131B),
                size: 22,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularBookCard(HomePopularBook book) {
    final imagePath = (book.image != null && book.image!.trim().isNotEmpty)
        ? book.image!.trim()
        : 'assets/images/${book.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '')}.jpg';

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final pustakaVm = PustakaViewModel.instance;
        if (pustakaVm.allBooks.isEmpty && !pustakaVm.isLoading) {
          await pustakaVm.fetchBooks();
        }

        final targetTitle = book.title.trim().toLowerCase();
        final targetImage = imagePath.toLowerCase();
        Book? matchedBook;

        for (final b in pustakaVm.allBooks) {
          final bTitle = b.title.toLowerCase();
          final bCover = b.coverImage.toLowerCase();
          if (targetTitle.contains('dokumen jibril') ||
              targetImage.contains('dokumen_jibril')) {
            if (b.id.trim() == '1' ||
                bCover.contains('dokumen_jibril') ||
                bTitle.contains('dokumen jibril')) {
              matchedBook = b;
              break;
            }
          } else if (targetTitle.contains('laki-laki') ||
              targetImage.contains('laki_laki')) {
            if (bTitle.contains('laki-laki') ||
                bCover.contains('laki_laki')) {
              matchedBook = b;
              break;
            }
          } else if (targetTitle.contains('anjing')) {
            if (b.id.trim() == '2' || bTitle.contains('anjing')) {
              matchedBook = b;
              break;
            }
          } else if (bTitle == targetTitle) {
            matchedBook = b;
            break;
          }
        }

        if (matchedBook != null && mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookDetailView(book: matchedBook!),
            ),
          );
        }
      },
      child: Container(
        width: 125,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8DFD3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 135,
            width: double.infinity,
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  (imagePath.startsWith('http://') ||
                          imagePath.startsWith('https://'))
                      ? Image.network(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            color: book.coverColor,
                            padding: const EdgeInsets.all(8),
                            child: Center(
                              child: Text(
                                book.title,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lora(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                        )
                      : Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            color: book.coverColor,
                            padding: const EdgeInsets.all(8),
                            child: Center(
                              child: Text(
                                book.title,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lora(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                        ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        book.shelf,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lora(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildUpcomingAgendaCard(HomeUpcomingAgenda? agenda) {
    const dayNames = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];
    const monthNames = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MEI',
      'JUN',
      'JUL',
      'AGU',
      'SEP',
      'OKT',
      'NOV',
      'DES',
    ];

    final event = _upcomingEvent;
    final dt = event?.dateTime;
    final day = dt != null ? dayNames[dt.weekday - 1] : (agenda?.day ?? 'SEN');
    final date = dt != null
        ? dt.day.toString().padLeft(2, '0')
        : (agenda?.date ?? '12');
    final month =
        dt != null ? monthNames[dt.month - 1] : (agenda?.month ?? 'SEP');
    final timeLocation = event != null
        ? '${event.time} - ${event.location}'
        : (agenda?.timeLocation ?? '19.00 WIB - Pendopo Utama');
    final title =
        event?.title ?? (agenda?.title ?? 'Malam Akustik & Puisi Nusantara');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD8B25A).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8DFD3)),
            ),
            child: Column(
              children: [
                Text(
                  day,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  date,
                  style: GoogleFonts.lora(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF58131B),
                  ),
                ),
                Text(
                  month,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  timeLocation,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: GoogleFonts.lora(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              var targetEvent = _upcomingEvent;
              if (targetEvent == null) {
                await _loadUpcomingEvent();
                targetEvent = _upcomingEvent;
              }
              if (!mounted) return;
              if (targetEvent != null) {
                final selectedEvent = targetEvent;
                final int? eventId = selectedEvent.id is int
                    ? selectedEvent.id as int
                    : int.tryParse(selectedEvent.id?.toString() ?? '');
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingCheckoutView(
                      eventId: eventId,
                      eventTitle: selectedEvent.title,
                      category: selectedEvent.category,
                      time: selectedEvent.time,
                      location: selectedEvent.location,
                      basePrice: selectedEvent.formattedPrice,
                      eventImage: selectedEvent.image,
                      eventImageFallback: selectedEvent.imageFallback,
                    ),
                  ),
                );
                if (mounted) {
                  _loadUpcomingEvent();
                }
              } else {
                final parts = timeLocation.split(' - ');
                final parsedTime =
                    parts.isNotEmpty ? parts.first.trim() : timeLocation;
                final parsedLocation = parts.length > 1
                    ? parts.sublist(1).join(' - ').trim()
                    : 'Pendopo Utama';
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingCheckoutView(
                      eventTitle: title,
                      time: parsedTime,
                      location: parsedLocation,
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF58131B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Beli Tiket',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuoteCard(String quote) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEBD7A5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD8B25A),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            quote,
            textAlign: TextAlign.center,
            style: GoogleFonts.notoSerif(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: const Color(0xFF3B261D),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '- Ratna Indraswari Ibrahim',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5C4435),
            ),
          ),
        ],
      ),
    );
  }
}
