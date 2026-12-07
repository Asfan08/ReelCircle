import 'package:flutter_test/flutter_test.dart';
import 'package:reelcircle/core/enums.dart';
import 'package:reelcircle/core/validators.dart';
import 'package:reelcircle/data/models/media_title.dart';
import 'package:reelcircle/data/models/pending_operation.dart';
import 'package:reelcircle/data/models/watch_party.dart';

// Unit tests for models (JSON / SQLite mapping) and form validation.
// Run with: flutter test
void main() {
  final now = DateTime.utc(2026, 12, 10, 18, 30);
  final title = MediaTitle(
    id: '3f8f1c3e-8c2a-4a7a-9a55-0f1e2d3c4b5a',
    name: 'Stranger Things',
    type: TitleType.series,
    genre: 'Sci-Fi',
    mood: Mood.thrilling,
    durationMin: 50,
    totalEpisodes: 34,
    watchedEpisodes: 12,
    status: TitleStatus.watching,
    rating: 4,
    createdAt: now,
    updatedAt: now,
  );

  group('MediaTitle', () {
    test('survives a JSON round trip (API format)', () {
      final json = title.toJson()..['createdAt'] = now.toIso8601String();
      final back = MediaTitle.fromJson(json);
      expect(back.name, title.name);
      expect(back.type, TitleType.series);
      expect(back.mood, Mood.thrilling);
      expect(back.watchedEpisodes, 12);
      expect(back.updatedAt.isAtSameMomentAs(now), isTrue);
    });

    test('survives a SQLite map round trip', () {
      final back = MediaTitle.fromMap(title.toMap());
      expect(back.toMap(), title.toMap());
    });

    test('calculates progress and time', () {
      expect(title.progress, closeTo(12 / 34, 0.0001));
      expect(title.minutesWatched, 600);
      expect(title.minutesRemaining, 22 * 50);
      expect(title.isActive, isTrue);
    });

    test('unknown enum values fall back safely', () {
      expect(Mood.fromName('nonsense'), Mood.chill);
      expect(TitleStatus.fromName(''), TitleStatus.planned);
    });
  });

  group('WatchParty', () {
    test('stores guest and title lists as JSON in SQLite', () {
      final party = WatchParty(
        id: 'a1b2c3d4-0000-4000-8000-000000000001',
        name: 'Friday Night',
        partyDate: now,
        location: 'Home',
        guests: const ['Nimal', 'Sara'],
        titleIds: [title.id],
        createdAt: now,
        updatedAt: now,
      );
      final map = party.toMap();
      expect(map['guests'], '["Nimal","Sara"]');
      final back = WatchParty.fromMap(map);
      expect(back.guests, ['Nimal', 'Sara']);
      expect(back.titleIds, [title.id]);
    });
  });

  group('PendingOperation', () {
    test('serialises its payload for the outbox table', () {
      final op = PendingOperation(
        entity: 'titles',
        entityId: title.id,
        type: OpType.update,
        payload: title.toJson(),
        createdAt: now,
      );
      final back = PendingOperation.fromMap({...op.toMap(), 'id': 1});
      expect(back.type, OpType.update);
      expect(back.payload['name'], 'Stranger Things');
    });
  });

  group('Validators', () {
    test('required text', () {
      expect(Validators.requiredText('  ', 'Name'), 'Name is required');
      expect(Validators.requiredText('Dune', 'Name'), isNull);
    });

    test('positive numbers', () {
      expect(Validators.positiveInt('abc', 'Duration'), 'Duration must be a whole number');
      expect(Validators.positiveInt('0', 'Duration'), 'Duration must be at least 1');
      expect(Validators.positiveInt('90', 'Duration'), isNull);
    });

    test('watched episodes cannot exceed total', () {
      expect(Validators.watchedEpisodes('5', '3'), 'Cannot be more than total episodes (3)');
      expect(Validators.watchedEpisodes('3', '3'), isNull);
    });

    test('guest names must be unique', () {
      expect(Validators.guestName('sara', ['Sara']), 'sara is already invited');
      expect(Validators.guestName('Kamal', ['Sara']), isNull);
    });
  });
}
