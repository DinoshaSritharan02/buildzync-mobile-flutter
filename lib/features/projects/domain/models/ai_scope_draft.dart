import 'package:flutter/foundation.dart';

/// AI-Generated Construction Scope Draft (AI 02: Trilingual Scope Writer).
/// Structured breakdown of construction requirements generated from typed prompt or voice dictation.
@immutable
class AiScopeDraft {
  final String generatedScope;
  final String detectedLanguage; // 'en', 'ta', 'si'
  final List<String> keyItems;
  final String summary;
  final DateTime generatedAt;

  const AiScopeDraft({
    required this.generatedScope,
    required this.detectedLanguage,
    this.keyItems = const [],
    required this.summary,
    required this.generatedAt,
  });

  Map<String, dynamic> toJson() => {
        'generatedScope': generatedScope,
        'detectedLanguage': detectedLanguage,
        'keyItems': keyItems,
        'summary': summary,
        'generatedAt': generatedAt.toIso8601String(),
      };

  factory AiScopeDraft.fromJson(Map<String, dynamic> json) => AiScopeDraft(
        generatedScope: json['generatedScope'] as String? ?? '',
        detectedLanguage: json['detectedLanguage'] as String? ?? 'en',
        keyItems: (json['keyItems'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        summary: json['summary'] as String? ?? '',
        generatedAt: DateTime.tryParse(json['generatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
