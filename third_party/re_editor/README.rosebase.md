# re_editor in rosebase

[re_editor](https://github.com/reqable/re-editor) 0.10.0 from pub.dev (MIT, `LICENSE`), with one
change, used through `dependency_overrides` in the workspace's `pubspec.yaml`. Its examples,
images, tests and analysis options are left out.

The change, in `lib/src/_code_field.dart` (marked `rosebase:`): a scroll that moves the view up by
more than its height places the lines by the editor's estimate of one line height each, as a
scroll down already does. Before, the editor laid out every line between the old and the new
position, which takes seconds over thousands of long wrapped lines (a drag of the scrollbar
up a large SQL dump). `make bench-editor` with `--dart-define=ROSEBASE_EDITOR_LONG=true` measures
it: the longest frame of a drag up went from 151 ms to 14 ms.

Drop the copy when a release of re_editor does the same.
