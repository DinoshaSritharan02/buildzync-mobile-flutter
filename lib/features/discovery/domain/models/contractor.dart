class ContractorProject {
  final String title;
  final String category;
  final String year;
  final String size;
  final String image;
  final String description;

  const ContractorProject({
    required this.title,
    required this.category,
    required this.year,
    required this.size,
    required this.image,
    required this.description,
  });
}

class ContractorReview {
  final String author;
  final String project;
  final double rating;
  final String date;
  final String comment;
  final bool isVerifiedOwner;

  const ContractorReview({
    required this.author,
    required this.project,
    required this.rating,
    required this.date,
    required this.comment,
    this.isVerifiedOwner = true,
  });
}

class Contractor {
  final String id;
  final String name;
  final String location;
  final List<String> services;
  final String verificationBadge;
  final String thumbnail;
  final List<String> portfolioPhotos;

  /// Compatibility alias for thumbnail
  String get logoUrl => thumbnail;
  final double rating;
  final int reviewCount;
  final String experienceYears;
  final String bio;
  final bool isSaved;
  final String cidaGrade;
  final String businessRegNo;
  final String onTimeRate;
  final List<ContractorProject> previousProjects;
  final List<ContractorReview> verifiedReviews;

  const Contractor({
    required this.id,
    required this.name,
    required this.location,
    required this.services,
    required this.verificationBadge,
    required this.thumbnail,
    required this.portfolioPhotos,
    required this.rating,
    required this.reviewCount,
    required this.experienceYears,
    required this.bio,
    this.isSaved = false,
    this.cidaGrade = 'CIDA SP-1 Verified',
    this.businessRegNo = 'PV-00284910',
    this.onTimeRate = '98%',
    this.previousProjects = const [],
    this.verifiedReviews = const [],
  });

  Contractor copyWith({
    bool? isSaved,
    double? rating,
    int? reviewCount,
    List<ContractorReview>? verifiedReviews,
  }) {
    return Contractor(
      id: id,
      name: name,
      location: location,
      services: services,
      verificationBadge: verificationBadge,
      thumbnail: thumbnail,
      portfolioPhotos: portfolioPhotos,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      experienceYears: experienceYears,
      bio: bio,
      isSaved: isSaved ?? this.isSaved,
      cidaGrade: cidaGrade,
      businessRegNo: businessRegNo,
      onTimeRate: onTimeRate,
      previousProjects: previousProjects,
      verifiedReviews: verifiedReviews ?? this.verifiedReviews,
    );
  }
}

class ContractorAiMatch {
  final Contractor contractor;
  final int matchPercent;
  final List<String> reasons;
  final String? watchOut;

  const ContractorAiMatch({
    required this.contractor,
    required this.matchPercent,
    required this.reasons,
    this.watchOut,
  });
}
