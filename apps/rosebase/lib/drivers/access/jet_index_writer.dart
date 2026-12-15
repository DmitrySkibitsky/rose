// An index rewritten whole from its entries: a valid B-tree as Access reads
// it, built on the index's own pages (docs/architecture/008-access.md#indexes).

import 'dart:typed_data';

import 'jet_file.dart';
import 'jet_index.dart';
import 'jet_table.dart';
import 'jet_usage_map.dart';

/// Room for entries on an index page: after the header and the bitmap of
/// where entries end.
const _pageRoom = 4096 - JetIndexPage.entriesStart;

/// Orders entries as Access does: key bytes, a shorter key first on a tie,
/// then the row they point to.
int compareIndexEntries(JetIndexEntry a, JetIndexEntry b) {
  final n = a.key.length < b.key.length ? a.key.length : b.key.length;
  for (var i = 0; i < n; i++) {
    final d = a.key[i] - b.key[i];
    if (d != 0) return d;
  }
  if (a.key.length != b.key.length) return a.key.length - b.key.length;
  if (a.page != b.page) return a.page - b.page;
  return a.row - b.row;
}

/// A page being built: its entries (a node's point to children) and the
/// last child of a node when that child is a leaf, kept out of them.
final class _Page(
  final bool leaf,
  final int level,
  final List<JetIndexEntry> entries, {
  final _Page? tail,
  final List<_Page> children = const [],
}) {
  int number = 0;
  int previous = 0;
  int next = 0;

  /// The entry that stands for this page in its parent: its last.
  JetIndexEntry get last => tail?.last ?? entries.last;
}

/// Writes [entries], sorted by [compareIndexEntries], as index [index] of
/// [table]: the root stays on its page, the other pages come from the old
/// tree and then the end of the file, and pages left over are freed.
void writeIndexPages(
  JetFile file,
  JetTable table,
  JetPhysicalIndex index,
  List<JetIndexEntry> entries,
) {
  final oldPages = _treePages(file, index.rootPage)..remove(index.rootPage);

  // Leaves, packed full.
  final leaves = <_Page>[];
  var batch = <JetIndexEntry>[];
  var size = 0;
  for (final e in entries) {
    final entrySize = e.key.length + 4;
    if (size + entrySize > _pageRoom && batch.isNotEmpty) {
      leaves.add(_Page(true, 0, batch));
      batch = [];
      size = 0;
    }
    batch.add(e);
    size += entrySize;
  }
  leaves.add(_Page(true, 0, batch));

  // Nodes over them until one page is left.
  var level = leaves;
  final allPages = <List<_Page>>[leaves];
  while (level.length > 1) {
    final parents = <_Page>[];
    var group = <_Page>[];
    var groupSize = 0;
    void close() {
      final childrenAreLeaves = group.first.leaf;
      final children = group;
      // A leaf as the last child is the node's tail, not stored; a node
      // with one child stores it.
      final tail = childrenAreLeaves && children.length > 1
          ? children.last
          : null;
      final stored = tail == null
          ? children
          : children.sublist(0, children.length - 1);
      parents.add(
        _Page(
          false,
          children.first.level + 1,
          [for (final c in stored) _nodeEntry(c)],
          tail: tail,
          children: children,
        ),
      );
    }

    for (final child in level) {
      final entrySize = child.last.key.length + 8;
      if (groupSize + entrySize > _pageRoom && group.isNotEmpty) {
        close();
        group = [];
        groupSize = 0;
      }
      group.add(child);
      groupSize += entrySize;
    }
    close();
    allPages.add(parents);
    level = parents;
  }

  // Page numbers: the root keeps its own; the rest reuse the old tree's.
  final reusable = oldPages.toList()..sort();
  final ownedMap = JetUsageMap(file, index.usageMap.page, index.usageMap.row);
  int nextNumber() {
    if (reusable.isNotEmpty) return reusable.removeAt(0);
    final number = allocatePage(file);
    ownedMap.add(number);
    return number;
  }

  final root = level.single;
  root.number = index.rootPage;
  for (final pages in allPages) {
    for (final p in pages) {
      if (!identical(p, root)) p.number = nextNumber();
    }
  }
  for (final number in reusable) {
    file.edit(number).fillRange(0, 4, 0);
    JetUsageMap.global(file).markFree(number);
    ownedMap.remove(number);
  }

  // Leaves link to their neighbours across parents; nodes only within one.
  for (var i = 0; i < leaves.length; i++) {
    leaves[i].previous = i > 0 ? leaves[i - 1].number : 0;
    leaves[i].next = i + 1 < leaves.length ? leaves[i + 1].number : 0;
  }
  for (final pages in allPages.skip(1)) {
    for (final parent in pages) {
      final kids = parent.children;
      if (kids.first.leaf) continue;
      for (var i = 0; i < kids.length; i++) {
        kids[i].previous = i > 0 ? kids[i - 1].number : 0;
        kids[i].next = i + 1 < kids.length ? kids[i + 1].number : 0;
      }
    }
  }

  // Node entries name their children's numbers, known only now.
  for (final pages in allPages) {
    for (final p in pages) {
      final entries = p.leaf
          ? p.entries
          : [
              for (final (i, e) in p.entries.indexed)
                JetIndexEntry(
                  e.key,
                  e.page,
                  e.row,
                  child: p.children[i].number,
                ),
            ];
      _writePage(file, table, p, entries);
    }
  }
}

JetIndexEntry _nodeEntry(_Page child) {
  final last = child.last;
  return JetIndexEntry(last.key, last.page, last.row);
}

/// The pages of the tree under [root], [root] included.
Set<int> _treePages(JetFile file, int root) {
  final pages = <int>{};
  void walk(int number) {
    if (!pages.add(number)) return;
    final page = JetIndexPage.read(file, number);
    if (page.leaf) return;
    for (final e in page.entries) {
      walk(e.child);
    }
    if (page.childTail != 0) walk(page.childTail);
  }

  walk(root);
  return pages;
}

void _writePage(
  JetFile file,
  JetTable table,
  _Page p,
  List<JetIndexEntry> entries,
) {
  final bytes = file.edit(p.number)..fillRange(0, 4096, 0);
  final data = ByteData.sublistView(bytes);
  bytes[0] = p.leaf ? 0x04 : 0x03;
  bytes[1] = 0x01;
  data.setUint32(4, table.definitionPage, .little);
  data.setUint32(12, p.previous, .little);
  data.setUint32(16, p.next, .little);
  data.setUint32(20, p.tail?.number ?? 0, .little);
  bytes[26] = p.level;
  var at = 0;
  for (final e in entries) {
    final start = JetIndexPage.entriesStart + at;
    bytes.setAll(start, e.key);
    var pointer = start + e.key.length;
    bytes[pointer++] = e.page >> 16 & 0xFF;
    bytes[pointer++] = e.page >> 8 & 0xFF;
    bytes[pointer++] = e.page & 0xFF;
    bytes[pointer++] = e.row;
    if (!p.leaf) data.setUint32(pointer, e.child);
    at += e.key.length + (p.leaf ? 4 : 8);
    // The bitmap marks where each entry ends.
    bytes[JetIndexPage.maskStart + at ~/ 8] |= 1 << (at % 8);
  }
  data.setUint16(2, _pageRoom - at, .little);
}
