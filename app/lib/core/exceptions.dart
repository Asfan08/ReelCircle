/// Typed errors thrown by the API client so callers can react to each case.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => statusCode == null ? message : '$message (HTTP $statusCode)';
}

/// No connection, DNS failure or timeout: the app should treat itself as offline.
class NetworkException extends ApiException {
  NetworkException([super.message = 'No connection to the server']);
}

/// HTTP 400: the server rejected the data.
class ValidationException extends ApiException {
  ValidationException(super.message, this.details) : super(statusCode: 400);
  final List<dynamic> details;
}

/// HTTP 404.
class NotFoundException extends ApiException {
  NotFoundException(super.message) : super(statusCode: 404);
}

/// HTTP 409: a newer copy exists on the server. [serverCopy] holds it when provided.
class ConflictException extends ApiException {
  ConflictException(super.message, this.serverCopy) : super(statusCode: 409);
  final Map<String, dynamic>? serverCopy;
}
