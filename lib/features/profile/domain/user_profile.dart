/// Domain entity representing Owner user profile details (OWN-SCR-033, /v1/me).
class UserProfile {
  final String userId;
  final String email;
  final String name;
  final String? phone;
  final String? district;
  final String preferredLocale;
  final String? avatarUrl;

  const UserProfile({
    required this.userId,
    required this.email,
    required this.name,
    this.phone,
    this.district,
    this.preferredLocale = 'en',
    this.avatarUrl,
  });

  UserProfile copyWith({
    String? userId,
    String? email,
    String? name,
    String? phone,
    String? district,
    String? preferredLocale,
    String? avatarUrl,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      district: district ?? this.district,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'email': email,
      'name': name,
      'phone': phone,
      'district': district,
      'preferredLocale': preferredLocale,
      'avatarUrl': avatarUrl,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['userId'] as String? ?? json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? json['fullName'] as String? ?? 'BuildZync Owner',
      phone: json['phone'] as String? ?? json['phoneNumber'] as String?,
      district: json['district'] as String?,
      preferredLocale: json['preferredLocale'] as String? ?? json['preferredLanguage'] as String? ?? 'en',
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}
