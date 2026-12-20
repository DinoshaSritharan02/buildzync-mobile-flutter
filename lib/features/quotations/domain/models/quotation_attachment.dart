/// Domain model for documents and files attached by contractors to a Quotation.
class QuotationAttachment {
  final String id;
  final String? fileAssetId;
  final String name;
  final String type; // 'pdf', 'image', 'spreadsheet', 'document'
  final String? mimeType;
  final int sizeBytes;
  final String? url;
  final DateTime? uploadedAt;

  const QuotationAttachment({
    required this.id,
    this.fileAssetId,
    required this.name,
    this.type = 'pdf',
    this.mimeType,
    this.sizeBytes = 0,
    this.url,
    this.uploadedAt,
  });

  bool get isPdf =>
      type.toLowerCase() == 'pdf' ||
      (mimeType?.toLowerCase().contains('pdf') ?? false) ||
      name.toLowerCase().endsWith('.pdf');

  bool get isImage =>
      type.toLowerCase() == 'image' ||
      type.toLowerCase() == 'png' ||
      type.toLowerCase() == 'jpg' ||
      type.toLowerCase() == 'jpeg' ||
      type.toLowerCase() == 'webp' ||
      (mimeType?.toLowerCase().startsWith('image/') ?? false) ||
      name.toLowerCase().endsWith('.png') ||
      name.toLowerCase().endsWith('.jpg') ||
      name.toLowerCase().endsWith('.jpeg') ||
      name.toLowerCase().endsWith('.webp');

  bool get isSpreadsheet =>
      type.toLowerCase() == 'spreadsheet' ||
      name.toLowerCase().endsWith('.xlsx') ||
      name.toLowerCase().endsWith('.xls') ||
      name.toLowerCase().endsWith('.csv');

  /// Resolves the R2/backend fileAssetId either directly or from a `/v1/files/{id}/download-url` path.
  String? get resolvedFileAssetId {
    final direct = fileAssetId?.trim();
    if (direct != null && direct.isNotEmpty) return direct;
    final rawUrl = url?.trim();
    if (rawUrl == null || rawUrl.isEmpty) return null;
    final match = RegExp(r'/v1/files/([^/?#]+)/download-url', caseSensitive: false)
        .firstMatch(rawUrl);
    final extracted = match?.group(1)?.trim();
    if (extracted != null && extracted.isNotEmpty) {
      return Uri.decodeComponent(extracted);
    }
    return null;
  }

  String get formattedSize {
    if (sizeBytes <= 0) return 'Size unavailable';
    if (sizeBytes >= 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(sizeBytes / 1024).round()} KB';
    }
  }

  static String _inferType(String? rawType, String? mimeType, String name) {
    final t = rawType?.trim().toLowerCase() ?? '';
    if (t == 'pdf' || t == 'image' || t == 'spreadsheet' || t == 'document') {
      return t;
    }
    final m = mimeType?.trim().toLowerCase() ?? '';
    final lower = name.toLowerCase();
    if (m.startsWith('image/') ||
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp')) {
      return 'image';
    }
    if (m.contains('sheet') ||
        m.contains('excel') ||
        m.contains('csv') ||
        lower.endsWith('.xlsx') ||
        lower.endsWith('.xls') ||
        lower.endsWith('.csv')) {
      return 'spreadsheet';
    }
    if (m.contains('pdf') || lower.endsWith('.pdf')) {
      return 'pdf';
    }
    return 'document';
  }

  factory QuotationAttachment.fromJson(Map<String, dynamic> json) {
    final name =
        json['name'] as String? ?? json['fileName'] as String? ?? 'attachment.pdf';
    final mimeType = json['mimeType'] as String?;
    final rawAssetId = (json['fileAssetId'] as String?)?.trim();
    return QuotationAttachment(
      id: json['id'] as String? ?? rawAssetId ?? '',
      fileAssetId: (rawAssetId != null && rawAssetId.isNotEmpty) ? rawAssetId : null,
      name: name,
      type: _inferType(json['type'] as String?, mimeType, name),
      mimeType: mimeType,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      url: json['url'] as String?,
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (fileAssetId != null) 'fileAssetId': fileAssetId,
      'name': name,
      'type': type,
      if (mimeType != null) 'mimeType': mimeType,
      'sizeBytes': sizeBytes,
      'url': url,
      'uploadedAt': uploadedAt?.toIso8601String(),
    };
  }
}
