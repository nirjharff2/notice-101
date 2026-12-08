/// Deterministic demo controls. No request ever fails randomly.
class DebugOptions {
  bool failNextLoad = false;
  bool failNextSave = false;
  bool emptyResponse = false;
  bool simulateOffline = false;

  bool consumeFailLoad() {
    final shouldFail = failNextLoad;
    failNextLoad = false;
    return shouldFail;
  }

  bool consumeFailSave() {
    final shouldFail = failNextSave;
    failNextSave = false;
    return shouldFail;
  }
}
