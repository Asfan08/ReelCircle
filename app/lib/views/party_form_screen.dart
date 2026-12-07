import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/enums.dart';
import '../core/validators.dart';
import '../data/models/watch_party.dart';
import '../viewmodels/party_viewmodel.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';

/// SCREEN 7 - Create / edit a watch party: date & time, location, guest list
/// and a line-up chosen from the watchlist.
class PartyFormScreen extends StatefulWidget {
  const PartyFormScreen({super.key, this.existing});

  final WatchParty? existing;

  @override
  State<PartyFormScreen> createState() => _PartyFormScreenState();
}

class _PartyFormScreenState extends State<PartyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final WatchParty _draft;
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _notes;
  final _guestInput = TextEditingController();
  late DateTime _date;
  late List<String> _guests;
  late Set<String> _titleIds;
  late PartyStatus _status;
  String? _guestError;
  String? _dateError;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _draft = widget.existing ?? context.read<PartyViewModel>().newDraft();
    _name = TextEditingController(text: _draft.name);
    _location = TextEditingController(text: _draft.location);
    _notes = TextEditingController(text: _draft.notes);
    _date = _draft.partyDate.toLocal();
    _guests = [..._draft.guests];
    _titleIds = {..._draft.titleIds};
    _status = _draft.status;
  }

  @override
  void dispose() {
    for (final c in [_name, _location, _notes, _guestInput]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    if (time == null) return;
    setState(() {
      _date = DateTime(day.year, day.month, day.day, time.hour, time.minute);
      _dateError = null;
    });
  }

  void _addGuest() {
    final error = Validators.guestName(_guestInput.text, _guests);
    setState(() {
      _guestError = error;
      if (error == null) {
        _guests.add(_guestInput.text.trim());
        _guestInput.clear();
      }
    });
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    // A new upcoming party must be in the future.
    final dateOk = !(_status == PartyStatus.upcoming && _date.isBefore(DateTime.now()));
    setState(() => _dateError = dateOk ? null : 'An upcoming party must be in the future');
    if (!formOk || !dateOk) return;

    setState(() => _saving = true);
    final party = _draft.copyWith(
      name: _name.text.trim(),
      partyDate: _date,
      location: _location.text.trim(),
      notes: _notes.text.trim(),
      guests: _guests,
      titleIds: _titleIds.toList(),
      status: _status,
    );
    final vm = context.read<PartyViewModel>();
    try {
      if (_isEdit) {
        await vm.updateParty(party);
      } else {
        await vm.addParty(party);
      }
      if (!mounted) return;
      Navigator.pop(context);
      showMessage(context, _isEdit ? 'Party updated' : 'Party "${party.name}" planned 🎉');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Could not save: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = context.watch<TitleViewModel>().all;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit party' : 'Plan a party')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Party name *', prefixIcon: Icon(Icons.celebration_outlined)),
              validator: (v) => Validators.requiredText(v, 'Party name', max: 100),
            ),
            const SizedBox(height: 16),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickDateTime,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Date & time *',
                  prefixIcon: const Icon(Icons.event_outlined),
                  errorText: _dateError,
                ),
                child: Text(DateFormat('EEEE d MMMM yyyy, h:mm a').format(_date)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _location,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Location *', prefixIcon: Icon(Icons.place_outlined)),
              validator: (v) => Validators.requiredText(v, 'Location'),
            ),
            const SectionHeader('Guests'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _guestInput,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (_) => _addGuest(),
                    decoration: InputDecoration(hintText: 'Add a guest name', errorText: _guestError),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: _addGuest, icon: const Icon(Icons.person_add_alt_1), tooltip: 'Add guest'),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final g in _guests)
                  InputChip(
                    avatar: CircleAvatar(child: Text(g[0].toUpperCase())),
                    label: Text(g),
                    onDeleted: () => setState(() => _guests.remove(g)),
                  ),
              ],
            ),
            SectionHeader('Line-up (${_titleIds.length} selected)'),
            if (titles.isEmpty)
              Text('Add titles to your watchlist to build a line-up.', style: theme.textTheme.bodySmall)
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in titles)
                    FilterChip(
                      avatar: Text(t.mood.emoji),
                      label: Text(t.name),
                      selected: _titleIds.contains(t.id),
                      onSelected: (on) => setState(() {
                        if (on) {
                          _titleIds.add(t.id);
                        } else {
                          _titleIds.remove(t.id);
                        }
                      }),
                    ),
                ],
              ),
            const SectionHeader('Status'),
            Wrap(
              spacing: 8,
              children: [
                for (final s in PartyStatus.values)
                  ChoiceChip(
                    avatar: Icon(s.icon, size: 18, color: s.color),
                    label: Text(s.label),
                    selected: _status == s,
                    onSelected: (_) => setState(() {
                      _status = s;
                      _dateError = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Notes (snacks, dress code...)', alignLabelWithHint: true),
              validator: (v) => Validators.optionalMax(v, 'Notes', 1000),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_isEdit ? 'Save changes' : 'Create party'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
          ],
        ),
      ),
    );
  }
}
