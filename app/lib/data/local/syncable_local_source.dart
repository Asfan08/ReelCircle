/// What the SyncService needs from a local data source to apply server changes.
abstract class SyncableLocalSource {
  /// Save a record received from the server (insert or replace).
  Future<void> applyRemote(Map<String, dynamic> json);

  /// Remove a record that was deleted on the server.
  Future<void> removeLocal(String id);
}
