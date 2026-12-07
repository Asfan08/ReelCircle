import 'api_client.dart';

/// Result of a delta-sync request: changed records plus the cursor for next time.
class DeltaResult {
  DeltaResult(this.items, this.serverTime);
  final List<Map<String, dynamic>> items;
  final String serverTime;
}

/// The CRUD endpoints of one REST resource, e.g. /api/titles or /api/parties.
///
///   GET    `/api/<resource>?since=...`   -> changes since the cursor (incl. deletions)
///   POST   `/api/<resource>`             -> create
///   PUT    `/api/<resource>/:id`         -> update
///   DELETE `/api/<resource>/:id`         -> delete
class ResourceApi {
  ResourceApi(this._client, this.resource);

  final ApiClient _client;
  final String resource;

  Future<DeltaResult> fetchChanges({String? since}) async {
    final body = await _client.get(
      '/$resource',
      query: {'since': since ?? '1970-01-01T00:00:00.000Z'},
    ) as Map<String, dynamic>;
    final items = (body['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return DeltaResult(items, body['serverTime'] as String);
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(await _client.post('/$resource', data) as Map);

  Future<Map<String, dynamic>> update(String id, Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(await _client.put('/$resource/$id', data) as Map);

  Future<void> delete(String id, {String? updatedAt}) =>
      _client.delete('/$resource/$id', body: updatedAt == null ? null : {'updatedAt': updatedAt});
}
