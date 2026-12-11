import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// A block of a document in the small part of Markdown that [MarkdownView]
/// shows: what a policy or a notice bundled with an app needs, so that the
/// same file reads well on GitHub and in the app.
sealed class const MarkdownBlock();

/// `#`, `##` or `###`.
final class const MarkdownHeading(final int level, final String text)
    extends MarkdownBlock;

final class const MarkdownParagraph(final String text) extends MarkdownBlock;

/// One `- ` item; its continuation lines are indented.
final class const MarkdownBullet(final String text) extends MarkdownBlock;

/// The blocks of [source]: headings, paragraphs and bullets, separated by
/// blank lines. Inline, `**bold**`, `` `code` ``, `<url>` and
/// `[text](url)`.
///
/// Throws a [FormatException] on any other block (a list with numbers or
/// `*`, a quote, a table, code), so that a document using one fails its
/// test instead of showing the markup.
List<MarkdownBlock> parseMarkdown(String source) {
  final blocks = <MarkdownBlock>[];
  final lines = <String>[];
  // Whether the lines gathered are a bullet's rather than a paragraph's.
  var bullet = false;

  void close() {
    if (lines.isNotEmpty) {
      final text = lines.join(' ');
      blocks.add(bullet ? MarkdownBullet(text) : MarkdownParagraph(text));
    }
    lines.clear();
    bullet = false;
  }

  final heading = RegExp(r'^(#{1,3}) (.*)$');
  final unsupported = RegExp(r'^(```|~~~|>|\||[*+] |\d+[.)] |#{4,} |\s)');
  for (final (index, line) in const LineSplitter().convert(source).indexed) {
    if (line.trim().isEmpty) {
      close();
    } else if (heading.firstMatch(line) case final h?) {
      close();
      blocks.add(MarkdownHeading(h[1]!.length, h[2]!.trim()));
    } else if (line.startsWith('- ')) {
      close();
      bullet = true;
      lines.add(line.substring(2).trim());
    } else if (bullet && line.startsWith('  ')) {
      lines.add(line.trim());
    } else if (unsupported.hasMatch(line)) {
      throw FormatException('unsupported Markdown on line ${index + 1}', line);
    } else {
      if (bullet) close();
      lines.add(line.trim());
    }
  }
  close();
  return blocks;
}

/// The spans of [text] with its inline markup applied: [code] for code,
/// [strong] (or a heavier weight) for bold, and [link] for a link's text
/// and address. Without [link], `<url>` is its address and `[text](url)`
/// is `text (url)`.
List<InlineSpan> markdownSpans(
  String text, {
  required TextStyle code,
  TextStyle? strong,
  InlineSpan Function(String text, Uri uri)? link,
}) {
  final pattern = RegExp(
    r'\*\*(.+?)\*\*|`([^`]+)`|<(https?://[^>]+)>|\[([^\]]+)\]\(([^)]+)\)',
  );
  InlineSpan linked(String text, String address) =>
      switch ((link, Uri.tryParse(address))) {
        (final make?, final uri?) => make(text, uri),
        _ => TextSpan(text: text == address ? text : '$text ($address)'),
      };
  final spans = <InlineSpan>[];
  var at = 0;
  for (final m in pattern.allMatches(text)) {
    if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
    spans.add(switch (m) {
      _ when m[1] != null => TextSpan(
        text: m[1],
        style: strong ?? const TextStyle(fontWeight: FontWeight.w600),
      ),
      _ when m[2] != null => TextSpan(text: m[2], style: code),
      _ when m[3] != null => linked(m[3]!, m[3]!),
      _ => linked(m[4]!, m[5]!),
    });
    at = m.end;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return spans;
}

/// [blocks] as selectable text in the theme's styles. A link opens through
/// [onLink]; without it, links are plain text with their addresses.
class const MarkdownView({
  super.key,
  required final List<MarkdownBlock> blocks,
  final ValueChanged<Uri>? onLink,
}) extends StatefulWidget {
  @override
  State<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState() extends State<MarkdownView> {
  /// The links' recognizers of the last build, disposed with the next one.
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final blocks = widget.blocks;
    final onLink = widget.onLink;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final styles = theme.textTheme;
    final code = TextStyle(
      fontFamily: AppFonts.of(context).code,
      backgroundColor: colors.surfaceContainerHighest,
    );
    InlineSpan link(String text, Uri uri) {
      final recognizer = TapGestureRecognizer()..onTap = () => onLink!(uri);
      _recognizers.add(recognizer);
      return TextSpan(
        text: text,
        recognizer: recognizer,
        mouseCursor: SystemMouseCursors.click,
        style: TextStyle(
          color: colors.primary,
          decoration: TextDecoration.underline,
          decorationColor: colors.primary,
        ),
      );
    }

    Widget rich(String source, TextStyle? style) => Text.rich(
      TextSpan(
        children: markdownSpans(
          source,
          code: code,
          link: onLink == null ? null : link,
        ),
      ),
      style: style,
    );
    return SelectionArea(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (i, block) in blocks.indexed)
            Padding(
              padding: EdgeInsets.only(
                top: i == 0
                    ? 0
                    : switch (block) {
                        MarkdownHeading() => 20,
                        MarkdownBullet() when blocks[i - 1] is MarkdownBullet =>
                          4,
                        _ => 10,
                      },
              ),
              child: switch (block) {
                MarkdownHeading(:final level, :final text) => Semantics(
                  header: true,
                  child: rich(
                    text,
                    switch (level) {
                      1 => styles.titleLarge,
                      2 => styles.titleMedium,
                      _ => styles.titleSmall,
                    }?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                MarkdownParagraph(:final text) => rich(text, styles.bodyMedium),
                MarkdownBullet(:final text) => Row(
                  crossAxisAlignment: .start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('•', style: styles.bodyMedium),
                    ),
                    Expanded(child: rich(text, styles.bodyMedium)),
                  ],
                ),
              },
            ),
        ],
      ),
    );
  }
}
