# Data grid and result sets

Part of the [architecture notes](README.md).

## Data grid

One render object paints the visible cells directly; there is no widget per cell. Text comes from
a glyph atlas drawn with a single `drawRawAtlas` call, and uncached text is laid out within a
per-frame budget. Implementation details are in [CLAUDE.md](../../CLAUDE.md#architecture-facts);
measurements in [development.md](../development.md#grid-lab-and-benchmark).

Performance targets, checked with `make bench` (100k × 300, profile build):

| Scenario                  | Target |
|---------------------------|--------|
| Mouse-wheel scrolling     | UI p99 under 4 ms, no blank cells |
| Dragging the scrollbar    | UI p99 under 8 ms, blank cells only for a frame or two |
| Opening a result          | first rows visible before the query finishes |

## Result sets

A query result arrives as a **stream of chunks**. A chunk holds a few thousand rows stored by
column in typed arrays (the same `ColumnVector`s as today), so it moves between isolates without
per-cell objects. The grid reads a **growing table**: an implementation of `TableData` whose row
count increases as chunks arrive. The grid extends its scroll range and keeps the scroll position.

Large results are not loaded whole by default: the driver fetches a page of rows and pauses,
and more as the user pages on (the last page and an export fetch everything). Memory stays
bounded by what the user looks at.
