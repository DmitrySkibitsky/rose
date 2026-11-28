import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/profiles.dart';
import '../../storage/app_database.dart';

/// Shows the queries run on [profileId] and returns the chosen one.
Future<String?> showHistoryDialog(BuildContext context, String profileId) =>
    showDialog<String>(
      context: context,
      builder: (_) => HistoryDialog(profileId: profileId),
    );

class HistoryDialog extends ConsumerStatefulWidget {
  const HistoryDialog({super.key, required this.profileId});

  final String profileId;

  @override
  ConsumerState<HistoryDialog> createState() => _HistoryDialogState();
}

class _HistoryDialogState extends ConsumerState<HistoryDialog> {
  final _search = TextEditingController();
  List<HistoryEntry> _entries = const [];
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(_load);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _load() => setState(() {
    _entries = ref
        .read(appDatabaseProvider)
        .history(widget.profileId, search: _search.text);
    _selected = 0;
  });

  void _move(int by) {
    if (_entries.isEmpty) return;
    setState(() => _selected = (_selected + by).clamp(0, _entries.length - 1));
  }

  void _choose([int? index]) {
    final i = index ?? _selected;
    if (i < _entries.length) Navigator.of(context).pop(_entries[i].sql);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.enter): _choose,
      },
      child: AlertDialog(
        title: Text(context.l10n.historyTitle),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        content: SizedBox(
          width: 720,
          height: 460,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 18),
                  hintText: context.l10n.search,
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _entries.isEmpty
                    ? Center(
                        child: Text(
                          _search.text.isEmpty
                              ? context.l10n.historyEmpty
                              : context.l10n.nothingMatches,
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    : ListView.builder(
                        itemCount: _entries.length,
                        itemBuilder: (context, i) {
                          final entry = _entries[i];
                          return InkWell(
                            onTap: () => setState(() => _selected = i),
                            onDoubleTap: () => _choose(i),
                            child: Container(
                              color: i == _selected
                                  ? colors.primary.withValues(alpha: 0.16)
                                  : null,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.sql.split('\n').first,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: AppFonts.of(context).code,
                                    ),
                                  ),
                                  Text(
                                    _summary(context.l10n, entry),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: entry.error != null
                                          ? colors.error
                                          : colors.outline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.close),
          ),
          FilledButton(
            onPressed: _entries.isEmpty ? null : _choose,
            child: Text(context.l10n.insert),
          ),
        ],
      ),
    );
  }

  static String _summary(AppLocalizations l, HistoryEntry e) {
    final t = e.executedAt;
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final time = '${two(t.hour)}:${two(t.minute)}';
    final when = t.year == now.year && t.month == now.month && t.day == now.day
        ? time
        : '${t.year}-${two(t.month)}-${two(t.day)} $time';
    final outcome =
        e.error ??
        [
          if (e.rows case final rows?) l.rowCount(rows, '$rows'),
          if (e.duration case final duration?)
            l.milliseconds(duration.inMilliseconds),
        ].join(' · ');
    return outcome.isEmpty ? when : '$when · $outcome';
  }
}
