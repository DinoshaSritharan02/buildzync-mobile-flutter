import 'package:dio/dio.dart';
import '../errors/exceptions.dart';
import '../errors/problem_details.dart';

/// Interceptor that inspects HTTP error responses and maps RFC 7807 ProblemDetails
/// or standard network errors into typed BuildZync exceptions.
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    BuildZyncException exception;

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        exception = const NetworkException('Connection timed out. Please check your internet connectivity.');
        break;

      case DioExceptionType.badResponse:
        final response = err.response;
        if (response != null && response.data != null) {
          final statusCode = response.statusCode ?? 500;
          ProblemDetails problemDetails;

          if (response.data is Map<String, dynamic>) {
            problemDetails = ProblemDetails.fromJson(
              response.data as Map<String, dynamic>,
              fallbackStatusCode: statusCode,
            );
          } else {
            problemDetails = ProblemDetails.clientError(
              title: response.statusMessage ?? 'HTTP Error $statusCode',
              detail: 'The service could not complete your request. Please try again.',
              status: statusCode,
            );
          }

          if (statusCode == 401) {
            exception = UnauthorizedException(problemDetails.detail ?? problemDetails.title);
          } else if (statusCode == 403) {
            exception = ForbiddenException(problemDetails.detail ?? problemDetails.title);
          } else if (statusCode == 404) {
            exception = NotFoundException(problemDetails.detail ?? problemDetails.title);
          } else if (statusCode == 409) {
            exception = ConflictException(problemDetails.detail ?? problemDetails.title);
          } else {
            exception = ApiException(problemDetails);
          }
        } else {
          exception = ApiException(
            ProblemDetails.clientError(
              title: 'HTTP Error',
              detail: 'Received empty response with status ${err.response?.statusCode}',
              status: err.response?.statusCode ?? 500,
            ),
          );
        }
        break;

      case DioExceptionType.cancel:
        exception = const NetworkException('Request was cancelled.');
        break;

      case DioExceptionType.unknown:
      default:
        exception = const NetworkException(
          'We could not connect to BuildZync. Check your connection and try again.',
        );
        break;
    }

    handler.next(
      err.copyWith(
        error: exception,
      ),
    );
  }
}
