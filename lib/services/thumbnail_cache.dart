import 'dart:collection';
import 'dart:typed_data';

import 'package:photo_manager/photo_manager.dart';

/// Small in-memory LRU cache for decoded thumbnail bytes so that swiping
/// feels instant and the next few cards are pre-warmed.
class ThumbnailCache {
  ThumbnailCache._();

  static const int _maxBig = 8;
  static const int _maxSmall = 24;

  static final LinkedHashMap<String, Uint8List> _big =
      LinkedHashMap<String, Uint8List>();
  static final LinkedHashMap<String, Uint8List> _small =
      LinkedHashMap<String, Uint8List>();
  static final Map<String, Future<Uint8List?>> _inflightBig =
      <String, Future<Uint8List?>>{};
  static final Map<String, Future<Uint8List?>> _inflightSmall =
      <String, Future<Uint8List?>>{};

  static Future<Uint8List?> big(AssetEntity asset) {
    final String key = asset.id;
    final Uint8List? cached = _big[key];
    if (cached != null) {
      _touch(_big, key, cached);
      return Future<Uint8List?>.value(cached);
    }
    return _inflightBig.putIfAbsent(key, () async {
      try {
        final Uint8List? data = await asset.thumbnailDataWithSize(
          const ThumbnailSize(1200, 1600),
        );
        if (data != null) {
          _big[key] = data;
          _evict(_big, _maxBig);
        }
        return data;
      } finally {
        _inflightBig.remove(key);
      }
    });
  }

  static Future<Uint8List?> small(AssetEntity asset) {
    final String key = asset.id;
    final Uint8List? cached = _small[key];
    if (cached != null) {
      _touch(_small, key, cached);
      return Future<Uint8List?>.value(cached);
    }
    return _inflightSmall.putIfAbsent(key, () async {
      try {
        final Uint8List? data = await asset.thumbnailDataWithSize(
          const ThumbnailSize(64, 64),
        );
        if (data != null) {
          _small[key] = data;
          _evict(_small, _maxSmall);
        }
        return data;
      } finally {
        _inflightSmall.remove(key);
      }
    });
  }

  static void prefetch(Iterable<AssetEntity> assets) {
    for (final AssetEntity asset in assets) {
      big(asset);
      small(asset);
    }
  }

  static void _touch(
    LinkedHashMap<String, Uint8List> map,
    String key,
    Uint8List value,
  ) {
    map.remove(key);
    map[key] = value;
  }

  static void _evict(LinkedHashMap<String, Uint8List> map, int max) {
    while (map.length > max) {
      map.remove(map.keys.first);
    }
  }
}
