import 'package:trash_bridge/trash_bridge.dart';

class TrashService {
  Future<bool> isSupported() => TrashBridge.isSupported();

  Future<bool> moveToTrash(List<String> ids) => TrashBridge.moveToTrash(ids);
}
