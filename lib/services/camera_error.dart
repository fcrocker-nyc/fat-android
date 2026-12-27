import 'package:flutter/services.dart';

/// Plain words for a photo that could not be taken. Android shows its own
/// permission question and gives apps no room for a reason, so FAT explains
/// what the camera is for when the answer was no.
class CameraError {
  static const denied =
      'FAT needs the camera to photograph this. To turn it on, open your '
      'phone’s Settings, then Apps, FAT App, Permissions, Camera.';
  static const deniedChoosePhotos =
      '$denied Or tap Choose Photos to use a picture you already took.';

  static bool isDenied(Object e) =>
      e is PlatformException && e.code == 'camera_access_denied';

  static String message(Object e,
          {required String otherwise, bool canChoosePhotos = false}) =>
      isDenied(e) ? (canChoosePhotos ? deniedChoosePhotos : denied) : otherwise;
}
