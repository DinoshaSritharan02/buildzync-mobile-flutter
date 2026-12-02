/// RFC 7807 compliant Problem Details model for API error responses.
class ProblemDetails {
  final String? type;
  final String? code;
  final String title;
  final int status;
  final String? detail;
  final String? instance;
  final String? errorCode;
  final String? traceId;
  final Map<String, List<String>> errors;

  const ProblemDetails({
    this.type,
    this.code,
    required this.title,
    required this.status,
    this.detail,
    this.instance,
    this.errorCode,
    this.traceId,
    this.errors = const {},
  });

  bool get isSessionLimitReached {
    if (errorCode == 'SESSION_ACTIVE_FAMILY_LIMIT_REACHED') {
      return true;
    }
    final combined = '$title ${detail ?? ''}'.toLowerCase();
    return combined.contains('active family limit reached') ||
        combined.contains('session limit exceeded');
  }

  factory ProblemDetails.fromJson(Map<String, dynamic> json, {int? fallbackStatusCode}) {
    final rawErrors = json['errors'];
    final Map<String, List<String>> parsedErrors = {};

    if (rawErrors is Map<String, dynamic>) {
      rawErrors.forEach((key, val) {
        if (val is List) {
          parsedErrors[key] = val.map((e) => e.toString()).toList();
        } else if (val != null) {
          parsedErrors[key] = [val.toString()];
        }
      });
    }

    return ProblemDetails(
      type: json['type'] as String?,
      code: json['code'] as String?,
      title: json['title'] as String? ?? 'An error occurred',
      status: (json['status'] as num?)?.toInt() ?? fallbackStatusCode ?? 500,
      detail: json['detail'] as String?,
      instance: json['instance'] as String?,
      errorCode: json['errorCode'] as String? ?? json['code'] as String?,
      traceId: json['traceId'] as String? ?? json['trace_id'] as String?,
      errors: parsedErrors,
    );
  }

  factory ProblemDetails.clientError({
    required String title,
    required String detail,
    int status = 400,
  }) {
    return ProblemDetails(
      title: title,
      status: status,
      detail: detail,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (type != null) 'type': type,
      if (code != null) 'code': code,
      'title': title,
      'status': status,
      if (detail != null) 'detail': detail,
      if (instance != null) 'instance': instance,
      if (traceId != null) 'traceId': traceId,
      if (errors.isNotEmpty) 'errors': errors,
    };
  }

  @override
  String toString() {
    return 'ProblemDetails(status: $status, title: "$title", detail: "$detail", traceId: "$traceId")';
  }
}
