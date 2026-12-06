/// Model data representasi profil pengguna di Rumah Budaya Ratna.
class UserProfileModel {
  final String name;
  final String email;
  final String initials;
  final String? photoUrl;
  final String memberId;
  final int borrowedBooksCount;
  final int culturalAgendasCount;
  final int favoriteCollectionsCount;
  final int reviewsCount;
  final List<Map<String, dynamic>> borrowings;
  final List<Map<String, dynamic>> favorites;
  final List<Map<String, dynamic>> reviews;
  final List<Map<String, dynamic>> orders;
  final List<Map<String, dynamic>> tickets;
  final double avgRating;
  final int totalLikes;

  const UserProfileModel({
    required this.name,
    required this.email,
    required this.initials,
    this.photoUrl,
    required this.memberId,
    this.borrowedBooksCount = 0,
    this.culturalAgendasCount = 0,
    this.favoriteCollectionsCount = 0,
    this.reviewsCount = 0,
    this.borrowings = const [],
    this.favorites = const [],
    this.reviews = const [],
    this.orders = const [],
    this.tickets = const [],
    this.avgRating = 0.0,
    this.totalLikes = 0,
  });

  UserProfileModel copyWith({
    String? name,
    String? email,
    String? initials,
    String? photoUrl,
    String? memberId,
    int? borrowedBooksCount,
    int? culturalAgendasCount,
    int? favoriteCollectionsCount,
    int? reviewsCount,
  }) {
    return UserProfileModel(
      name: name ?? this.name,
      email: email ?? this.email,
      initials: initials ?? this.initials,
      photoUrl: photoUrl ?? this.photoUrl,
      memberId: memberId ?? this.memberId,
      borrowedBooksCount: borrowedBooksCount ?? this.borrowedBooksCount,
      culturalAgendasCount: culturalAgendasCount ?? this.culturalAgendasCount,
      favoriteCollectionsCount:
          favoriteCollectionsCount ?? this.favoriteCollectionsCount,
      reviewsCount: reviewsCount ?? this.reviewsCount,
    );
  }
}

/// Model untuk pertanyaan yang sering diajukan (FAQ) pada pusat bantuan.
class FaqItemModel {
  final String question;
  final String answer;

  const FaqItemModel({
    required this.question,
    required this.answer,
  });
}

/// Model preferensi notifikasi dan privasi pengguna.
class NotificationPreferencesModel {
  final bool notifLoanDue;
  final bool notifWorkshopAgenda;
  final bool notifCuratorArticles;
  final bool notifWhatsapp;
  final bool publicReviewProfile;

  const NotificationPreferencesModel({
    this.notifLoanDue = true,
    this.notifWorkshopAgenda = true,
    this.notifCuratorArticles = true,
    this.notifWhatsapp = true,
    this.publicReviewProfile = false,
  });

  NotificationPreferencesModel copyWith({
    bool? notifLoanDue,
    bool? notifWorkshopAgenda,
    bool? notifCuratorArticles,
    bool? notifWhatsapp,
    bool? publicReviewProfile,
  }) {
    return NotificationPreferencesModel(
      notifLoanDue: notifLoanDue ?? this.notifLoanDue,
      notifWorkshopAgenda: notifWorkshopAgenda ?? this.notifWorkshopAgenda,
      notifCuratorArticles: notifCuratorArticles ?? this.notifCuratorArticles,
      notifWhatsapp: notifWhatsapp ?? this.notifWhatsapp,
      publicReviewProfile: publicReviewProfile ?? this.publicReviewProfile,
    );
  }
}
