export '../state/app_spec.dart' show appName;

/// The app's icon, also shown beside its name in the workspace's header;
/// rendered by `make icon` (assets/icon/README.md).
const appIconAsset = 'assets/app_icon.png';

/// The app's pages on the web.
enum AppLink(final String address) {
  changelog(
    'https://github.com/DmitrySkibitsky/rose/blob/main/apps/rosebase/CHANGELOG.md',
  ),
  issues('https://github.com/DmitrySkibitsky/rose/issues'),

  /// The repository's bug report form (`.github/ISSUE_TEMPLATE/`).
  newIssue('https://github.com/DmitrySkibitsky/rose/issues/new');

  Uri get uri => Uri.parse(address);
}
