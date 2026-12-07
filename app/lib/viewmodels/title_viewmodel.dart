import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/enums.dart';
import '../data/models/media_title.dart';
import '../data/repositories/title_repository.dart';

enum TitleSort {
  recent('Recently updated'),
  name('Name (A-Z)'),
  rating('Highest rated'),
  progress('Most progress');

  const TitleSort(this.label);
  final String label;
}

/// State and actions for everything watchlist-related: list, search, filter,
/// sort, CRUD, dashboard statistics and Mood Roulette candidates.
/// Screens read from it with `context.watch<TitleViewModel>()`.
class TitleViewModel extends ChangeNotifier {
  TitleViewModel(this._repository) {
    _subscription = _repository.changes.listen((_) => _scheduleReload());
    load();
  }

  final TitleRepository _repository;
  late final StreamSubscription<void> _subscription;
  Timer? _reloadDebounce;

  List<MediaTitle> _all = [];
  bool _isLoading = true;
  String? _error;
  String _query = '';
  TitleStatus? _statusFilter;
  TitleSort _sort = TitleSort.recent;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get query => _query;
  TitleStatus? get statusFilter => _statusFilter;
  TitleSort get sort => _sort;
  List<MediaTitle> get all => List.unmodifiable(_all);

  /// The watchlist after search, filter and sort are applied.
  List<MediaTitle> get visibleTitles {
    final q = _query.trim().toLowerCase();
    final list = _all.where((t) {
      final matchesQuery = q.isEmpty || t.name.toLowerCase().contains(q) || t.genre.toLowerCase().contains(q);
      final matchesStatus = _statusFilter == null || t.status == _statusFilter;
      return matchesQuery && matchesStatus;
    }).toList();
    switch (_sort) {
      case TitleSort.recent:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case TitleSort.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case TitleSort.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case TitleSort.progress:
        list.sort((a, b) => b.progress.compareTo(a.progress));
    }
    return list;
  }

  // ---- Dashboard statistics (computed locally, so they work offline) ----

  int get totalCount => _all.length;
  int get completedCount => _all.where((t) => t.status == TitleStatus.completed).length;
  List<MediaTitle> get continueWatching =>
      _all.where((t) => t.status == TitleStatus.watching).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  double get hoursWatched => _all.fold<int>(0, (sum, t) => sum + t.minutesWatched) / 60;
  double get averageRating {
    final rated = _all.where((t) => t.rating > 0).toList();
    if (rated.isEmpty) return 0;
    return rated.fold<int>(0, (sum, t) => sum + t.rating) / rated.length;
  }

  Map<Mood, int> get moodBreakdown {
    final map = <Mood, int>{};
    for (final t in _all) {
      map[t.mood] = (map[t.mood] ?? 0) + 1;
    }
    return map;
  }

  MediaTitle? byId(String id) {
    for (final t in _all) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Titles the Mood Roulette may pick: not finished, matching the mood
  /// (null = any) and short enough for the time available
  /// (one episode for series/anime, the whole film otherwise).
  List<MediaTitle> rouletteCandidates({Mood? mood, required int maxMinutes}) {
    return _all
        .where((t) => t.isActive && (mood == null || t.mood == mood) && t.durationMin <= maxMinutes)
        .toList();
  }

  // ---- Filters ----

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setStatusFilter(TitleStatus? value) {
    _statusFilter = value;
    notifyListeners();
  }

  void setSort(TitleSort value) {
    _sort = value;
    notifyListeners();
  }

  // ---- CRUD ----

  Future<void> load() async {
    try {
      _all = await _repository.getAll();
      _error = null;
    } catch (e) {
      _error = 'Could not load your watchlist: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  MediaTitle newDraft() {
    final now = DateTime.now();
    return MediaTitle(
      id: const Uuid().v4(),
      name: '',
      type: TitleType.movie,
      genre: '',
      mood: Mood.chill,
      durationMin: 120,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> addTitle(MediaTitle title) => _repository.create(title);

  Future<void> updateTitle(MediaTitle title) => _repository.update(title);

  Future<void> deleteTitle(String id) {
    // Remove from the list straight away so a swiped card disappears instantly.
    _all = _all.where((t) => t.id != id).toList();
    notifyListeners();
    return _repository.delete(id);
  }

  /// Puts a deleted title back (used by the Undo snackbar).
  Future<void> restoreTitle(MediaTitle title) =>
      _repository.create(title.copyWith(updatedAt: DateTime.now()));

  /// +1 episode, moving the status along automatically.
  Future<void> watchNextEpisode(MediaTitle t) {
    if (t.watchedEpisodes >= t.totalEpisodes) return Future.value();
    final watched = t.watchedEpisodes + 1;
    final status = watched >= t.totalEpisodes ? TitleStatus.completed : TitleStatus.watching;
    return _repository.update(t.copyWith(watchedEpisodes: watched, status: status));
  }

  Future<void> rate(MediaTitle t, int stars) => _repository.update(t.copyWith(rating: stars));

  Future<void> setStatus(MediaTitle t, TitleStatus status) {
    final watched = status == TitleStatus.completed ? t.totalEpisodes : t.watchedEpisodes;
    return _repository.update(t.copyWith(status: status, watchedEpisodes: watched));
  }

  /// Several database events can arrive at once during a sync; reload once.
  void _scheduleReload() {
    _reloadDebounce?.cancel();
    _reloadDebounce = Timer(const Duration(milliseconds: 120), load);
  }

  @override
  void dispose() {
    _subscription.cancel();
    _reloadDebounce?.cancel();
    super.dispose();
  }
}
