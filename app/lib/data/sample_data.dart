import 'package:uuid/uuid.dart';

import '../core/enums.dart';
import 'models/media_title.dart';
import 'models/watch_party.dart';

/// Demo records the user can load from the Sync & Settings screen,
/// handy for the demonstration video and for testing.
class SampleData {
  SampleData._();

  static List<MediaTitle> titles() {
    const uuid = Uuid();
    final now = DateTime.now();
    MediaTitle t(String name, TitleType type, String genre, Mood mood, int minutes,
            {int episodes = 1, int watched = 0, TitleStatus status = TitleStatus.planned, int rating = 0, String review = ''}) =>
        MediaTitle(
          id: uuid.v4(),
          name: name,
          type: type,
          genre: genre,
          mood: mood,
          durationMin: minutes,
          totalEpisodes: episodes,
          watchedEpisodes: watched,
          status: status,
          rating: rating,
          review: review,
          createdAt: now,
          updatedAt: now,
        );

    return [
      t('Interstellar', TitleType.movie, 'Sci-Fi', Mood.mindblowing, 169),
      t('Paddington 2', TitleType.movie, 'Family', Mood.funny, 104,
          watched: 1, status: TitleStatus.completed, rating: 5, review: 'Pure joy from start to finish.'),
      t('Stranger Things', TitleType.series, 'Sci-Fi', Mood.thrilling, 50, episodes: 34, watched: 12, status: TitleStatus.watching),
      t('Frieren: Beyond Journey\'s End', TitleType.anime, 'Fantasy', Mood.emotional, 24, episodes: 28, watched: 9, status: TitleStatus.watching),
      t('Our Planet', TitleType.documentary, 'Nature', Mood.chill, 50, episodes: 8),
      t('A Quiet Place', TitleType.movie, 'Horror', Mood.scary, 90),
      t('Brooklyn Nine-Nine', TitleType.series, 'Comedy', Mood.funny, 22, episodes: 153, watched: 40, status: TitleStatus.watching, rating: 4),
      t('Inception', TitleType.movie, 'Sci-Fi', Mood.mindblowing, 148,
          watched: 1, status: TitleStatus.completed, rating: 4),
    ];
  }

  static WatchParty party(List<MediaTitle> titles) {
    final now = DateTime.now();
    final date = now.add(const Duration(days: 3));
    return WatchParty(
      id: const Uuid().v4(),
      name: 'Sci-Fi Saturday',
      partyDate: DateTime(date.year, date.month, date.day, 19, 30),
      location: 'Living room',
      notes: 'Popcorn and kottu. Phones on silent!',
      guests: const ['Nimal', 'Sara', 'Kavindu'],
      titleIds: titles.where((t) => t.genre == 'Sci-Fi' && t.type == TitleType.movie).map((t) => t.id).toList(),
      createdAt: now,
      updatedAt: now,
    );
  }
}
