/// Domain model for an authorized agreement document or contractor compliance record.
/// Part of M3-05 (OWN-SCR-017 / Step 2 Docs & Step 3 Contract).
class AgreementDocument {
  final String id;
  final String title;
  final String documentType;
  final String fileName;
  final String fileSize;
  final String? downloadUrl;
  final bool isVerified;
  final String? verificationAuthority;
  final String? hash;

  const AgreementDocument({
    required this.id,
    required this.title,
    required this.documentType,
    required this.fileName,
    required this.fileSize,
    this.downloadUrl,
    this.isVerified = true,
    this.verificationAuthority,
    this.hash,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'documentType': documentType,
        'fileName': fileName,
        'fileSize': fileSize,
        'downloadUrl': downloadUrl,
        'isVerified': isVerified,
        'verificationAuthority': verificationAuthority,
        'hash': hash,
      };

  factory AgreementDocument.fromJson(Map<String, dynamic> json) =>
      AgreementDocument(
        id: json['id'] as String,
        title: json['title'] as String,
        documentType: json['documentType'] as String,
        fileName: json['fileName'] as String,
        fileSize: json['fileSize'] as String,
        downloadUrl: json['downloadUrl'] as String?,
        isVerified: json['isVerified'] as bool? ?? true,
        verificationAuthority: json['verificationAuthority'] as String?,
        hash: json['hash'] as String?,
      );
}
