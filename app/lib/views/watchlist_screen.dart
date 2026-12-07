import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/enums.dart';
import '../viewmodels/sync_viewmodel.dart';
import '../viewmodels/title_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/sync_status_badge.dart';
import '../widgets/title_card.dart';
import 'title_detail_screen.dart';
import 'title_form_screen.dart';

/// SCREEN 2 - Watchlist: search, filter by status, sort, swipe to delete.
class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<bool> _confirmDelete(String name) => confirmDialog(
        context,
        title: 'Delete "$name"?',
        message: 'It will be removed from your watchlist on all synced devices.',
      );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TitleViewModel>();
    final items = vm.visibleTitles;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        actions: [
          const SyncStatusBadge(),
          PopupMenuButton<TitleSort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort_rounded),
            initialValue: vm.sort,
            onSelected: vm.setSort,
            itemBuilder: (_) => [
              for (final s in TitleSort.values) PopupMenuItem(value: s, child: Text(s.label)),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TitleFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add title'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: vm.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name or genre',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: vm.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          vm.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: vm.statusFilter == null,
                    onSelected: (_) => vm.setStatusFilter(null),
                  ),
                ),
                for (final s in TitleStatus.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(s.icon, size: 18, color: s.color),
                      label: Text(s.label),
                      selected: vm.statusFilter == s,
                      onSelected: (_) => vm.setStatusFilter(s),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<SyncViewModel>().syncNow(),
              child: vm.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : vm.error != null
                      ? ListView(children: [EmptyState(icon: Icons.error_outline, title: 'Something went wrong', message: vm.error!)])
                      : items.isEmpty
                          ? ListView(
                              children: [
                                EmptyState(
                                  icon: Icons.movie_filter_outlined,
                                  title: vm.all.isEmpty ? 'Your watchlist is empty' : 'No matches',
                                  message: vm.all.isEmpty
                                      ? 'Tap "Add title" to save something you want to watch.'
                                      : 'Try a different search or filter.',
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                              itemCount: items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (context, i) {
                                final t = items[i];
                                return Dismissible(
                                  key: ValueKey(t.id),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 24),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.errorContainer,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.onErrorContainer),
                                  ),
                                  confirmDismiss: (_) => _confirmDelete(t.name),
                                  onDismissed: (_) async {
                                    await vm.deleteTitle(t.id);
                                    if (!context.mounted) return;
                                    showMessage(
                                      context,
                                      '"${t.name}" deleted',
                                      action: SnackBarAction(label: 'Undo', onPressed: () => vm.restoreTitle(t)),
                                    );
                                  },
                                  child: TitleCard(
                                    title: t,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: t.id)),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}
