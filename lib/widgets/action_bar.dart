import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ActionBar extends StatelessWidget {
  const ActionBar({
    super.key,
    required this.queueCount,
    required this.flushing,
    required this.canUndo,
    required this.onUndo,
    required this.onTrash,
    required this.onKeep,
    required this.onFlush,
  });

  final int queueCount;
  final bool flushing;
  final bool canUndo;
  final VoidCallback onUndo;
  final VoidCallback onTrash;
  final VoidCallback onKeep;
  final VoidCallback onFlush;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: queueCount > 0
              ? _QueueBar(
                  key: const ValueKey<String>('queue'),
                  count: queueCount,
                  flushing: flushing,
                  onFlush: onFlush,
                )
              : const _Hint(key: ValueKey<String>('hint')),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: <Widget>[
            _ActionButton(
              icon: Icons.undo_rounded,
              color: AppColors.textSecondary,
              background: AppColors.surface,
              size: 56,
              enabled: canUndo,
              tooltip: 'Undo',
              onTap: onUndo,
            ),
            _ActionButton(
              icon: Icons.close_rounded,
              color: AppColors.trash,
              background: AppColors.surface,
              size: 72,
              tooltip: 'Remove',
              onTap: onTrash,
            ),
            _ActionButton(
              icon: Icons.check_rounded,
              color: AppColors.keep,
              background: AppColors.surface,
              size: 72,
              tooltip: 'Keep',
              onTap: onKeep,
            ),
          ],
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const Icon(Icons.swipe_rounded, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Text.rich(
          TextSpan(
            text: 'Swipe left to remove',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            children: <InlineSpan>[
              const TextSpan(text: '  ·  '),
              const TextSpan(
                text: 'right to keep',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QueueBar extends StatelessWidget {
  const _QueueBar({
    super.key,
    required this.count,
    required this.flushing,
    required this.onFlush,
  });

  final int count;
  final bool flushing;
  final VoidCallback onFlush;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.trash.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.delete_sweep_outlined,
            color: AppColors.trash,
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            '$count marked',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: flushing ? null : onFlush,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.trash,
              foregroundColor: const Color(0xFF160708),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: const Size(0, 36),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: flushing
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF160708),
                      ),
                    ),
                  )
                : const Icon(Icons.delete_outline_rounded, size: 16),
            label: const Text('Recycle'),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.color,
    required this.background,
    required this.size,
    required this.onTap,
    this.enabled = true,
    this.tooltip,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final VoidCallback onTap;
  final bool enabled;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final Widget button = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withOpacity(0.28),
            width: 1.4,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled ? onTap : null,
            child: Icon(icon, color: color, size: size * 0.42),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
