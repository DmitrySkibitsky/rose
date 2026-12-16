import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the licences of the fonts the apps bundle (`AppFonts.inter`,
/// `AppFonts.jetBrainsMono`) to the licence page; once, before `runApp`.
void registerBundledFontLicenses() => LicenseRegistry.addLicense(() async* {
  for (final (name, file) in const [
    ('Inter', 'Inter-LICENSE.txt'),
    ('JetBrains Mono', 'JetBrainsMono-OFL.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([
      name,
    ], await rootBundle.loadString('packages/rose_ui/fonts/$file'));
  }
});
