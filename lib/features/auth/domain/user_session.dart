/// Domain entity representing an active BuildZync authenticated session
/// based on API Contract v2.4 (AuthSession).
class UserSession {
  final String userId;
  final String email;
  final String fullName;
  final String? phoneNumber;
  final String? district;
  final String preferredLanguage;
  final String accessToken;
  final String? refreshToken;
  final DateTime expiresAt;
  final String userCategory;

  const UserSession({
    required this.userId,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    this.district,
    this.preferredLanguage = 'en',
    required this.accessToken,
    this.refreshToken,
    required this.expiresAt,
    this.userCategory = 'OWNER',
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  UserSession copyWith({
    String? userId,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? district,
    String? preferredLanguage,
    String? accessToken,
    String? refreshToken,
    DateTime? expiresAt,
    String? userCategory,
  }) {
    return UserSession(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      district: district ?? this.district,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      expiresAt: expiresAt ?? this.expiresAt,
      userCategory: userCategory ?? this.userCategory,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'district': district,
      'preferredLanguage': preferredLanguage,
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'expiresAt': expiresAt.toIso8601String(),
      'userCategory': userCategory,
    };
  }

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      userId: json['userId'] as String? ?? json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['fullName'] as String? ?? json['name'] as String? ?? 'BuildZync Owner',
      phoneNumber: json['phoneNumber'] as String? ?? json['phone'] as String?,
      district: json['district'] as String?,
      preferredLanguage: json['preferredLanguage'] as String? ?? json['preferredLocale'] as String? ?? 'en',
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String?,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'] as String) ?? DateTime.now().add(const Duration(hours: 8))
          : DateTime.now().add(const Duration(hours: 8)),
      userCategory: json['userCategory'] as String? ?? 'OWNER',
    );
  }
}
