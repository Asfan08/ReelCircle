import 'dart:convert';

/// The kind of change waiting to be sent to the server.
enum OpType { create, update, delete }

/// One queued change made while offline (or not yet pushed).
/// Stored in the `pending_ops` table and replayed in order by the SyncService.
class PendingOperation {
  const PendingOperation({
    this.id,
    required this.entity,
    required this.entityId,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
  });

  final int? id;

  /// API resource name: 'titles' or 'parties'.
  final String entity;
  final String entityId;
  final OpType type;

  /// JSON body to send (empty map for deletes, apart from updatedAt).
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;

  factory PendingOperation.fromMap(Map<String, Object?> map) => PendingOperation(
        id: map['id'] as int,
        entity: map['entity'] as String,
        entityId: map['entity_id'] as String,
        type: OpType.values.byName(map['op'] as String),
        payload: Map<String, dynamic>.from(jsonDecode(map['payload'] as String) as Map),
        createdAt: DateTime.parse(map['created_at'] as String),
        attempts: map['attempts'] as int,
        lastError: map['last_error'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'entity': entity,
        'entity_id': entityId,
        'op': type.name,
        'payload': jsonEncode(payload),
        'created_at': createdAt.toUtc().toIso8601String(),
        'attempts': attempts,
        'last_error': lastError,
      };
}
