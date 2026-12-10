import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] in the desktop's browser. Only web addresses: a link in a
/// document the app shows must not start a program or open a file.
///
/// Returns whether the desktop took it.
Future<bool> openLink(Uri uri) async {
  if (uri.scheme != 'https' && uri.scheme != 'http') return false;
  try {
    return await launchUrl(uri, mode: .externalApplication);
  } on PlatformException {
    return false;
  }
}

/// How the app opens a link; tests replace it.
final linkOpenerProvider = Provider<Future<bool> Function(Uri uri)>(
  (ref) => openLink,
);
