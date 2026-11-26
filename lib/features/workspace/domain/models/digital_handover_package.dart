import 'package:flutter/foundation.dart';

/// Lifecycle statuses for Digital Handover package (OWN-SCR-031 / Workflow A10)
enum HandoverStatus {
  draft,
  published,
  returnedForCompletion,
  acknowledged,
  completed,
}

extension HandoverStatusX on HandoverStatus {
  String get label {
    switch (this) {
      case HandoverStatus.draft:
        return 'Draft Preparation';
      case HandoverStatus.published:
        return 'Ready for Owner Review';
      case HandoverStatus.returnedForCompletion:
        return 'Returned for Rectification';
      case HandoverStatus.acknowledged:
        return 'Owner Acknowledged';
      case HandoverStatus.completed:
        return 'Handover Completed';
    }
  }

  bool get isActionableByOwner =>
      this == HandoverStatus.published || this == HandoverStatus.returnedForCompletion;
}

/// A single statutory or completion checklist item within the handover dossier
@immutable
class HandoverChecklistItem {
  final String id;
  final String title;
  final String? description;
  final bool isCompleted;
  final bool isRequired;
  final String? documentTitle;
  final String? documentSubtitle;
  final String? authorOrIssuer;
  final String? documentType;

  const HandoverChecklistItem({
    required this.id,
    required this.title,
    this.description,
    this.isCompleted = false,
    this.isRequired = true,
    this.documentTitle,
    this.documentSubtitle,
    this.authorOrIssuer,
    this.documentType,
  });

  HandoverChecklistItem copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    bool? isRequired,
    String? documentTitle,
    String? documentSubtitle,
    String? authorOrIssuer,
    String? documentType,
  }) {
    return HandoverChecklistItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      isRequired: isRequired ?? this.isRequired,
      documentTitle: documentTitle ?? this.documentTitle,
      documentSubtitle: documentSubtitle ?? this.documentSubtitle,
      authorOrIssuer: authorOrIssuer ?? this.authorOrIssuer,
      documentType: documentType ?? this.documentType,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'isCompleted': isCompleted,
        'isRequired': isRequired,
        'documentTitle': documentTitle,
        'documentSubtitle': documentSubtitle,
        'authorOrIssuer': authorOrIssuer,
        'documentType': documentType,
      };

  factory HandoverChecklistItem.fromJson(Map<String, dynamic> json) =>
      HandoverChecklistItem(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        isCompleted: json['isCompleted'] as bool? ?? false,
        isRequired: json['isRequired'] as bool? ?? true,
        documentTitle: json['documentTitle'] as String?,
        documentSubtitle: json['documentSubtitle'] as String?,
        authorOrIssuer: json['authorOrIssuer'] as String?,
        documentType: json['documentType'] as String?,
      );
}

/// A published warranty, manual, or as-built technical drawing
@immutable
class HandoverDocument {
  final String id;
  final String title;
  final String documentType;
  final String category; // 'warranty', 'asBuilt', 'manual'
  final String version;
  final DateTime publicationDate;
  final String authorOrIssuer;
  final String? subtitle;
  final String? fileSize;
  final String? downloadUrl;

  const HandoverDocument({
    required this.id,
    required this.title,
    required this.documentType,
    required this.category,
    required this.version,
    required this.publicationDate,
    required this.authorOrIssuer,
    this.subtitle,
    this.fileSize,
    this.downloadUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'documentType': documentType,
        'category': category,
        'version': version,
        'publicationDate': publicationDate.toIso8601String(),
        'authorOrIssuer': authorOrIssuer,
        'subtitle': subtitle,
        'fileSize': fileSize,
        'downloadUrl': downloadUrl,
      };

  factory HandoverDocument.fromJson(Map<String, dynamic> json) =>
      HandoverDocument(
        id: json['id'] as String,
        title: json['title'] as String,
        documentType: json['documentType'] as String,
        category: json['category'] as String,
        version: json['version'] as String,
        publicationDate: DateTime.parse(json['publicationDate'] as String),
        authorOrIssuer: json['authorOrIssuer'] as String,
        subtitle: json['subtitle'] as String?,
        fileSize: json['fileSize'] as String?,
        downloadUrl: json['downloadUrl'] as String?,
      );
}

/// Chronological events in the lifecycle of a Handover Package
enum HandoverEventType {
  prepared,
  published,
  returned,
  pmCorrected,
  revisedPublished,
  acknowledged,
  projectCompleted,
}

@immutable
class HandoverHistoryEvent {
  final String id;
  final String packageId;
  final int version;
  final HandoverEventType eventType;
  final String actorRole;
  final DateTime timestamp;
  final String summary;
  final String? details;

  const HandoverHistoryEvent({
    required this.id,
    required this.packageId,
    required this.version,
    required this.eventType,
    required this.actorRole,
    required this.timestamp,
    required this.summary,
    this.details,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'packageId': packageId,
        'version': version,
        'eventType': eventType.name,
        'actorRole': actorRole,
        'timestamp': timestamp.toIso8601String(),
        'summary': summary,
        'details': details,
      };

  factory HandoverHistoryEvent.fromJson(Map<String, dynamic> json) =>
      HandoverHistoryEvent(
        id: json['id'] as String,
        packageId: json['packageId'] as String,
        version: json['version'] as int,
        eventType: HandoverEventType.values.firstWhere(
          (e) => e.name == json['eventType'],
          orElse: () => HandoverEventType.published,
        ),
        actorRole: json['actorRole'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        summary: json['summary'] as String,
        details: json['details'] as String?,
      );
}

/// Digital Handover Package Entity (OWN-SCR-031 / M8-03)
@immutable
class DigitalHandoverPackage {
  final String id;
  final String projectId;
  final int version;
  final HandoverStatus status;
  final DateTime submissionDate;
  final DateTime? publishedAt;
  final DateTime? acknowledgedAt;
  final String title;
  final String dossierSummary;
  final List<HandoverChecklistItem> checklistItems;
  final List<HandoverDocument> warrantyDocuments;
  final List<HandoverDocument> asBuiltDrawings;
  final List<HandoverDocument> operationManuals;
  final List<String> outstandingDefects;
  final String? returnReason;
  final DateTime? returnedAt;
  final double? ownerRating;
  final int? punctualityRating;
  final int? qualityRating;
  final int? budgetRating;
  final String? ownerReviewComment;
  final bool isReviewVerifiedByPlatform;
  final bool isPublishedToOwner;

  const DigitalHandoverPackage({
    required this.id,
    required this.projectId,
    required this.version,
    required this.status,
    required this.submissionDate,
    this.publishedAt,
    this.acknowledgedAt,
    required this.title,
    required this.dossierSummary,
    required this.checklistItems,
    required this.warrantyDocuments,
    this.asBuiltDrawings = const [],
    this.operationManuals = const [],
    this.outstandingDefects = const [],
    this.returnReason,
    this.returnedAt,
    this.ownerRating,
    this.punctualityRating,
    this.qualityRating,
    this.budgetRating,
    this.ownerReviewComment,
    this.isReviewVerifiedByPlatform = false,
    this.isPublishedToOwner = true,
  });

  /// True if all mandatory checklist items are complete
  bool get areAllRequiredChecklistItemsComplete =>
      checklistItems.where((i) => i.isRequired).every((i) => i.isCompleted);

  /// True if there are outstanding blocking defects
  bool get hasOutstandingDefects => outstandingDefects.isNotEmpty;

  /// Count of outstanding defects
  int get outstandingDefectsCount => outstandingDefects.length;

  /// True if eligible for Owner acknowledgement
  bool get canAcknowledge =>
      isPublishedToOwner &&
      areAllRequiredChecklistItemsComplete &&
      (status == HandoverStatus.published || status == HandoverStatus.returnedForCompletion);

  /// True if eligible for return
  bool get canReturn =>
      isPublishedToOwner &&
      (status == HandoverStatus.published || status == HandoverStatus.returnedForCompletion);

  DigitalHandoverPackage copyWith({
    String? id,
    String? projectId,
    int? version,
    HandoverStatus? status,
    DateTime? submissionDate,
    DateTime? publishedAt,
    DateTime? acknowledgedAt,
    String? title,
    String? dossierSummary,
    List<HandoverChecklistItem>? checklistItems,
    List<HandoverDocument>? warrantyDocuments,
    List<HandoverDocument>? asBuiltDrawings,
    List<HandoverDocument>? operationManuals,
    List<String>? outstandingDefects,
    String? returnReason,
    bool clearReturnReason = false,
    DateTime? returnedAt,
    double? ownerRating,
    int? punctualityRating,
    int? qualityRating,
    int? budgetRating,
    String? ownerReviewComment,
    bool? isReviewVerifiedByPlatform,
    bool? isPublishedToOwner,
  }) {
    return DigitalHandoverPackage(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      version: version ?? this.version,
      status: status ?? this.status,
      submissionDate: submissionDate ?? this.submissionDate,
      publishedAt: publishedAt ?? this.publishedAt,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      title: title ?? this.title,
      dossierSummary: dossierSummary ?? this.dossierSummary,
      checklistItems: checklistItems ?? this.checklistItems,
      warrantyDocuments: warrantyDocuments ?? this.warrantyDocuments,
      asBuiltDrawings: asBuiltDrawings ?? this.asBuiltDrawings,
      operationManuals: operationManuals ?? this.operationManuals,
      outstandingDefects: outstandingDefects ?? this.outstandingDefects,
      returnReason: clearReturnReason ? null : (returnReason ?? this.returnReason),
      returnedAt: clearReturnReason ? null : (returnedAt ?? this.returnedAt),
      ownerRating: ownerRating ?? this.ownerRating,
      punctualityRating: punctualityRating ?? this.punctualityRating,
      qualityRating: qualityRating ?? this.qualityRating,
      budgetRating: budgetRating ?? this.budgetRating,
      ownerReviewComment: ownerReviewComment ?? this.ownerReviewComment,
      isReviewVerifiedByPlatform:
          isReviewVerifiedByPlatform ?? this.isReviewVerifiedByPlatform,
      isPublishedToOwner: isPublishedToOwner ?? this.isPublishedToOwner,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'version': version,
        'status': status.name,
        'submissionDate': submissionDate.toIso8601String(),
        'publishedAt': publishedAt?.toIso8601String(),
        'acknowledgedAt': acknowledgedAt?.toIso8601String(),
        'title': title,
        'dossierSummary': dossierSummary,
        'checklistItems': checklistItems.map((i) => i.toJson()).toList(),
        'warrantyDocuments': warrantyDocuments.map((d) => d.toJson()).toList(),
        'asBuiltDrawings': asBuiltDrawings.map((d) => d.toJson()).toList(),
        'operationManuals': operationManuals.map((d) => d.toJson()).toList(),
        'outstandingDefects': outstandingDefects,
        'returnReason': returnReason,
        'returnedAt': returnedAt?.toIso8601String(),
        'ownerRating': ownerRating,
        'punctualityRating': punctualityRating,
        'qualityRating': qualityRating,
        'budgetRating': budgetRating,
        'ownerReviewComment': ownerReviewComment,
        'isReviewVerifiedByPlatform': isReviewVerifiedByPlatform,
        'isPublishedToOwner': isPublishedToOwner,
      };

  factory DigitalHandoverPackage.fromJson(Map<String, dynamic> json) =>
      DigitalHandoverPackage(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        version: json['version'] as int,
        status: HandoverStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => HandoverStatus.published,
        ),
        submissionDate: DateTime.parse(json['submissionDate'] as String),
        publishedAt: json['publishedAt'] != null
            ? DateTime.parse(json['publishedAt'] as String)
            : null,
        acknowledgedAt: json['acknowledgedAt'] != null
            ? DateTime.parse(json['acknowledgedAt'] as String)
            : null,
        title: json['title'] as String,
        dossierSummary: json['dossierSummary'] as String,
        checklistItems: (json['checklistItems'] as List<dynamic>?)
                ?.map((i) =>
                    HandoverChecklistItem.fromJson(i as Map<String, dynamic>))
                .toList() ??
            const [],
        warrantyDocuments: (json['warrantyDocuments'] as List<dynamic>?)
                ?.map((d) =>
                    HandoverDocument.fromJson(d as Map<String, dynamic>))
                .toList() ??
            const [],
        asBuiltDrawings: (json['asBuiltDrawings'] as List<dynamic>?)
                ?.map((d) =>
                    HandoverDocument.fromJson(d as Map<String, dynamic>))
                .toList() ??
            const [],
        operationManuals: (json['operationManuals'] as List<dynamic>?)
                ?.map((d) =>
                    HandoverDocument.fromJson(d as Map<String, dynamic>))
                .toList() ??
            const [],
        outstandingDefects: (json['outstandingDefects'] as List<dynamic>?)
                ?.map((d) => d as String)
                .toList() ??
            const [],
        returnReason: json['returnReason'] as String?,
        returnedAt: json['returnedAt'] != null
            ? DateTime.parse(json['returnedAt'] as String)
            : null,
        ownerRating: (json['ownerRating'] as num?)?.toDouble(),
        punctualityRating: json['punctualityRating'] as int?,
        qualityRating: json['qualityRating'] as int?,
        budgetRating: json['budgetRating'] as int?,
        ownerReviewComment: json['ownerReviewComment'] as String?,
        isReviewVerifiedByPlatform:
            json['isReviewVerifiedByPlatform'] as bool? ?? false,
        isPublishedToOwner: json['isPublishedToOwner'] as bool? ?? true,
      );
}
