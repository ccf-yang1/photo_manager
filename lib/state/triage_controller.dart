import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/decision.dart';
import '../models/trash_result.dart';
import '../services/photo_repository.dart';
import '../services/thumbnail_cache.dart';
import '../services/trash_service.dart';

class _HistoryEntry {
  _HistoryEntry(this.asset, this.decision);

  final AssetEntity asset;
  final SwipeDecision decision;
}

class TriageController extends ChangeNotifier {
  TriageController({required this.repo, required this.trash});

  final PhotoRepository repo;
  final TrashService trash;

  static const int _bufferTarget = 6;
  static const int _prefetchAhead = 4;

  final List<AssetEntity> _upcoming = <AssetEntity>[];
  final List<_HistoryEntry> _history = <_HistoryEntry>[];
  final List<AssetEntity> _trashQueue = <AssetEntity>[];

  bool loading = true;
  bool flushing = false;
  bool filling = false;
  bool trashSupported = true;
  String? error;
  int totalCount = 0;
  int decidedCount = 0;
  int keptCount = 0;
  int trashedCount = 0;

  List<AssetEntity> get upcoming => _upcoming;
  List<AssetEntity> get trashQueue => _trashQueue;
  AssetEntity? get current => _upcoming.isEmpty ? null : _upcoming.first;
  bool get canUndo => _history.isNotEmpty;
  bool get started => decidedCount > 0;
  bool get isComplete =>
      started && !loading && !filling && _upcoming.isEmpty;
  int get queueCount => _trashQueue.length;

  double get progress {
    if (totalCount <= 0) {
      return 0;
    }
    return (decidedCount / totalCount).clamp(0.0, 1.0).toDouble();
  }

  Future<void> init() async {
    loading = true;
    error = null;
    _safeNotify();
    try {
      trashSupported = await trash.isSupported();
      await repo.loadAlbum();
      totalCount = repo.totalCount;
      await _fill();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      _safeNotify();
    }
    _prefetch();
  }

  Future<void> _fill() async {
    while (_upcoming.length < _bufferTarget && repo.hasMore) {
      final List<AssetEntity> more = await repo.loadMore();
      if (more.isEmpty) {
        break;
      }
      _upcoming.addAll(more);
    }
  }

  void _prefetch() {
    if (_upcoming.length > 1) {
      final int end = (_prefetchAhead + 1).clamp(0, _upcoming.length).toInt();
      ThumbnailCache.prefetch(_upcoming.sublist(0, end));
    }
  }

  Future<void> swipe(SwipeDecision decision) async {
    if (_upcoming.isEmpty) {
      return;
    }
    final AssetEntity asset = _upcoming.removeAt(0);
    _history.add(_HistoryEntry(asset, decision));
    decidedCount++;
    if (decision == SwipeDecision.keep) {
      keptCount++;
    } else {
      _trashQueue.add(asset);
    }
    _safeNotify();

    if (_upcoming.length < _bufferTarget && repo.hasMore) {
      filling = true;
      await _fill();
      filling = false;
    }
    _prefetch();
    _safeNotify();
  }

  Future<void> undo() async {
    if (_history.isEmpty) {
      return;
    }
    final _HistoryEntry last = _history.removeLast();
    if (last.decision == SwipeDecision.keep) {
      keptCount = (keptCount - 1).clamp(0, 1 << 30).toInt();
    } else {
      _trashQueue.removeWhere((AssetEntity a) => a.id == last.asset.id);
    }
    decidedCount = (decidedCount - 1).clamp(0, 1 << 30).toInt();
    _upcoming.insert(0, last.asset);
    _safeNotify();
  }

  Future<TrashFlushResult> flushTrash() async {
    if (_trashQueue.isEmpty) {
      return const TrashFlushResult(ok: true, count: 0);
    }
    if (!trashSupported) {
      return const TrashFlushResult(
        ok: false,
        count: 0,
        message: 'Moving to the recycle bin needs Android 11 or newer.',
      );
    }
    final List<String> ids = _trashQueue
        .map((AssetEntity e) => e.id)
        .toSet()
        .toList(growable: false);
    flushing = true;
    _safeNotify();

    try {
      final bool ok = await trash.moveToTrash(ids);
      flushing = false;
      if (ok) {
        final int n = _trashQueue.length;
        trashedCount += n;
        _trashQueue.clear();
        _history.clear();
        _safeNotify();
        return TrashFlushResult(ok: true, count: n);
      }
      _safeNotify();
      return TrashFlushResult(
        ok: false,
        count: ids.length,
        cancelled: true,
      );
    } catch (e) {
      flushing = false;
      _safeNotify();
      return TrashFlushResult(
        ok: false,
        count: ids.length,
        message: e.toString(),
      );
    }
  }

  Future<void> restart() async {
    repo.reset();
    _upcoming.clear();
    _history.clear();
    _trashQueue.clear();
    decidedCount = 0;
    keptCount = 0;
    trashedCount = 0;
    totalCount = 0;
    error = null;
    flushing = false;
    await init();
  }

  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
