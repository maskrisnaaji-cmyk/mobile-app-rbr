import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_app/core/theme/colors.dart';

/// Komponen Header untuk halaman Login & Register
/// Menampilkan header maroon melengkung dengan tombol kembali, badge EST. 2024,
/// logo RBR berbingkai emas ganda, dan teks sambutan.
class AuthHeaderWidget extends StatelessWidget {
  final String welcomeText;
  final String title;
  final String subtitle;
  final String badgeText;
  final VoidCallback? onBack;

  const AuthHeaderWidget({
    super.key,
    this.welcomeText = 'Selamat Datang di',
    this.title = 'Rumah Budaya Ratna',
    this.subtitle = 'LIBRARY CAFE • BOOKSHOP • FORTUNE TELLING',
    this.badgeText = 'EST. 2024',
    this.onBack,
  });

  static const Color _maroon = Color(0xFF58141A);
  static const Color _gold = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: const BoxDecoration(
        color: _maroon,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Baris atas: tombol bulat transparan kembali di kiri & badge EST. 2024 di kanan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onBack ?? () => Navigator.maybePop(context),
                  child: const SizedBox(
                    width: 38,
                    height: 38,
                    child: Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _gold.withValues(alpha: 0.7),
                    width: 1,
                  ),
                ),
                child: Text(
                  badgeText,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: _gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Tengah: lingkaran logo RBR berlatar krem dengan border ganda warna emas (#D4AF37)
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _gold, width: 1.5),
            ),
            child: Container(
              width: 68,
              height: 68,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
                border: Border.all(color: _gold, width: 1.5),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/rbr_front.jpeg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text(
                      'RBR',
                      style: TextStyle(
                        color: _maroon,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          Text(
            welcomeText,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 4),

          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.lora(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontStyle: FontStyle.italic,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),

          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
              color: _gold,
            ),
          ),
        ],
      ),
    );
  }
}
