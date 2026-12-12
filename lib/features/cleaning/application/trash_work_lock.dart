/// Shared by live execution and read-only recovery. An OS dialog resume must
/// never recover a still-live executor's journal underneath its result write.
final class TrashWorkLock {
  Object? _owner;
  bool get busy => _owner != null;
  Object? acquire() {
    if (_owner != null) return null;
    return _owner = Object();
  }

  void release(Object owner) {
    if (identical(_owner, owner)) _owner = null;
  }
}
