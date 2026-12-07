import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/enums.dart';
import '../data/models/watch_party.dart';
import '../data/repositories/party_repository.dart';

/// State and actions for watch parties.
class PartyViewModel extends ChangeNotifier {
  PartyViewModel(this._repository) {
    _subscription = _repository.changes.listen((_) => _scheduleReload());
    load();
  }

  final PartyRepository _repository;
  late final StreamSubscription<void> _subscription;
  Timer? _reloadDebounce;

  List<WatchParty> _all = [];
  bool _isLoading = true;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Upcoming parties, soonest first.
  List<WatchParty> get upcoming =>
      _all.where((p) => p.isUpcoming).toList()..sort((a, b) => a.partyDate.compareTo(b.partyDate));

  /// Finished, cancelled or past parties, most recent first.
  List<WatchParty> get past =>
      _all.where((p) => !p.isUpcoming).toList()..sort((a, b) => b.partyDate.compareTo(a.partyDate));

  WatchParty? get nextParty => upcoming.isEmpty ? null : upcoming.first;

  WatchParty? byId(String id) {
    for (final p in _all) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> load() async {
    try {
      _all = await _repository.getAll();
      _error = null;
    } catch (e) {
      _error = 'Could not load watch parties: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  WatchParty newDraft() {
    final now = DateTime.now();
    // Default to next Friday, 7:30 pm.
    var daysAhead = (DateTime.friday - now.weekday) % 7;
    if (daysAhead == 0) daysAhead = 7;
    final nextFriday = now.add(Duration(days: daysAhead));
    return WatchParty(
      id: const Uuid().v4(),
      name: '',
      partyDate: DateTime(nextFriday.year, nextFriday.month, nextFriday.day, 19, 30),
      location: '',
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> addParty(WatchParty party) => _repository.create(party);

  Future<void> updateParty(WatchParty party) => _repository.update(party);

  Future<void> deleteParty(String id) {
    _all = _all.where((p) => p.id != id).toList();
    notifyListeners();
    return _repository.delete(id);
  }

  Future<void> setStatus(WatchParty party, PartyStatus status) =>
      _repository.update(party.copyWith(status: status));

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
