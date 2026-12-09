/// A small success-or-failure type, so use cases return errors as values
/// instead of throwing across layers.
sealed class Result<T> {
  const Result();

  R fold<R>(R Function(T value) ok, R Function(Failure failure) err) =>
      switch (this) {
        Ok<T>(:final value) => ok(value),
        Err<T>(:final failure) => err(failure),
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

/// Why something failed. [kind] is stable (the UI maps it to a localised
/// message); [detail] is for logs only.
class Failure {
  const Failure(this.kind, [this.detail]);
  final FailureKind kind;
  final Object? detail;

  @override
  String toString() => 'Failure($kind, $detail)';
}

enum FailureKind { modelLoad, inference, imageDecode, storage, cancelled }
