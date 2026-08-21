import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Why a gallery pick didn't produce a photo. The picker's own failure modes
/// are opaque `PlatformException`s, so they're mapped to something the
/// profile screen can turn into a friendly sentence.
enum AvatarPickFailure { permissionDenied, unreadable }

/// Result of asking the child for a profile photo: a saved file path, a plain
/// cancellation, or a failure worth explaining.
class AvatarPickResult {
  final String? path;
  final AvatarPickFailure? failure;

  const AvatarPickResult._({this.path, this.failure});

  const AvatarPickResult.saved(String path) : this._(path: path);
  const AvatarPickResult.cancelled() : this._();
  const AvatarPickResult.failed(AvatarPickFailure failure)
    : this._(failure: failure);

  bool get isCancelled => path == null && failure == null;
}

/// Pulls a profile photo out of the device gallery and parks it somewhere
/// permanent.
class AvatarPhotoService {
  /// Avatars render at 88dp at the largest, so 512px covers even a 3x screen
  /// with room to spare. Bounding the pick here is what keeps a 12-megapixel
  /// camera shot from becoming a multi-megabyte file in app storage.
  static const _maxDimension = 512.0;
  static const _jpegQuality = 80;

  final ImagePicker _picker = ImagePicker();

  Future<AvatarPickResult> pickFromGallery() async {
    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: _jpegQuality,
      );
    } on PlatformException catch (e) {
      // Android/iOS both surface a refused gallery prompt this way. Anything
      // else means the picker itself fell over.
      return AvatarPickResult.failed(
        e.code == 'photo_access_denied'
            ? AvatarPickFailure.permissionDenied
            : AvatarPickFailure.unreadable,
      );
    }

    if (picked == null) return const AvatarPickResult.cancelled();

    try {
      final savedPath = await _persist(picked);
      debugPrint(
        '[AvatarPhotoService] saved gallery photo to $savedPath '
        '(${await File(savedPath).length()} bytes)',
      );
      return AvatarPickResult.saved(savedPath);
    } on Exception catch (error, stackTrace) {
      debugPrint(
        '[AvatarPhotoService] could not persist gallery photo: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
      return const AvatarPickResult.failed(AvatarPickFailure.unreadable);
    }
  }

  /// Copies the pick out of the picker's cache — which the OS may clear at
  /// any time — into the app's documents directory, under a fresh name so a
  /// replacement never collides with the file it is replacing.
  Future<String> _persist(XFile picked) async {
    debugPrint(
      '[AvatarPhotoService] gallery pick path=${picked.path} name=${picked.name}',
    );
    final dir = await getApplicationDocumentsDirectory();
    final avatarDir = Directory('${dir.path}/avatars');
    await avatarDir.create(recursive: true);

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final destination = '${avatarDir.path}/avatar_$stamp.jpg';
    // XFile paths can be regular cache files or provider/content-URI backed
    // files depending on the Android picker. Reading through XFile works for
    // both, whereas File.copy can fail or create a path that is not readable
    // by the Flutter engine after the picker activity closes.
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      throw const FileSystemException('The selected photo was empty');
    }
    final saved = File(destination);
    await saved.writeAsBytes(bytes, flush: true);
    if (!await saved.exists() || await saved.length() == 0) {
      throw const FileSystemException('The avatar file was not written');
    }
    return destination;
  }
}
