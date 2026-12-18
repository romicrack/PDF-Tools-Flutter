abstract class PdfServiceException implements Exception {
  final String message;
  final String? details;
  final Object? cause;

  const PdfServiceException(this.message, {this.details, this.cause});

  @override
  String toString() => details == null ? message : '$message ($details)';
}

class PdfInvalidInputException extends PdfServiceException {
  const PdfInvalidInputException(super.message, {super.details, super.cause});
}

class PdfNotFoundException extends PdfServiceException {
  const PdfNotFoundException(super.message, {super.details, super.cause});
}

class PdfEncryptedException extends PdfServiceException {
  const PdfEncryptedException(super.message, {super.details, super.cause});
}

class PdfUnsupportedException extends PdfServiceException {
  const PdfUnsupportedException(super.message, {super.details, super.cause});
}

class PdfEngineException extends PdfServiceException {
  const PdfEngineException(super.message, {super.details, super.cause});
}
