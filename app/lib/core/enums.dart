import 'package:flutter/material.dart';

/// Kind of media. For series/anime, duration is per episode.
enum TitleType {
  movie('Movie', Icons.movie_outlined),
  series('Series', Icons.tv_outlined),
  anime('Anime', Icons.animation_outlined),
  documentary('Documentary', Icons.video_library_outlined);

  const TitleType(this.label, this.icon);
  final String label;
  final IconData icon;

  bool get isEpisodic => this == TitleType.series || this == TitleType.anime;

  static TitleType fromName(String value) =>
      TitleType.values.firstWhere((e) => e.name == value, orElse: () => TitleType.movie);
}

/// The mood a title puts you in. Drives the Mood Roulette and colour coding.
enum Mood {
  chill('Chill', '😌', Color(0xFF4FC3F7)),
  funny('Funny', '😂', Color(0xFFFFB300)),
  thrilling('Thrilling', '😱', Color(0xFFE53935)),
  emotional('Emotional', '🥹', Color(0xFFAB47BC)),
  mindblowing('Mind-blowing', '🤯', Color(0xFF26A69A)),
  scary('Scary', '👻', Color(0xFF5C6BC0));

  const Mood(this.label, this.emoji, this.color);
  final String label;
  final String emoji;
  final Color color;

  static Mood fromName(String value) =>
      Mood.values.firstWhere((e) => e.name == value, orElse: () => Mood.chill);
}

enum TitleStatus {
  planned('Planned', Icons.bookmark_border, Color(0xFF78909C)),
  watching('Watching', Icons.play_circle_outline, Color(0xFF1E88E5)),
  completed('Completed', Icons.check_circle_outline, Color(0xFF43A047)),
  dropped('Dropped', Icons.cancel_outlined, Color(0xFFE53935));

  const TitleStatus(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  static TitleStatus fromName(String value) =>
      TitleStatus.values.firstWhere((e) => e.name == value, orElse: () => TitleStatus.planned);
}

enum PartyStatus {
  upcoming('Upcoming', Icons.event_outlined, Color(0xFF7E57C2)),
  done('Done', Icons.celebration_outlined, Color(0xFF43A047)),
  cancelled('Cancelled', Icons.event_busy_outlined, Color(0xFF9E9E9E));

  const PartyStatus(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  static PartyStatus fromName(String value) =>
      PartyStatus.values.firstWhere((e) => e.name == value, orElse: () => PartyStatus.upcoming);
}
