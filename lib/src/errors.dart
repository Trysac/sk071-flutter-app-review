/// Returns [text] cut to at most 100 characters, so messages never echo large inputs.
String clip(String text) => text.length <= 100 ? text : '${text.substring(0, 100)}...';

/// Base error of the library; [code] is a stable machine-readable identifier.
class FlutterReviewError extends ArgumentError {
  /// Creates an error with a human [message] and a stable [code].
  FlutterReviewError(String super.message, this.code);

  /// Stable machine-readable error code.
  final String code;
}

/// Thrown for invalid command line usage or an invalid path.
class UsageError extends FlutterReviewError {
  /// Creates a usage error with a human [message].
  UsageError(String message) : super(message, 'usage');
}

/// Thrown when an input exceeds a documented size limit.
class LimitError extends FlutterReviewError {
  /// Creates a limit error with a human [message].
  LimitError(String message) : super(message, 'limit_exceeded');
}
