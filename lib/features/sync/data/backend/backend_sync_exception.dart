/// Erreur de transport ou de protocole, convertie en Failure au repository.
class BackendSyncException implements Exception {
  const BackendSyncException(
    this.message, {
    this.retryable = true,
    this.canPull = false,
  });
  final String message;
  final bool retryable;
  final bool canPull;
}
