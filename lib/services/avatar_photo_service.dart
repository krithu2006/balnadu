import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// What came back from a gallery pick, so the caller can tell "the user
/// changed their mind" apart from "the OS said no" and say something useful.
enum AvatarPickStatus {
  /// A photo was chosen and copied into app storage; [AvatarPickResult.path]
  /// points at it.
  success,

  /// The picker closed without a selection. Not an error — say nothing.
  cancelled,

  /// Photo-library access was refused. Worth explaining, and worth pointing
  /// at Settings, because the OS will not ask again.
  permissionDenied,

  /// Anything else: no gallery on the device, an unreadable file, a plugin
  /// that isn't there.
  failed,
}

class AvatarPickResult {
  final AvatarPickStatus status;
  final String? path;

  const AvatarPickResult(this.status, [this.path]);
}

/// Picks a profile photo from the gallery and files it away somewhere the app
/// actually controls.
///
/// Two things matter here beyond calling the plugin. The picker hands back a
/// path in a temporary cache the OS may clear at any time, so the file is
/// copied into the app's documents directory before it is remembered. And the
/// image is asked for at avatar size rather than full camera resolution — a
/// modern phone photo is several megabytes, and this is drawn as an 88px
/// circle.
class AvatarPhotoService {
  /// Comfortably larger than the 88px circle it's drawn in, so it stays sharp
  /// on a high-density screen without storing a full-size photo.
  static const double _maxDimension = 512;

  /// JPEG quality. 85 is the usual point where further compression starts to
  /// show on photographic content.
  static const int _quality = 85;

  static const String _fileName = 'avatar_photo.jpg';

  final ImagePicker _picker;

  AvatarPhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  Future<AvatarPickResult> pickFromGallery() async {
    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: _quality,
      );
    } on PlatformException catch (e) {
      // The plugin reports a refused photo-library prompt as a PlatformException
      // rather than a typed error, so the code has to be read off it.
      final denied =
          e.code == 'photo_access_denied' ||
          e.code == 'camera_access_denied' ||
          e.code == 'invalid_image' && e.message == null;
      debugPrint('Avatar pick failed (${e.code}): ${e.message}');
      return AvatarPickResult(
        denied ? AvatarPickStatus.permissionDenied : AvatarPickStatus.failed,
      );
    } catch (e) {
      debugPrint('Avatar pick failed: $e');
      return const AvatarPickResult(AvatarPickStatus.failed);
    }

    if (picked == null) {
      return const AvatarPickResult(AvatarPickStatus.cancelled);
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      // A fresh name each time: overwriting one fixed path would leave the
      // old bytes in Flutter's image cache and the avatar wouldn't visibly
      // change until the next launch.
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final target = File('${dir.path}/${stamp}_$_fileName');
      await File(picked.path).copy(target.path);
      return AvatarPickResult(AvatarPickStatus.success, target.path);
    } catch (e) {
      debugPrint('Could not store avatar photo: $e');
      return const AvatarPickResult(AvatarPickStatus.failed);
    }
  }
}
