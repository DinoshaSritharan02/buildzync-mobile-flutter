import 'problem_details.dart';

/// Base Exception class for BuildZync Mobile
sealed class BuildZyncException implements Exception {
  final String message;
  const BuildZyncException(this.message);

  @override
  String toString() => message;
}

/// Server API exception carrying RFC 7807 ProblemDetails
class ApiException extends BuildZyncException {
  final ProblemDetails problemDetails;
  final int statusCode;

  ApiException(this.problemDetails)
      : statusCode = problemDetails.status,
        super(problemDetails.detail ?? problemDetails.title);

  @override
  String toString() => 'ApiException(${problemDetails.status}): ${problemDetails.title} - ${problemDetails.detail ?? ""}';
}

/// Network connectivity exception
class NetworkException extends BuildZyncException {
  const NetworkException([super.message = 'Unable to connect to the server. Please check your internet connection.']);
}

/// Unauthorized / Session expired exception (401)
class UnauthorizedException extends BuildZyncException {
  const UnauthorizedException([super.message = 'Your session has expired. Please sign in again.']);
}

/// Forbidden action / Tenant boundary violation (403)
class ForbiddenException extends BuildZyncException {
  const ForbiddenException([super.message = 'You do not have permission to perform this action.']);
}

/// Resource not found (404)
class NotFoundException extends BuildZyncException {
  const NotFoundException([super.message = 'The requested resource was not found.']);
}

/// Conflict / Concurrency / Stale version exception (409)
class ConflictException extends BuildZyncException {
  const ConflictException([super.message = 'This record was modified by another user. Please refresh and try again.']);
}
