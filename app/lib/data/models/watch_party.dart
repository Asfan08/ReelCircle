import 'dart:convert';

import '../../core/enums.dart';

/// A planned movie night: when, where, who is coming and what will be watched.
class WatchParty {
  const WatchParty({
    required this.id,
    required this.name,
    required this.partyDate,
    required this.location,
    this.notes = '',
    this.guests = const [],
    this.titleIds = const [],
    this.status = PartyStatus.upcoming,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final DateTime partyDate;
  final String location;
  final String notes;
  final List<String> guests;

  /// IDs of [MediaTitle]s in the line-up.
  final List<String> titleIds;
  final PartyStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isUpcoming => status == PartyStatus.upcoming && partyDate.isAfter(DateTime.now());

  WatchParty copyWith({
    String? name,
    DateTime? partyDate,
    String? location,
    String? notes,
    List<String>? guests,
    List<String>? titleIds,
    PartyStatus? status,
    DateTime? updatedAt,
  }) {
    return WatchParty(
      id: id,
      name: name ?? this.name,
      partyDate: partyDate ?? this.partyDate,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      guests: guests ?? this.guests,
      titleIds: titleIds ?? this.titleIds,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ---- REST API ----

  factory WatchParty.fromJson(Map<String, dynamic> json) => WatchParty(
        id: json['id'] as String,
        name: json['name'] as String,
        partyDate: DateTime.parse(json['partyDate'] as String).toLocal(),
        location: json['location'] as String,
        notes: json['notes'] as String? ?? '',
        guests: List<String>.from(json['guests'] as List? ?? const []),
        titleIds: List<String>.from(json['titleIds'] as List? ?? const []),
        status: PartyStatus.fromName(json['status'] as String? ?? 'upcoming'),
        createdAt: DateTime.parse(json['createdAt'] as String? ?? json['updatedAt'] as String).toLocal(),
        updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'partyDate': partyDate.toUtc().toIso8601String(),
        'location': location,
        'notes': notes,
        'guests': guests,
        'titleIds': titleIds,
        'status': status.name,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  // ---- SQLite (lists stored as JSON text) ----

  factory WatchParty.fromMap(Map<String, Object?> map) => WatchParty(
        id: map['id'] as String,
        name: map['name'] as String,
        partyDate: DateTime.parse(map['party_date'] as String).toLocal(),
        location: map['location'] as String,
        notes: map['notes'] as String,
        guests: List<String>.from(jsonDecode(map['guests'] as String) as List),
        titleIds: List<String>.from(jsonDecode(map['title_ids'] as String) as List),
        status: PartyStatus.fromName(map['status'] as String),
        createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
        updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'party_date': partyDate.toUtc().toIso8601String(),
        'location': location,
        'notes': notes,
        'guests': jsonEncode(guests),
        'title_ids': jsonEncode(titleIds),
        'status': status.name,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}
