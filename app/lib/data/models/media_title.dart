import '../../core/enums.dart';

/// A movie, series, anime or documentary on the user's watchlist.
/// (Named MediaTitle to avoid clashing with Flutter's own `Title` widget.)
class MediaTitle {
  const MediaTitle({
    required this.id,
    required this.name,
    required this.type,
    required this.genre,
    required this.mood,
    required this.durationMin,
    this.totalEpisodes = 1,
    this.watchedEpisodes = 0,
    this.status = TitleStatus.planned,
    this.rating = 0,
    this.review = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final TitleType type;
  final String genre;
  final Mood mood;

  /// Minutes for a movie, or minutes per episode for series/anime.
  final int durationMin;
  final int totalEpisodes;
  final int watchedEpisodes;
  final TitleStatus status;

  /// 0 = not rated, 1-5 stars.
  final int rating;
  final String review;
  final DateTime createdAt;

  /// Time of the latest local or server edit. Used for conflict detection.
  final DateTime updatedAt;

  double get progress => totalEpisodes == 0 ? 0 : watchedEpisodes / totalEpisodes;
  int get minutesWatched => watchedEpisodes * durationMin;
  int get minutesRemaining => (totalEpisodes - watchedEpisodes) * durationMin;
  bool get isActive => status == TitleStatus.planned || status == TitleStatus.watching;

  MediaTitle copyWith({
    String? name,
    TitleType? type,
    String? genre,
    Mood? mood,
    int? durationMin,
    int? totalEpisodes,
    int? watchedEpisodes,
    TitleStatus? status,
    int? rating,
    String? review,
    DateTime? updatedAt,
  }) {
    return MediaTitle(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      genre: genre ?? this.genre,
      mood: mood ?? this.mood,
      durationMin: durationMin ?? this.durationMin,
      totalEpisodes: totalEpisodes ?? this.totalEpisodes,
      watchedEpisodes: watchedEpisodes ?? this.watchedEpisodes,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ---- REST API (camelCase JSON) ----

  factory MediaTitle.fromJson(Map<String, dynamic> json) => MediaTitle(
        id: json['id'] as String,
        name: json['name'] as String,
        type: TitleType.fromName(json['type'] as String),
        genre: json['genre'] as String,
        mood: Mood.fromName(json['mood'] as String),
        durationMin: (json['durationMin'] as num).toInt(),
        totalEpisodes: (json['totalEpisodes'] as num? ?? 1).toInt(),
        watchedEpisodes: (json['watchedEpisodes'] as num? ?? 0).toInt(),
        status: TitleStatus.fromName(json['status'] as String? ?? 'planned'),
        rating: (json['rating'] as num? ?? 0).toInt(),
        review: json['review'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String? ?? json['updatedAt'] as String).toLocal(),
        updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'genre': genre,
        'mood': mood.name,
        'durationMin': durationMin,
        'totalEpisodes': totalEpisodes,
        'watchedEpisodes': watchedEpisodes,
        'status': status.name,
        'rating': rating,
        'review': review,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  // ---- SQLite (snake_case columns) ----

  factory MediaTitle.fromMap(Map<String, Object?> map) => MediaTitle(
        id: map['id'] as String,
        name: map['name'] as String,
        type: TitleType.fromName(map['type'] as String),
        genre: map['genre'] as String,
        mood: Mood.fromName(map['mood'] as String),
        durationMin: map['duration_min'] as int,
        totalEpisodes: map['total_episodes'] as int,
        watchedEpisodes: map['watched_episodes'] as int,
        status: TitleStatus.fromName(map['status'] as String),
        rating: map['rating'] as int,
        review: map['review'] as String,
        createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
        updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'type': type.name,
        'genre': genre,
        'mood': mood.name,
        'duration_min': durationMin,
        'total_episodes': totalEpisodes,
        'watched_episodes': watchedEpisodes,
        'status': status.name,
        'rating': rating,
        'review': review,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}
