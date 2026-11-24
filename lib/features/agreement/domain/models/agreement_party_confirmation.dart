/// Domain model for an individual party's agreement confirmation record.
/// Enforces separate Project Owner and Contractor confirmation tracking.
/// Invariant: Confirmation is bound to an exact agreement revision.
class AgreementPartyConfirmation {
  final String partyRole; // 'Project Owner' or 'Contractor'
  final String partyName; // e.g. 'You (Owner)' or 'PrimeBuild Construction Ltd'
  final bool isConfirmed;
  final DateTime? confirmedAt;
  final int? confirmedRevision;
  final String? signatureHash;
  final String? notes;

  const AgreementPartyConfirmation({
    required this.partyRole,
    required this.partyName,
    this.isConfirmed = false,
    this.confirmedAt,
    this.confirmedRevision,
    this.signatureHash,
    this.notes,
  });

  /// Factory for an initial unconfirmed party state.
  factory AgreementPartyConfirmation.unconfirmed({
    required String partyRole,
    required String partyName,
  }) =>
      AgreementPartyConfirmation(
        partyRole: partyRole,
        partyName: partyName,
        isConfirmed: false,
      );

  /// Factory for a confirmed party state bound to an exact revision.
  factory AgreementPartyConfirmation.confirmed({
    required String partyRole,
    required String partyName,
    required int revision,
    DateTime? confirmedAt,
    String? signatureHash,
    String? notes,
  }) =>
      AgreementPartyConfirmation(
        partyRole: partyRole,
        partyName: partyName,
        isConfirmed: true,
        confirmedRevision: revision,
        confirmedAt: confirmedAt ?? DateTime.now(),
        signatureHash: signatureHash,
        notes: notes,
      );

  AgreementPartyConfirmation copyWith({
    String? partyRole,
    String? partyName,
    bool? isConfirmed,
    DateTime? confirmedAt,
    int? confirmedRevision,
    String? signatureHash,
    String? notes,
  }) =>
      AgreementPartyConfirmation(
        partyRole: partyRole ?? this.partyRole,
        partyName: partyName ?? this.partyName,
        isConfirmed: isConfirmed ?? this.isConfirmed,
        confirmedAt: confirmedAt ?? this.confirmedAt,
        confirmedRevision: confirmedRevision ?? this.confirmedRevision,
        signatureHash: signatureHash ?? this.signatureHash,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toJson() => {
        'partyRole': partyRole,
        'partyName': partyName,
        'isConfirmed': isConfirmed,
        'confirmedAt': confirmedAt?.toIso8601String(),
        'confirmedRevision': confirmedRevision,
        'signatureHash': signatureHash,
        'notes': notes,
      };

  factory AgreementPartyConfirmation.fromJson(Map<String, dynamic> json) =>
      AgreementPartyConfirmation(
        partyRole: json['partyRole'] as String,
        partyName: json['partyName'] as String,
        isConfirmed: json['isConfirmed'] as bool? ?? false,
        confirmedAt: json['confirmedAt'] != null
            ? DateTime.parse(json['confirmedAt'] as String)
            : null,
        confirmedRevision: json['confirmedRevision'] as int?,
        signatureHash: json['signatureHash'] as String?,
        notes: json['notes'] as String?,
      );
}
