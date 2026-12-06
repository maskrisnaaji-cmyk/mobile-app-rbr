import 'dart:math' as math;
import 'package:mobile_app/core/config/api_config.dart';
import 'package:mobile_app/features/agenda/models/presale_tier_model.dart';

class EventModel {
  final dynamic id;
  final String title;
  final String category;
  final String date;
  final DateTime? dateTime;
  final String time;
  final String location;
  final int price;
  final double priceDouble;
  final String formattedPrice;
  final int quota;
  final int sold;
  final int bookedCount;
  final bool isAvailable;
  final int remainingSeats;
  final String seats;
  final String status;
  final String image;
  final String bannerImage;
  final String? imageFallback;
  final bool allSoldOut;
  final String? currentTierName;
  final List<PresaleTierModel> presaleTiers;
  final String? organizerName;
  final String? organizerContact;
  final String? organizerEmail;
  final String? description;

  /// Status apakah tiket agenda telah habis / penuh (berdasarkan kuota aktual & tier aktif)
  bool get isSoldOut =>
      remainingSeats <= 0 ||
      allSoldOut ||
      (presaleTiers.isNotEmpty && (currentTierName == null || currentTierName!.isEmpty));

  EventModel({
    this.id,
    required this.title,
    required this.category,
    required this.date,
    this.dateTime,
    required this.time,
    required this.location,
    required this.price,
    double? priceDouble,
    String? formattedPrice,
    required this.quota,
    required this.sold,
    int? bookedCount,
    bool? isAvailable,
    int? remainingSeats,
    String? seats,
    this.status = 'Aktif',
    required this.image,
    String? bannerImage,
    this.imageFallback,
    this.allSoldOut = false,
    this.currentTierName,
    this.presaleTiers = const [],
    this.organizerName,
    this.organizerContact,
    this.organizerEmail,
    this.description,
  })  : bookedCount = bookedCount ?? sold,
        isAvailable = isAvailable ??
            (allSoldOut
                ? false
                : (quota > 0
                    ? (bookedCount ?? sold) < quota
                    : (status != 'Tiket Penuh' && status != 'Penuh'))),
        priceDouble = priceDouble ?? price.toDouble(),
        formattedPrice = formattedPrice ?? formatRupiah(price),
        remainingSeats = remainingSeats ??
            math.max(0, quota - (bookedCount ?? sold)),
        seats = seats ??
            ((allSoldOut ||
                    (quota > 0
                        ? (bookedCount ?? sold) >= quota
                        : !(isAvailable ?? true)))
                ? 'Tiket Penuh'
                : 'Sisa ${math.max(0, quota - (bookedCount ?? sold))} Kursi'),
        bannerImage = bannerImage ?? image;

  /// Format angka integer ke representasi Rupiah (atau 'Gratis' jika 0)
  static String formatRupiah(int price) {
    if (price <= 0) return 'Gratis';
    final formatted = price.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
    return 'Rp $formatted';
  }

  /// Parser harga fleksibel dari JSON key 'price' backend
  static int parsePrice(dynamic raw) {
    if (raw == null) return 0;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();

    final str = raw.toString().trim();
    if (str.isEmpty ||
        str.toLowerCase() == 'gratis' ||
        str.toLowerCase() == 'free') {
      return 0;
    }

    if (str.contains('.')) {
      final parts = str.split('.');
      if (parts.length == 2 && parts[1].length == 3 && !str.contains(',')) {
        final clean = str.replaceAll('.', '').replaceAll(RegExp(r'[^0-9]'), '');
        return int.tryParse(clean) ?? 0;
      }
      final clean = str.replaceAll(RegExp(r'[^0-9.]'), '');
      final d = double.tryParse(clean);
      if (d != null) return d.toInt();
    }

    final digits = str.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  /// Parser tanggal fleksibel (ISO YYYY-MM-DD atau format bahasa Indonesia)
  /// Parser tanggal aman menggunakan DateTime.parse() dengan penanganan error dan fallback
  static DateTime? parseDate(dynamic rawDate) {
    if (rawDate == null) return null;
    final dateStr = rawDate.toString().trim();
    if (dateStr.isEmpty) return null;

    // 1. Coba DateTime.parse() standar ISO YYYY-MM-DD
    try {
      final parsed = DateTime.parse(dateStr);
      // Cegah bug tahun 1899 atau tahun tidak wajar
      if (parsed.year >= 2000 && parsed.year <= 2100) {
        return parsed;
      }
    } catch (_) {}

    // 2. Coba DateTime.tryParse()
    try {
      final iso = DateTime.tryParse(dateStr);
      if (iso != null && iso.year >= 2000 && iso.year <= 2100) {
        return iso;
      }
    } catch (_) {}

    // 3. Fallback teks Indonesia (contoh: "Sabtu, 28 September 2026")
    final clean = dateStr.toLowerCase();
    final monthMap = {
      'januari': 1, 'februari': 2, 'maret': 3, 'april': 4,
      'mei': 5, 'juni': 6, 'juli': 7, 'agustus': 8,
      'september': 9, 'oktober': 10, 'november': 11, 'desember': 12,
      'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4,
      'jun': 6, 'jul': 7, 'agu': 8, 'agust': 8,
      'sep': 9, 'okt': 10, 'nov': 11, 'des': 12,
    };

    final reg = RegExp(r'(\d{1,2})\s+([a-zA-Z]+)\s+(\d{4})');
    final match = reg.firstMatch(clean);
    if (match != null) {
      final day = int.tryParse(match.group(1)!);
      final monthName = match.group(2)!;
      final year = int.tryParse(match.group(3)!);
      final month = monthMap[monthName];
      if (day != null && month != null && year != null) {
        if (year >= 2000 && year <= 2100) {
          return DateTime(year, month, day);
        }
      }
    }

    return null;
  }

  /// Parser gambar banner agenda (mendukung Cloud URL Vercel Blob, path aset, serta alias banner_image)
  static String resolveEventImage(
    dynamic rawImage,
    dynamic rawBannerImage, {
    String title = '',
    DateTime? eventDate,
  }) {
    String img = '';
    // Utamakan banner_image lalu image
    if (rawBannerImage != null && rawBannerImage.toString().trim().isNotEmpty) {
      img = rawBannerImage.toString().trim();
    } else if (rawImage != null && rawImage.toString().trim().isNotEmpty) {
      img = rawImage.toString().trim();
    }

    // Jika berupa Cloud URL langsung (Vercel Blob / HTTPS / backend uploads)
    final normalizedImg = img.replaceAll('\\', '/');
    if (normalizedImg.startsWith('http://') ||
        normalizedImg.startsWith('https://') ||
        normalizedImg.startsWith('/uploads/') ||
        normalizedImg.startsWith('uploads/')) {
      return ApiConfig.resolveUrl(normalizedImg);
    }

    // Cek judul acara untuk aset lokal yang tersedia di assets/images/
    final normalizedTitle = title.toLowerCase();
    if (normalizedTitle.contains('napak tanah')) {
      return 'assets/images/napak_tanah.png';
    }
    if (normalizedTitle.contains('teater') ||
        normalizedTitle.contains('rungkad') ||
        normalizedTitle.contains('pak rungkad')) {
      return 'assets/images/teather_rungkad.png';
    }
    if (normalizedTitle.contains('obrolan') ||
        normalizedTitle.contains('kearifan')) {
      return 'assets/images/oktober_08_obrolan_budaya.jpg';
    }
    if (normalizedTitle.contains('batik')) {
      return 'assets/images/oktober_09_pameran_batik.jpg';
    }
    if (normalizedTitle.contains('keramik')) {
      return 'assets/images/oktober_11_workshop_keramik.jpg';
    }
    if (normalizedTitle.contains('akustik') ||
        normalizedTitle.contains('puisi')) {
      return 'assets/images/oktober_12_malam_akustik.jpg';
    }
    if (normalizedTitle.contains('sabtu budaya') ||
        normalizedTitle.contains('gotong royong')) {
      return 'assets/images/oktober_13_sabtu_budaya.jpg';
    }

    // Penyesuaian tanggal event Oktober 2026
    if (eventDate?.year == 2026 && eventDate?.month == 10) {
      switch (eventDate!.day) {
        case 8:
          return 'assets/images/oktober_08_obrolan_budaya.jpg';
        case 9:
          return 'assets/images/oktober_09_pameran_batik.jpg';
        case 11:
          return 'assets/images/oktober_11_workshop_keramik.jpg';
        case 12:
          return 'assets/images/oktober_12_malam_akustik.jpg';
        case 13:
          return 'assets/images/oktober_13_sabtu_budaya.jpg';
      }
    }

    // Resolusi path gambar backend ke path aset Flutter
    if (img.isNotEmpty) {
      var clean = img;
      if (clean.startsWith('/')) {
        clean = clean.substring(1);
      }
      if (clean.contains('napak_tanah')) return 'assets/images/napak_tanah.png';
      if (clean.contains('rungkad')) return 'assets/images/teather_rungkad.png';

      if (clean.startsWith('assets/') && !clean.startsWith('assets/images/')) {
        clean = clean.replaceFirst('assets/', 'assets/images/');
      } else if (!clean.startsWith('assets/images/')) {
        clean = 'assets/images/$clean';
      }
      return clean;
    }

    return '';
  }

  /// Fallback gambar alternatif jika file utama gagal dibuka
  static String? resolveImageFallback(String title) {
    final normalizedTitle = title.toLowerCase();
    if (normalizedTitle.contains('napak tanah')) {
      return 'assets/images/napak_tanah.png';
    }
    if (normalizedTitle.contains('teater') ||
        normalizedTitle.contains('rungkad') ||
        normalizedTitle.contains('pak rungkad')) {
      return 'assets/images/teather_rungkad.png';
    }
    return null;
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final title = json['title']?.toString() ??
        json['tittle']?.toString() ??
        'Acara Budaya';
    final category = (json['category'] != null && json['category'].toString().trim().isNotEmpty) ? json['category'].toString().trim() : (json['kategori']?.toString().trim() ?? 'Budaya');
    final rawDate = json['date']?.toString() ?? '';
    final parsedDate = parseDate(rawDate);
    final time = json['time']?.toString() ?? '15:00 WIB';
    final location = json['location']?.toString() ?? 'Pendopo Utama RBR';

    // Memetakan field price secara akurat (tidak otomatis tertulis "Gratis" jika > 0)
    int priceInt = parsePrice(json['price'] ?? json['harga']);

    final quota = int.tryParse(json['quota']?.toString() ?? '') ?? 50;
    final bookedCount = int.tryParse(json['total_sold']?.toString() ?? '') ??
        int.tryParse(json['booked_count']?.toString() ?? '') ??
        int.tryParse(json['sold']?.toString() ?? '') ??
        0;
    final sold = bookedCount;
    final status = json['status']?.toString() ?? 'Tiket Tersedia';

    List<PresaleTierModel> parsedTiers = const [];
    final rawTiers = json['tiers'] ?? json['presale_tiers'];
    if (rawTiers is List) {
      try {
        parsedTiers = rawTiers
            .map((t) => PresaleTierModel.fromJson(t as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.tierOrder.compareTo(b.tierOrder));
      } catch (_) {}
    }

    if (parsedTiers.isEmpty && quota > 0) {
      int qP1 = 0;
      int qP2 = 0;
      int qReg = 0;
      if (quota == 1) {
        qP1 = 1;
      } else if (quota == 2) {
        qP1 = 1;
        qP2 = 1;
      } else {
        qP1 = math.max(1, (quota * 0.25).floor());
        qP2 = math.max(1, (quota * 0.35).floor());
        qReg = math.max(1, quota - qP1 - qP2);
        if (qP1 + qP2 + qReg > quota) {
          qP2 = math.max(0, quota - qP1 - qReg);
        }
      }
      final soldP1 = math.min(bookedCount, qP1);
      final remP1 = qP1 - soldP1;
      final soldP2 = math.min(math.max(0, bookedCount - qP1), qP2);
      final remP2 = qP2 - soldP2;
      final soldReg = math.min(math.max(0, bookedCount - qP1 - qP2), qReg);
      final remReg = qReg - soldReg;

      final activeIdx = remP1 > 0 ? 1 : (remP2 > 0 ? 2 : (remReg > 0 ? 3 : 0));
      parsedTiers = [
        PresaleTierModel(
          id: 0,
          eventId: int.tryParse(json['id']?.toString() ?? '') ?? 0,
          tierName: 'Presale 1',
          tierOrder: 1,
          price: (priceInt * 0.7).round(),
          quota: qP1,
          sold: soldP1,
          remaining: remP1,
          isActive: activeIdx == 1,
          isSoldout: remP1 <= 0,
          isCurrentActive: activeIdx == 1,
        ),
        PresaleTierModel(
          id: 0,
          eventId: int.tryParse(json['id']?.toString() ?? '') ?? 0,
          tierName: 'Presale 2',
          tierOrder: 2,
          price: (priceInt * 0.85).round(),
          quota: qP2,
          sold: soldP2,
          remaining: remP2,
          isActive: activeIdx == 2,
          isSoldout: remP2 <= 0,
          isCurrentActive: activeIdx == 2,
        ),
        PresaleTierModel(
          id: 0,
          eventId: int.tryParse(json['id']?.toString() ?? '') ?? 0,
          tierName: 'Reguler',
          tierOrder: 3,
          price: priceInt,
          quota: qReg,
          sold: soldReg,
          remaining: remReg,
          isActive: activeIdx == 3,
          isSoldout: remReg <= 0,
          isCurrentActive: activeIdx == 3,
        ),
      ];
    }

    final rawActiveTier = json['active_tier'];
    String? currentTier = json['current_tier_name']?.toString();
    int? activeTierPrice;

    final activeTierModel = parsedTiers.cast<PresaleTierModel?>().firstWhere(
          (t) => t != null && t.remainingQuota > 0,
          orElse: () => null,
        );

    if (rawActiveTier is Map) {
      currentTier ??= (rawActiveTier['name'] ?? rawActiveTier['tier_name'])?.toString();
      if (rawActiveTier['price'] != null) {
        activeTierPrice = parsePrice(rawActiveTier['price']);
      }
    }

    if (activeTierModel != null) {
      currentTier ??= activeTierModel.tierName;
      activeTierPrice ??= activeTierModel.price;
    }

    if (activeTierPrice != null) {
      priceInt = activeTierPrice;
    }

    final priceDbl = priceInt.toDouble();
    final formatted = formatRupiah(priceInt);

    int parsedRemainingQuota;
    if (json['remaining_quota'] != null) {
      parsedRemainingQuota =
          int.tryParse(json['remaining_quota'].toString()) ?? 0;
    } else if (json['available_quota'] != null) {
      parsedRemainingQuota =
          int.tryParse(json['available_quota'].toString()) ?? 0;
    } else {
      parsedRemainingQuota = math.max(0, quota - bookedCount);
    }

    final bool parsedAllSoldOut = parsedRemainingQuota <= 0 || activeTierModel == null;

    final rawIsAvailable = json['is_available'];
    final bool isAvailable;
    if (parsedAllSoldOut) {
      isAvailable = false;
    } else if (quota > 0) {
      isAvailable = bookedCount < quota;
    } else if (rawIsAvailable is bool) {
      isAvailable = rawIsAvailable;
    } else if (rawIsAvailable != null) {
      isAvailable = rawIsAvailable.toString().toLowerCase() == 'true' ||
          rawIsAvailable.toString() == '1';
    } else {
      isAvailable = status != 'Tiket Penuh' && status != 'Penuh';
    }

    // Memetakan field image dan banner_image
    final rawImage = json['image'];
    final rawBanner = json['banner_image'] ?? json['bannerImage'];
    final resolvedImage = resolveEventImage(
      rawImage,
      rawBanner,
      title: title,
      eventDate: parsedDate,
    );
    final fallback = resolveImageFallback(title);

    return EventModel(
      id: json['id'],
      title: title,
      category: category,
      date: rawDate,
      dateTime: parsedDate,
      time: time,
      location: location,
      price: priceInt,
      priceDouble: priceDbl,
      formattedPrice: formatted,
      quota: quota,
      sold: sold,
      bookedCount: bookedCount,
      isAvailable: isAvailable,
      remainingSeats: parsedRemainingQuota,
      seats: parsedAllSoldOut || parsedRemainingQuota <= 0
          ? 'Tiket Penuh'
          : 'Sisa $parsedRemainingQuota Kursi',
      status: status,
      image: resolvedImage,
      bannerImage: resolvedImage,
      imageFallback: fallback,
      allSoldOut: parsedAllSoldOut,
      currentTierName: currentTier,
      presaleTiers: parsedTiers,
      organizerName: json['organizer_name']?.toString(),
      organizerContact: json['organizer_contact']?.toString(),
      organizerEmail: json['organizer_email']?.toString(),
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'date': date,
      'time': time,
      'location': location,
      'price': price,
      'quota': quota,
      'sold': sold,
      'booked_count': bookedCount,
      'is_available': isAvailable,
      'all_soldout': allSoldOut,
      'current_tier_name': currentTierName,
      'status': status,
      'image': image,
      'banner_image': bannerImage,
    };
  }
}

