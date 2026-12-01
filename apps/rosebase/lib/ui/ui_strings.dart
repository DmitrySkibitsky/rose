// The one file under lib/ui that imports the app: the shared widgets'
// strings stay in the app's ARB files until lib/ui is a package with ARB
// files of its own (docs/architecture/006-app-family.md#migration).
export '../l10n/l10n.dart' show L10nContext;
