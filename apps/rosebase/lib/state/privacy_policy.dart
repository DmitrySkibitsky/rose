import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_ui/rose_ui.dart';

/// The policy as the repository has it (`apps/rosebase/PRIVACY.md`), bundled
/// by `pubspec.yaml`: one text, in English, readable without a network
/// (`docs/architecture/007-diagnostics.md#privacy-policy`).
const privacyPolicyAsset = 'PRIVACY.md';

/// The bundled policy's blocks.
final privacyPolicyProvider = FutureProvider<List<MarkdownBlock>>(
  (ref) async => parseMarkdown(await rootBundle.loadString(privacyPolicyAsset)),
);
