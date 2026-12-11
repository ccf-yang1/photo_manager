import 'package:photo_manager/photo_manager.dart';

class PhotoRepository {
  static const int _pageSize = 60;

  AssetPathEntity? _path;
  int _page = 0;
  bool _hasMore = true;
  int _totalCount = 0;

  int get totalCount => _totalCount;
  bool get hasMore => _hasMore;

  Future<bool> requestPermission() async {
    final PermissionState state = await PhotoManager.requestPermissionExtend();
    return state.hasAccess;
  }

  Future<void> loadAlbum() async {
    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true,
      filterOption: FilterOptionGroup(
        orders: <OrderOption>[
          OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      ),
    );
    if (paths.isEmpty) {
      _path = null;
      _totalCount = 0;
      _hasMore = false;
      return;
    }
    _path = paths.first;
    _totalCount = await _path!.assetCountAsync;
  }

  Future<List<AssetEntity>> loadMore() async {
    final AssetPathEntity? path = _path;
    if (path == null || !_hasMore) {
      return const <AssetEntity>[];
    }
    final List<AssetEntity> page =
        await path.getAssetListPaged(page: _page, size: _pageSize);
    if (page.isEmpty) {
      _hasMore = false;
      return const <AssetEntity>[];
    }
    _page++;
    if (page.length < _pageSize) {
      _hasMore = false;
    }
    return page;
  }

  void reset() {
    _path = null;
    _page = 0;
    _hasMore = true;
    _totalCount = 0;
  }
}
