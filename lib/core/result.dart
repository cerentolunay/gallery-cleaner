sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

final class Failed<T> extends Result<T> {
  const Failed(this.failure);

  final Failure failure;
}

enum Failure {
  galleryUnavailable,
  invalidCursor,
  cancelled,
  busy,
  emptySelection,
  storageUnavailable,
  invalidSessionState,
  staleRevision,
  eventConflict,
  favoriteProtected,
  trashUnavailable,
}
