import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/core/theme/colors.dart';
import 'package:mobile_app/features/profil/models/profil_model.dart';

class DigitalLibraryCard extends StatelessWidget {
  final UserProfileModel profile;

  const DigitalLibraryCard({super.key, required this.profile});

  ImageProvider<Object>? _photoProvider() {
    final photoUrl = profile.photoUrl?.trim().replaceAll('\\', '/');
    if (photoUrl == null || photoUrl.isEmpty) return null;
    if (photoUrl.startsWith('http://') ||
        photoUrl.startsWith('https://') ||
        photoUrl.startsWith('/uploads/') ||
        photoUrl.startsWith('uploads/')) {
      return NetworkImage(ApiConfig.resolveUrl(photoUrl));
    }
    if (kIsWeb) return null;
    return FileImage(File(photoUrl));
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photoProvider();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Tutup kartu pustaka digital',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
            Container(
              constraints: const BoxConstraints(maxWidth: 520),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4A0B17), Color(0xFF7A162B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFD8B56D), width: 1.2),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black38,
                      blurRadius: 24,
                      offset: Offset(0, 10)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.09,
                      child: Image.asset(
                          'assets/images/rbr_frontt.jpg',
                          fit: BoxFit.cover),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset('assets/images/rbr_front.jpeg',
                                  width: 42, height: 42, fit: BoxFit.cover),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'KARTU PUSTAKA DIGITAL\nRUMAH BUDAYA RATNA',
                                style: GoogleFonts.plusJakartaSans(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    height: 1.35,
                                    letterSpacing: 0.5),
                              ),
                            ),
                            _statusBadge(),
                          ],
                        ),
                        const SizedBox(height: 22),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final compact = constraints.maxWidth < 360;
                            return compact
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                        _profileColumn(photo),
                                        const SizedBox(height: 18),
                                        _qrColumn()
                                      ])
                                : Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                        Expanded(child: _profileColumn(photo)),
                                        const SizedBox(width: 16),
                                        _qrColumn()
                                      ]);
                          },
                        ),
                        const SizedBox(height: 18),
                        Text(
                            'Tunjukkan kartu ini kepada pustakawan saat menggunakan layanan pustaka.',
                            style: GoogleFonts.plusJakartaSans(
                                color: Colors.white70,
                                fontSize: 10,
                                height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child:
                    const Text('Tutup', style: TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            borderRadius: BorderRadius.circular(20)),
        child: Text('AKTIF',
            style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF166534),
                fontSize: 9,
                fontWeight: FontWeight.w800)),
      );

  Widget _profileColumn(ImageProvider<Object>? photo) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: const Color(0xFFF5EBE6),
            backgroundImage: photo,
            child: photo == null
                ? Text(profile.initials,
                    style: GoogleFonts.plusJakartaSans(
                        color: AppColors.maroon,
                        fontSize: 24,
                        fontWeight: FontWeight.bold))
                : null,
          ),
          const SizedBox(height: 14),
          Text(profile.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.lora(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Anggota Pustaka Aktif',
              style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFFF3D9A2),
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      );

  Widget _qrColumn() => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            QrImageView(
                data: profile.memberId,
                size: 122,
                version: QrVersions.auto,
                backgroundColor: Colors.white),
            const SizedBox(height: 6),
            SizedBox(
                width: 122,
                child: Text(profile.memberId,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                        color: AppColors.maroon,
                        fontSize: 10,
                        fontWeight: FontWeight.bold))),
            const SizedBox(height: 2),
            SizedBox(
                width: 122,
                child: Text(profile.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                        color: AppColors.greyText, fontSize: 8))),
          ],
        ),
      );
}
