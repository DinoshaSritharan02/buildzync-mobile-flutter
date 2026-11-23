import 'package:flutter/foundation.dart';

/// Represents a completed contractor portfolio showcase project.
@immutable
class ContractorProject {
  final String id;
  final String title;
  final String location;
  final int completionYear;
  final double sizeSqFt;
  final int? costMinorUnits; // In LKR cents
  final String photoAsset;
  final String description;

  const ContractorProject({
    required this.id,
    required this.title,
    required this.location,
    required this.completionYear,
    required this.sizeSqFt,
    this.costMinorUnits,
    required this.photoAsset,
    this.description = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'location': location,
        'completionYear': completionYear,
        'sizeSqFt': sizeSqFt,
        'costMinorUnits': costMinorUnits,
        'photoAsset': photoAsset,
        'description': description,
      };

  factory ContractorProject.fromJson(Map<String, dynamic> json) {
    return ContractorProject(
      id: json['id'] as String,
      title: json['title'] as String,
      location: json['location'] as String,
      completionYear: json['completionYear'] as int,
      sizeSqFt: (json['sizeSqFt'] as num).toDouble(),
      costMinorUnits: json['costMinorUnits'] as int?,
      photoAsset: json['photoAsset'] as String,
      description: json['description'] as String? ?? '',
    );
  }
}

/// Represents a verified client review on a contractor's public profile.
@immutable
class ContractorReview {
  final String id;
  final String reviewerName;
  final String projectTitle;
  final double rating;
  final String reviewDate;
  final String reviewText;

  const ContractorReview({
    required this.id,
    required this.reviewerName,
    required this.projectTitle,
    required this.rating,
    required this.reviewDate,
    required this.reviewText,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'reviewerName': reviewerName,
        'projectTitle': projectTitle,
        'rating': rating,
        'reviewDate': reviewDate,
        'reviewText': reviewText,
      };

  factory ContractorReview.fromJson(Map<String, dynamic> json) {
    return ContractorReview(
      id: json['id'] as String,
      reviewerName: json['reviewerName'] as String,
      projectTitle: json['projectTitle'] as String,
      rating: (json['rating'] as num).toDouble(),
      reviewDate: json['reviewDate'] as String,
      reviewText: json['reviewText'] as String,
    );
  }
}

/// Represents an authoritative CIDA-registered Contractor Organization.
@immutable
class Contractor {
  final String id;
  final String companyName;
  final String logoAsset;
  final String coverAsset;
  final String cidaGrade; // e.g. 'CIDA C1', 'CIDA C2', 'CIDA C3'
  final bool isVerified;
  final int yearsInBusiness;
  final String district;
  final String province;
  final int completedProjectsCount;
  final double rating;
  final int reviewCount;
  final List<String> specializations;
  final String bio;
  final bool isSaved;
  final List<ContractorProject> portfolio;
  final List<ContractorReview> reviews;

  const Contractor({
    required this.id,
    required this.companyName,
    required this.logoAsset,
    required this.coverAsset,
    required this.cidaGrade,
    this.isVerified = true,
    required this.yearsInBusiness,
    required this.district,
    required this.province,
    required this.completedProjectsCount,
    required this.rating,
    required this.reviewCount,
    this.specializations = const ['Residential'],
    this.bio = '',
    this.isSaved = false,
    this.portfolio = const [],
    this.reviews = const [],
  });

  Contractor copyWith({
    String? id,
    String? companyName,
    String? logoAsset,
    String? coverAsset,
    String? cidaGrade,
    bool? isVerified,
    int? yearsInBusiness,
    String? district,
    String? province,
    int? completedProjectsCount,
    double? rating,
    int? reviewCount,
    List<String>? specializations,
    String? bio,
    bool? isSaved,
    List<ContractorProject>? portfolio,
    List<ContractorReview>? reviews,
  }) {
    return Contractor(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      logoAsset: logoAsset ?? this.logoAsset,
      coverAsset: coverAsset ?? this.coverAsset,
      cidaGrade: cidaGrade ?? this.cidaGrade,
      isVerified: isVerified ?? this.isVerified,
      yearsInBusiness: yearsInBusiness ?? this.yearsInBusiness,
      district: district ?? this.district,
      province: province ?? this.province,
      completedProjectsCount:
          completedProjectsCount ?? this.completedProjectsCount,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      specializations: specializations ?? this.specializations,
      bio: bio ?? this.bio,
      isSaved: isSaved ?? this.isSaved,
      portfolio: portfolio ?? this.portfolio,
      reviews: reviews ?? this.reviews,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'companyName': companyName,
        'logoAsset': logoAsset,
        'coverAsset': coverAsset,
        'cidaGrade': cidaGrade,
        'isVerified': isVerified,
        'yearsInBusiness': yearsInBusiness,
        'district': district,
        'province': province,
        'completedProjectsCount': completedProjectsCount,
        'rating': rating,
        'reviewCount': reviewCount,
        'specializations': specializations,
        'bio': bio,
        'isSaved': isSaved,
        'portfolio': portfolio.map((p) => p.toJson()).toList(),
        'reviews': reviews.map((r) => r.toJson()).toList(),
      };

  factory Contractor.fromJson(Map<String, dynamic> json) {
    return Contractor(
      id: json['id'] as String,
      companyName: json['companyName'] as String,
      logoAsset: json['logoAsset'] as String,
      coverAsset: json['coverAsset'] as String,
      cidaGrade: json['cidaGrade'] as String,
      isVerified: json['isVerified'] as bool? ?? true,
      yearsInBusiness: json['yearsInBusiness'] as int? ?? 5,
      district: json['district'] as String,
      province: json['province'] as String? ?? 'Western Province',
      completedProjectsCount: json['completedProjectsCount'] as int? ?? 10,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      reviewCount: json['reviewCount'] as int? ?? 5,
      specializations: (json['specializations'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const ['Residential'],
      bio: json['bio'] as String? ?? '',
      isSaved: json['isSaved'] as bool? ?? false,
      portfolio: (json['portfolio'] as List<dynamic>?)
              ?.map((e) => ContractorProject.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      reviews: (json['reviews'] as List<dynamic>?)
              ?.map((e) => ContractorReview.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

/// Represents an AI 01 Matchmaker recommendation result.
@immutable
class ContractorAiMatch {
  final Contractor contractor;
  final int matchPercentage; // e.g. 96
  final List<String> suitabilityRationale;
  final String highlightBadge;

  const ContractorAiMatch({
    required this.contractor,
    required this.matchPercentage,
    required this.suitabilityRationale,
    required this.highlightBadge,
  });
}
