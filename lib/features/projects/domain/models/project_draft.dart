import 'package:flutter/foundation.dart';

/// Project Attachment representing uploaded drawings, surveys or specifications.
@immutable
class ProjectAttachment {
  final String id;
  final String? fileAssetId;
  final String name;
  final String fileType; // PDF, DWG, PNG, etc.
  final int sizeBytes;
  final DateTime uploadedAt;

  const ProjectAttachment({
    required this.id,
    this.fileAssetId,
    required this.name,
    required this.fileType,
    required this.sizeBytes,
    required this.uploadedAt,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (fileAssetId != null) 'fileAssetId': fileAssetId,
        'name': name,
        'fileType': fileType,
        'sizeBytes': sizeBytes,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  factory ProjectAttachment.fromJson(Map<String, dynamic> json) => ProjectAttachment(
        id: json['id'] as String,
        fileAssetId: json['fileAssetId'] as String?,
        name: json['name'] as String,
        fileType: json['fileType'] as String,
        sizeBytes: json['sizeBytes'] as int,
        uploadedAt: DateTime.parse(json['uploadedAt'] as String),
      );
}

/// Project Draft Domain Entity (OWN-SCR-010 to OWN-SCR-012, API v2.4 Module 03).
/// Represents an unactivated, uncommitted Owner Project Draft.
@immutable
class ProjectDraft {
  final String id;
  final String title;
  final String district;
  final String detailedLocation;
  final double? estimatedAreaSqFt;
  final String buildingType;
  final String finishTier;
  final String scopeDescription;
  final int? budgetMinorUnits; // Stored in LKR minor units (cents) per DB v3.2 / API v2.4
  final bool targetBudgetDisclosed;
  final int durationMonths;
  final String? coverPhotoAsset;
  final List<ProjectAttachment> attachments;
  final String status; // Always 'DRAFT' for M2-06
  final bool isDirect;
  final String? rowVersion;
  final DateTime? targetStartDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProjectDraft({
    required this.id,
    required this.title,
    required this.district,
    required this.detailedLocation,
    this.estimatedAreaSqFt,
    this.buildingType = 'Residential (Two-Storey Villa)',
    this.finishTier = 'Semi-Luxury',
    required this.scopeDescription,
    this.budgetMinorUnits,
    this.targetBudgetDisclosed = true,
    this.durationMonths = 12,
    this.coverPhotoAsset,
    this.attachments = const [],
    this.status = 'DRAFT',
    this.isDirect = false,
    this.rowVersion,
    this.targetStartDate,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Factory constructor to initialize a fresh, empty draft.
  factory ProjectDraft.createEmpty(String id) {
    final now = DateTime.now();
    return ProjectDraft(
      id: id,
      title: '',
      district: 'Colombo',
      detailedLocation: '',
      estimatedAreaSqFt: null,
      buildingType: 'Residential (Two-Storey Villa)',
      finishTier: 'Semi-Luxury',
      scopeDescription: '',
      budgetMinorUnits: null,
      targetBudgetDisclosed: false,
      durationMonths: 12,
      coverPhotoAsset: null,
      attachments: const [],
      status: 'DRAFT',
      isDirect: false,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Whole LKR amount representation.
  double? get budgetLkr =>
      budgetMinorUnits == null ? null : budgetMinorUnits! / 100.0;

  /// Computed target handover date (estimated from creation date + duration months).
  DateTime get targetHandoverDate =>
      createdAt.add(Duration(days: durationMonths * 30));

  /// Step 1 Validation: Project Title, District, and Scope of Work are required.
  bool get isValidStep1 =>
      title.trim().isNotEmpty &&
      district.trim().isNotEmpty &&
      scopeDescription.trim().length >= 10;

  /// Step 2 Validation: Budget > 0 and Duration > 0.
  bool get isValidStep2 =>
      budgetMinorUnits != null &&
      budgetMinorUnits! > 0 &&
      durationMonths >= 3 &&
      durationMonths <= 36;

  /// Full Readiness Check for M2-07 Sourcing Gate (OWN-SCR-012).
  bool get isReadyForTender => isValidStep1 && isValidStep2;

  ProjectDraft copyWith({
    String? id,
    String? title,
    String? district,
    String? detailedLocation,
    double? estimatedAreaSqFt,
    String? buildingType,
    String? finishTier,
    String? scopeDescription,
    int? budgetMinorUnits,
    bool? targetBudgetDisclosed,
    int? durationMonths,
    String? coverPhotoAsset,
    List<ProjectAttachment>? attachments,
    String? status,
    bool? isDirect,
    String? rowVersion,
    DateTime? targetStartDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProjectDraft(
      id: id ?? this.id,
      title: title ?? this.title,
      district: district ?? this.district,
      detailedLocation: detailedLocation ?? this.detailedLocation,
      estimatedAreaSqFt: estimatedAreaSqFt ?? this.estimatedAreaSqFt,
      buildingType: buildingType ?? this.buildingType,
      finishTier: finishTier ?? this.finishTier,
      scopeDescription: scopeDescription ?? this.scopeDescription,
      budgetMinorUnits: budgetMinorUnits ?? this.budgetMinorUnits,
      targetBudgetDisclosed: targetBudgetDisclosed ?? this.targetBudgetDisclosed,
      durationMonths: durationMonths ?? this.durationMonths,
      coverPhotoAsset: coverPhotoAsset ?? this.coverPhotoAsset,
      attachments: attachments ?? this.attachments,
      status: status ?? this.status,
      isDirect: isDirect ?? this.isDirect,
      rowVersion: rowVersion ?? this.rowVersion,
      targetStartDate: targetStartDate ?? this.targetStartDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'district': district,
        'detailedLocation': detailedLocation,
        'estimatedAreaSqFt': estimatedAreaSqFt,
        'buildingType': buildingType,
        'finishTier': finishTier,
        'scopeDescription': scopeDescription,
        'budgetMinorUnits': budgetMinorUnits,
        'targetBudgetDisclosed': targetBudgetDisclosed,
        'durationMonths': durationMonths,
        'coverPhotoAsset': coverPhotoAsset,
        'attachments': attachments.map((a) => a.toJson()).toList(),
        'status': status,
        'isDirect': isDirect,
        if (rowVersion != null) 'rowVersion': rowVersion,
        if (targetStartDate != null)
          'targetStartDate': targetStartDate!.toIso8601String().split('T').first,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ProjectDraft.fromJson(Map<String, dynamic> json) => ProjectDraft(
        id: (json['id'] ?? json['projectId'] ?? '') as String,
        title: json['title'] as String? ?? '',
        district: json['district'] as String? ?? 'Colombo',
        detailedLocation: (json['detailedLocation'] ?? json['location']) as String? ?? '',
        estimatedAreaSqFt: (json['estimatedAreaSqFt'] as num?)?.toDouble(),
        buildingType: (json['buildingType'] ?? json['projectType']) as String? ?? 'Residential (Two-Storey Villa)',
        finishTier: json['finishTier'] as String? ?? 'Semi-Luxury',
        scopeDescription: json['scopeDescription'] as String? ?? '',
        budgetMinorUnits: int.tryParse(
          '${json['budgetMinorUnits'] ?? json['baselineBudgetMinorUnits'] ?? ''}',
        ),
        targetBudgetDisclosed: json['targetBudgetDisclosed'] as bool? ?? true,
        durationMonths: (json['durationMonths'] as num?)?.toInt() ??
            (json['requestedHandoverMonths'] as num?)?.toInt() ??
            12,
        coverPhotoAsset: (json['coverPhotoAsset'] ??
            json['coverPhotoUrl'] ??
            json['coverImageUrl']) as String?,
        attachments: (json['attachments'] as List<dynamic>?)
                ?.map((e) => ProjectAttachment.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        status: json['status'] as String? ?? 'DRAFT',
        isDirect: json['isDirect'] as bool? ?? false,
        rowVersion: json['rowVersion']?.toString(),
        targetStartDate: DateTime.tryParse(
          '${json['targetStartDate'] ?? json['ownerRequiredStartDate'] ?? ''}',
        ),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      );
}
