import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/enums.dart';
import '../core/validators.dart';
import '../data/models/media_title.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/mood_selector.dart';
import '../widgets/star_rating.dart';

/// SCREEN 4 - Add / edit a title, with validation on every field.
class TitleFormScreen extends StatefulWidget {
  const TitleFormScreen({super.key, this.existing});

  /// Null when adding a new title.
  final MediaTitle? existing;

  @override
  State<TitleFormScreen> createState() => _TitleFormScreenState();
}

class _TitleFormScreenState extends State<TitleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final MediaTitle _draft;
  late final TextEditingController _name;
  late final TextEditingController _genre;
  late final TextEditingController _duration;
  late final TextEditingController _totalEpisodes;
  late final TextEditingController _watchedEpisodes;
  late final TextEditingController _review;
  late TitleType _type;
  late Mood _mood;
  late TitleStatus _status;
  late int _rating;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  static const _genreSuggestions = ['Action', 'Comedy', 'Drama', 'Sci-Fi', 'Horror', 'Romance', 'Fantasy', 'Thriller', 'Family', 'Nature'];

  @override
  void initState() {
    super.initState();
    _draft = widget.existing ?? context.read<TitleViewModel>().newDraft();
    _name = TextEditingController(text: _draft.name);
    _genre = TextEditingController(text: _draft.genre);
    _duration = TextEditingController(text: '${_draft.durationMin}');
    _totalEpisodes = TextEditingController(text: '${_draft.totalEpisodes}');
    _watchedEpisodes = TextEditingController(text: '${_draft.watchedEpisodes}');
    _review = TextEditingController(text: _draft.review);
    _type = _draft.type;
    _mood = _draft.mood;
    _status = _draft.status;
    _rating = _draft.rating;
  }

  @override
  void dispose() {
    for (final c in [_name, _genre, _duration, _totalEpisodes, _watchedEpisodes, _review]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final episodic = _type.isEpisodic;
    final total = episodic ? int.parse(_totalEpisodes.text.trim()) : 1;
    var watched = episodic ? int.parse(_watchedEpisodes.text.trim()) : (_status == TitleStatus.completed ? 1 : 0);
    // Keep status and progress consistent.
    if (_status == TitleStatus.completed) watched = total;

    final title = _draft.copyWith(
      name: _name.text.trim(),
      type: _type,
      genre: _genre.text.trim(),
      mood: _mood,
      durationMin: int.parse(_duration.text.trim()),
      totalEpisodes: total,
      watchedEpisodes: watched,
      status: _status,
      rating: _rating,
      review: _review.text.trim(),
    );

    final vm = context.read<TitleViewModel>();
    try {
      if (_isEdit) {
        await vm.updateTitle(title);
      } else {
        await vm.addTitle(title);
      }
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(context, _isEdit ? 'Changes saved' : '"${title.name}" added to your watchlist');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Could not save: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final episodic = _type.isEpisodic;
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit title' : 'Add title')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Title name *', prefixIcon: Icon(Icons.movie_outlined)),
              validator: (v) => Validators.requiredText(v, 'Name'),
            ),
            const SectionHeader('Type'),
            Wrap(
              spacing: 8,
              children: [
                for (final t in TitleType.values)
                  ChoiceChip(
                    avatar: Icon(t.icon, size: 18),
                    label: Text(t.label),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _genre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Genre *', prefixIcon: Icon(Icons.category_outlined)),
              validator: (v) => Validators.requiredText(v, 'Genre', max: 40),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final g in _genreSuggestions)
                  ActionChip(
                    label: Text(g),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _genre.text = g),
                  ),
              ],
            ),
            const SectionHeader('Mood'),
            MoodSelector(selected: _mood, onChanged: (m) => setState(() => _mood = m ?? _mood)),
            const SizedBox(height: 20),
            TextFormField(
              controller: _duration,
              keyboardType: TextInputType.number,
              inputFormatters: digitsOnly,
              decoration: InputDecoration(
                labelText: episodic ? 'Minutes per episode *' : 'Duration (minutes) *',
                prefixIcon: const Icon(Icons.timer_outlined),
              ),
              validator: (v) => Validators.positiveInt(v, 'Duration'),
            ),
            if (episodic) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _totalEpisodes,
                      keyboardType: TextInputType.number,
                      inputFormatters: digitsOnly,
                      decoration: const InputDecoration(labelText: 'Total episodes *'),
                      validator: (v) => Validators.positiveInt(v, 'Total episodes', max: 5000),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _watchedEpisodes,
                      keyboardType: TextInputType.number,
                      inputFormatters: digitsOnly,
                      decoration: const InputDecoration(labelText: 'Watched *'),
                      validator: (v) => _status == TitleStatus.completed ? null : Validators.watchedEpisodes(v, _totalEpisodes.text),
                    ),
                  ),
                ],
              ),
            ],
            const SectionHeader('Status'),
            Wrap(
              spacing: 8,
              children: [
                for (final s in TitleStatus.values)
                  ChoiceChip(
                    avatar: Icon(s.icon, size: 18, color: s.color),
                    label: Text(s.label),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ],
            ),
            const SectionHeader('Rating'),
            StarRating(rating: _rating, size: 34, onChanged: (v) => setState(() => _rating = v)),
            const SizedBox(height: 20),
            TextFormField(
              controller: _review,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Review (optional)', alignLabelWithHint: true),
              validator: (v) => Validators.optionalMax(v, 'Review', 1000),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              label: Text(_isEdit ? 'Save changes' : 'Add to watchlist'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
          ],
        ),
      ),
    );
  }
}
