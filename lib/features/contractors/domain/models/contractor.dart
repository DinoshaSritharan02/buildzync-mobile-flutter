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
  final String cidaGrade; // e.g. 'C1', 'C4', 'C6', or '' for Tier 1/2
  final bool isVerified;
  final String verificationTier; // 'IdentityVerified' | 'BusinessVerified' | 'CidaVerified' | 'None'
  final String verifiedScopeLabel;
  final String? cidaSpecialty;
  final String? cidaExpiresAt;
  final bool isCidaActive;
  final int yearsInBusiness;
  final String district;
  final List<String> serviceDistricts;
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
    this.verificationTier = 'None',
    this.verifiedScopeLabel = '',
    this.cidaSpecialty,
    this.cidaExpiresAt,
    this.isCidaActive = false,
    required this.yearsInBusiness,
    required this.district,
    this.serviceDistricts = const [],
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
    String? verificationTier,
    String? verifiedScopeLabel,
    String? cidaSpecialty,
    String? cidaExpiresAt,
    bool? isCidaActive,
    int? yearsInBusiness,
    String? district,
    List<String>? serviceDistricts,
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
      verificationTier: verificationTier ?? this.verificationTier,
      verifiedScopeLabel: verifiedScopeLabel ?? this.verifiedScopeLabel,
      cidaSpecialty: cidaSpecialty ?? this.cidaSpecialty,
      cidaExpiresAt: cidaExpiresAt ?? this.cidaExpiresAt,
      isCidaActive: isCidaActive ?? this.isCidaActive,
      yearsInBusiness: yearsInBusiness ?? this.yearsInBusiness,
      district: district ?? this.district,
      serviceDistricts: serviceDistricts ?? this.serviceDistricts,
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
        'verificationTier': verificationTier,
        'verifiedScopeLabel': verifiedScopeLabel,
        'cidaSpecialty': cidaSpecialty,
        'cidaExpiresAt': cidaExpiresAt,
        'isCidaActive': isCidaActive,
        'yearsInBusiness': yearsInBusiness,
        'district': district,
        'serviceDistricts': serviceDistricts,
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
      cidaGrade: json['cidaGrade'] as String? ?? '',
      isVerified: json['isVerified'] as bool? ?? true,
      verificationTier: json['verificationTier'] as String? ?? 'None',
      verifiedScopeLabel: json['verifiedScopeLabel'] as String? ?? '',
      cidaSpecialty: json['cidaSpecialty'] as String?,
      cidaExpiresAt: json['cidaExpiresAt'] as String?,
      isCidaActive: json['isCidaActive'] as bool? ?? false,
      yearsInBusiness: json['yearsInBusiness'] as int? ?? 5,
      district: json['district'] as String,
      serviceDistricts: (json['serviceDistricts'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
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

  /// Returns true if this contractor's operating regions cover [targetDistrict].
  bool servesDistrict(String targetDistrict) {
    final target = targetDistrict.trim().toLowerCase();
    if (target.isEmpty) return true;
    if (serviceDistricts.isNotEmpty) {
      for (final d in serviceDistricts) {
        final norm = d.trim().toLowerCase();
        if (norm == 'all island' || norm == target || norm.contains(target) || target.contains(norm)) {
          return true;
        }
      }
      return false;
    }
    final summary = district.trim().toLowerCase();
    if (summary == 'all island') return true;
    return summary.contains(target) || target.contains(summary);
  }

  /// Resolves the positive 3-tier trust badge level.
  String get effectiveTrustTier {
    if (verificationTier == 'CidaVerified' ||
        verificationTier == 'BusinessVerified' ||
        verificationTier == 'IdentityVerified') {
      return verificationTier;
    }
    if (isVerified) {
      final cleanGrade = cidaGrade.trim();
      if (cleanGrade.isNotEmpty && cleanGrade.toLowerCase() != 'pending') {
        return 'CidaVerified';
      }
      return 'BusinessVerified';
    }
    return 'None';
  }

  String get trustBadgeLabel {
    switch (effectiveTrustTier) {
      case 'CidaVerified':
        final g = cidaGrade.trim();
        if (g.isNotEmpty && g.toLowerCase() != 'pending') {
          return g.toUpperCase().startsWith('CIDA')
              ? 'CIDA Verified • $g'
              : 'CIDA Verified • Grade $g';
        }
        return 'CIDA Verified';
      case 'BusinessVerified':
        return 'Business Verified';
      case 'IdentityVerified':
        return 'Identity Verified';
      default:
        return 'Profile Submitted';
    }
  }

  String get trustBadgeShortTag {
    switch (effectiveTrustTier) {
      case 'CidaVerified':
        final g = cidaGrade.trim();
        return g.isNotEmpty ? (g.toUpperCase().startsWith('CIDA') ? g : 'CIDA $g') : 'CIDA';
      case 'BusinessVerified':
        return 'Business';
      case 'IdentityVerified':
        return 'Identity';
      default:
        return 'Builder';
    }
  }

  String get trustBadgeOwnerSummary {
    switch (effectiveTrustTier) {
      case 'CidaVerified':
        return 'Active CIDA certificate, grade & expiry verified by BuildZync Admin. Ideal for large homes & bank loan projects.';
      case 'BusinessVerified':
        return 'Legally registered Sri Lankan business (BR verified). Trusted for private homes & renovations.';
      case 'IdentityVerified':
        return 'Personal NIC, address & phone verified by BuildZync Admin. Ideal for small works & budget builds.';
      default:
        return 'Verification review in progress by BuildZync Admin.';
    }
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
