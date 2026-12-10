import 'package:dio/dio.dart';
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

/// Unwraps a [DioException] (where [ErrorInterceptor] may have attached a
/// typed [BuildZyncException] on `error`) into a clean exception object.
Object unwrapBuildZyncError(Object error) {
  if (error is BuildZyncException) {
    return error;
  }
  if (error is DioException) {
    final inner = error.error;
    if (inner is BuildZyncException) {
      return inner;
    }
    final statusCode = error.response?.statusCode;
    if (statusCode == 401) {
      return const UnauthorizedException();
    }
    if (statusCode == 403) {
      return const ForbiddenException();
    }
    if (statusCode == 404) {
      return const NotFoundException();
    }
    if (statusCode == 409) {
      return const ConflictException();
    }
    return const NetworkException(
      'We could not connect to BuildZync. Check your connection and try again.',
    );
  }
  return error;
}

/// Formats any caught error into a user-friendly string without raw Dart/Dio noise.
String formatBuildZyncErrorMessage(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  final unwrapped = unwrapBuildZyncError(error);
  if (unwrapped is BuildZyncException) {
    final text = unwrapped.message.trim();
    return text.isEmpty ? fallback : text;
  }
  // Unknown exception strings can include implementation details, request
  // metadata, or stack-related text. Keep those out of the user interface.
  return fallback;
}
