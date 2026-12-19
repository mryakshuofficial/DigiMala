import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

final libraryFileServiceProvider = Provider<LibraryFileService>(
  (_) => LibraryFileService(),
);

/// Picks an audio file from the device (via the OS document picker, no
/// broad storage permission needed) and copies it into app-local storage —
/// same "copy into our own folder" pattern already used for workspace images.
class LibraryFileService {
  static const _channel = MethodChannel('app.digimala.mobile/file_picker');

  Future<String?> pickAudio() async {
    try {
      return _channel.invokeMethod<String>('pickAudio');
    } on Object {
      return null;
    }
  }
}
