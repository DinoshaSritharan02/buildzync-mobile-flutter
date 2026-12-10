/// Domain model for documents and files attached by contractors to a Quotation.
class QuotationAttachment {
  final String id;
  final String name;
  final String type; // 'pdf', 'image', 'spreadsheet'
  final int sizeBytes;
  final String? url;
  final DateTime? uploadedAt;

  const QuotationAttachment({
    required this.id,
    required this.name,
    this.type = 'pdf',
    this.sizeBytes = 0,
    this.url,
    this.uploadedAt,
  });

  bool get isPdf => type.toLowerCase() == 'pdf';
  bool get isImage => type.toLowerCase() == 'image' || type.toLowerCase() == 'png' || type.toLowerCase() == 'jpg';

  String get formattedSize {
    if (sizeBytes <= 0) return 'Size unavailable';
    if (sizeBytes >= 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(sizeBytes / 1024).round()} KB';
    }
  }

  factory QuotationAttachment.fromJson(Map<String, dynamic> json) {
    return QuotationAttachment(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? json['fileName'] as String? ?? 'attachment.pdf',
      type: json['type'] as String? ?? 'pdf',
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
      'name': name,
      'type': type,
      'sizeBytes': sizeBytes,
      'url': url,
      'uploadedAt': uploadedAt?.toIso8601String(),
    };
  }
}
