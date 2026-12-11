import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

import '../services/thumbnail_cache.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import 'skeleton_card.dart';

class PhotoCard extends StatefulWidget {
  const PhotoCard({
    super.key,
    required this.asset,
    this.dimmed = false,
  });

  final AssetEntity asset;
  final bool dimmed;

  @override
  State<PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState extends State<PhotoCard> {
  late Future<Uint8List?> _big;
  late Future<Uint8List?> _small;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PhotoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.id != widget.asset.id) {
      _load();
    }
  }

  void _load() {
    _big = ThumbnailCache.big(widget.asset);
    _small = ThumbnailCache.small(widget.asset);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(0.55),
            blurRadius: 34,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _blurredBackdrop(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0xB3000000),
                ],
                stops: <double>[0.0, 0.28, 0.6, 1.0],
              ),
            ),
          ),
          _foreground(),
          if (widget.dimmed)
            const ColoredBox(color: Color(0x33000000)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          formatPhotoDate(widget.asset.createDateTime),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            shadows: <Shadow>[
                              Shadow(color: Colors.black54, blurRadius: 8),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _subtitle(widget.asset),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xCCF5F7FA),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _blurredBackdrop() {
    return FutureBuilder<Uint8List?>(
      future: _small,
      builder: (BuildContext context, AsyncSnapshot<Uint8List?> snap) {
        final Uint8List? data = snap.data;
        if (data == null) {
          return const ColoredBox(color: AppColors.surface);
        }
        return ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Image.memory(
            data,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        );
      },
    );
  }

  Widget _foreground() {
    return FutureBuilder<Uint8List?>(
      future: _big,
      builder: (BuildContext context, AsyncSnapshot<Uint8List?> snap) {
        final Uint8List? data = snap.data;
        if (snap.connectionState != ConnectionState.done || data == null) {
          return const SkeletonFill();
        }
        return Image.memory(
          data,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
        );
      },
    );
  }

  String _subtitle(AssetEntity a) {
    final String dimensions =
        (a.width > 0 && a.height > 0) ? '${a.width} × ${a.height}' : 'Photo';
    final String name = (a.title ?? '').trim();
    if (name.isEmpty) {
      return dimensions;
    }
    return '$dimensions  ·  $name';
  }
}
