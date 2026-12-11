import 'package:flutter/services.dart';

class TrashBridge {
  static const MethodChannel _channel = MethodChannel('photo_sweep/trash');

  /// Whether the platform can move media into the system recycle bin.
  static Future<bool> isSupported() async {
    try {
      return await _channel.invokeMethod<bool>('isSupported') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Moves the given MediaStore ids into the system trash.
  ///
  /// On Android 11+ this triggers a single system confirmation dialog for the
  /// whole batch and resolves to true when the user confirms.
  static Future<bool> moveToTrash(List<String> ids) async {
    if (ids.isEmpty) {
      return true;
    }
    try {
      return await _channel.invokeMethod<bool>(
            'moveToTrash',
            <String, Object>{'ids': ids},
          ) ??
          false;
    } on PlatformException catch (e) {
      throw TrashBridgeException(e.message ?? 'Trash request failed.');
    }
  }
}

class TrashBridgeException implements Exception {
  const TrashBridgeException(this.message);

  final String message;

  @override
  String toString() => message;
}
