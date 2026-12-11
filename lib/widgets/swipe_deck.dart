import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/decision.dart';
import '../theme/app_theme.dart';
import 'photo_card.dart';

class SwipeDeck extends StatefulWidget {
  const SwipeDeck({
    super.key,
    required this.stack,
    required this.onSwipe,
  });

  final List<AssetEntity> stack;
  final ValueChanged<SwipeDecision> onSwipe;

  @override
  SwipeDeckState createState() => SwipeDeckState();
}

class SwipeDeckState extends State<SwipeDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Animation<Offset>? _tween;
  Offset _drag = Offset.zero;
  Offset _settle = Offset.zero;
  bool _animating = false;
  bool _exit = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )
      ..addListener(_onTick)
      ..addStatusListener(_onStatus);
  }

  void _onTick() {
    final Animation<Offset>? tween = _tween;
    if (tween != null) {
      setState(() => _drag = tween.value);
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) {
      return;
    }
    final bool wasExit = _exit;
    final Offset target = _settle;
    _animating = false;
    _exit = false;
    _tween = null;
    if (wasExit) {
      widget.onSwipe(
        target.dx >= 0 ? SwipeDecision.keep : SwipeDecision.trash,
      );
    }
    if (mounted) {
      setState(() => _drag = Offset.zero);
    }
  }

  void _run(Offset from, Offset to, {required bool exit}) {
    _settle = to;
    _exit = exit;
    _animating = true;
    _tween = Tween<Offset>(begin: from, end: to).animate(
      CurvedAnimation(
        parent: _controller,
        curve: exit ? Curves.easeOutCubic : Curves.easeOutBack,
      ),
    );
    _controller.duration = Duration(milliseconds: exit ? 260 : 340);
    _controller.forward(from: 0);
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_animating) {
      return;
    }
    setState(() => _drag += details.delta);
  }

  void _onPanEnd(DragEndDetails details) {
    if (_animating || widget.stack.isEmpty) {
      return;
    }
    final double width = MediaQuery.of(context).size.width;
    final double vx = details.velocity.pixelsPerSecond.dx;
    final double dx = _drag.dx;
    final bool farEnough = dx.abs() > width * 0.24 || vx.abs() > 780;
    if (farEnough && (dx.abs() > 6 || vx.abs() > 400)) {
      final double direction = vx.abs() > 260 ? vx.sign : dx.sign;
      triggerSwipe(
        direction >= 0 ? SwipeDecision.keep : SwipeDecision.trash,
      );
    } else {
      _run(_drag, Offset.zero, exit: false);
    }
  }

  void triggerSwipe(SwipeDecision decision) {
    if (_animating || widget.stack.isEmpty) {
      return;
    }
    HapticFeedback.lightImpact();
    final double width = MediaQuery.of(context).size.width;
    final double direction = decision == SwipeDecision.keep ? 1.0 : -1.0;
    final Offset target = Offset(direction * width * 1.5, _drag.dy + 40);
    _run(_drag, target, exit: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<AssetEntity> stack = widget.stack;
    if (stack.isEmpty) {
      return const SizedBox.expand();
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double progress =
            (_drag.dx / (width * 0.6)).clamp(-1.0, 1.0).toDouble();
        final double keepOpacity = progress > 0 ? progress : 0.0;
        final double trashOpacity = progress < 0 ? -progress : 0.0;
        final double angle = (_drag.dx / width) * 0.32;

        final Widget front = Stack(
          children: <Widget>[
            Positioned.fill(
              child: PhotoCard(
                key: ValueKey<String>(stack.first.id),
                asset: stack.first,
              ),
            ),
            Positioned(
              top: 26,
              left: 22,
              child: _Stamp(
                label: 'KEEP',
                color: AppColors.keep,
                opacity: keepOpacity,
                angle: -0.12,
              ),
            ),
            Positioned(
              top: 26,
              right: 22,
              child: _Stamp(
                label: 'TRASH',
                color: AppColors.trash,
                opacity: trashOpacity,
                angle: 0.12,
              ),
            ),
          ],
        );

        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            if (stack.length > 1)
              Positioned.fill(
                child: Transform.scale(
                  scale: 0.93 + 0.07 * progress.abs(),
                  child: Opacity(
                    opacity: 0.45 + 0.55 * progress.abs(),
                    child: PhotoCard(
                      key: ValueKey<String>(stack[1].id),
                      asset: stack[1],
                      dimmed: true,
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                child: Transform.translate(
                  offset: _drag,
                  child: Transform.rotate(angle: angle, child: front),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.label,
    required this.color,
    required this.opacity,
    required this.angle,
  });

  final String label;
  final Color color;
  final double opacity;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0).toDouble(),
        child: Transform.rotate(
          angle: angle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 2.5),
              borderRadius: BorderRadius.circular(12),
              color: color.withOpacity(0.12),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
