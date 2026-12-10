import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Opens [directory] in the desktop's file manager. Returns whether the
/// desktop took it.
Future<bool> openFolder(Directory directory) async {
  try {
    return await launchUrl(Uri.directory(directory.path));
  } on PlatformException {
    return false;
  }
}

/// How the app opens a folder; tests replace it.
final folderOpenerProvider = Provider<Future<bool> Function(Directory dir)>(
  (ref) => openFolder,
);
