/// Erreur de transport ou de protocole, convertie en Failure au repository.
class BackendSyncException implements Exception {
  const BackendSyncException(this.message, {this.retryable = true});
  final String message;
  final bool retryable;
}
