/// Domain entity representing an unlinked or new user ticket from Google OIDC
/// requiring mandatory Owner profile completion (OWN-SCR-003/004, BZ-CONTRACT-AUTH-001).
class OnboardingTicket {
  final String ticketId;
  final String email;
  final String? suggestedName;
  final DateTime? expiresAt;

  const OnboardingTicket({
    required this.ticketId,
    required this.email,
    this.suggestedName,
    this.expiresAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'ticketId': ticketId,
      'email': email,
      'suggestedName': suggestedName,
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }

  factory OnboardingTicket.fromJson(Map<String, dynamic> json) {
    return OnboardingTicket(
      ticketId: json['ticketId'] as String? ?? json['onboardingTicket'] as String? ?? '',
      email: json['email'] as String? ?? '',
      suggestedName: json['suggestedName'] as String?,
      expiresAt: json['expiresAt'] != null ? DateTime.tryParse(json['expiresAt'] as String) : null,
    );
  }
}
