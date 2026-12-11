import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/decision.dart';
import '../models/trash_result.dart';
import '../services/photo_repository.dart';
import '../services/trash_service.dart';
import '../state/triage_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/action_bar.dart';
import '../widgets/complete_view.dart';
import '../widgets/skeleton_card.dart';
import '../widgets/swipe_deck.dart';
import '../widgets/top_bar.dart';

class TriageScreen extends StatefulWidget {
  const TriageScreen({super.key, this.limitedAccess = false});

  final bool limitedAccess;

  @override
  State<TriageScreen> createState() => _TriageScreenState();
}

class _TriageScreenState extends State<TriageScreen> {
  final PhotoRepository _repo = PhotoRepository();
  final TrashService _trash = TrashService();
  late final TriageController _controller;
  final GlobalKey<SwipeDeckState> _deckKey = GlobalKey<SwipeDeckState>();
  bool _autoFlushDone = false;

  @override
  void initState() {
    super.initState();
    _controller = TriageController(repo: _repo, trash: _trash);
    _controller.addListener(_maybeAutoFlush);
    _controller.init();
  }

  @override
  void dispose() {
    _controller.removeListener(_maybeAutoFlush);
    _controller.dispose();
    super.dispose();
  }

  void _maybeAutoFlush() {
    if (!mounted) {
      return;
    }
    if (_autoFlushDone) {
      return;
    }
    if (_controller.isComplete &&
        _controller.queueCount > 0 &&
        !_controller.flushing) {
      _autoFlushDone = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          return;
        }
        await _flush(silent: true);
      });
    }
  }

  Future<void> _flush({bool silent = false}) async {
    final TrashFlushResult result = await _controller.flushTrash();
    if (!mounted) {
      return;
    }
    if (result.ok && result.count > 0) {
      _toast('${result.count} moved to the Recycle Bin');
    } else if (result.cancelled) {
      _toast('Cancelled · ${result.count} still marked');
    } else if (result.message != null && !silent) {
      _toast(result.message!);
    }
  }

  void _toast(String message) {
    final ScaffoldMessengerState? messenger =
        ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmRestart() async {
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Sweep again?'),
        content: const Text(
          'This reloads your whole library, including the photos you kept. '
          'Nothing is deleted by restarting.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: const Color(0xFF07090D),
            ),
            child: const Text('Restart'),
          ),
        ],
      ),
    );
    if (go == true) {
      _autoFlushDone = false;
      await _controller.restart();
    }
  }

  void _showHelp() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext context) => const _HelpSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.55),
            radius: 1.15,
            colors: <Color>[Color(0xFF121722), AppColors.bg],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: _controller,
            builder: (BuildContext context, Widget? _) => _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).padding.bottom;

    if (_controller.loading) {
      return _loadingView(bottomInset);
    }
    if (_controller.error != null) {
      return _errorView();
    }
    if (_controller.isComplete) {
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset + 8),
        child: CompleteView(
          kept: _controller.keptCount,
          trashed: _controller.trashedCount,
          pending: _controller.queueCount,
          flushing: _controller.flushing,
          onFlush: () => _flush(),
          onRestart: _confirmRestart,
          onDone: () => SystemNavigator.pop(),
        ),
      );
    }
    if (_controller.upcoming.isEmpty) {
      return _emptyView();
    }
    return _triageView(context, bottomInset);
  }

  Widget _triageView(BuildContext context, double bottomInset) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset + 12),
      child: Column(
        children: <Widget>[
          TopBar(
            decided: _controller.decidedCount,
            total: _controller.totalCount,
            progress: _controller.progress,
            onHelp: _showHelp,
          ),
          if (widget.limitedAccess) ...<Widget>[
            const SizedBox(height: 12),
            _LimitedBanner(onTap: () => PhotoManager.openSetting()),
          ],
          const SizedBox(height: 14),
          Expanded(
            child: SwipeDeck(
              key: _deckKey,
              stack: _controller.upcoming,
              onSwipe: (SwipeDecision decision) => _controller.swipe(decision),
            ),
          ),
          const SizedBox(height: 18),
          ActionBar(
            queueCount: _controller.queueCount,
            flushing: _controller.flushing,
            canUndo: _controller.canUndo,
            onUndo: _controller.undo,
            onTrash: () =>
                _deckKey.currentState?.triggerSwipe(SwipeDecision.trash),
            onKeep: () =>
                _deckKey.currentState?.triggerSwipe(SwipeDecision.keep),
            onFlush: () => _flush(),
          ),
        ],
      ),
    );
  }

  Widget _loadingView(double bottomInset) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset + 12),
      child: Column(
        children: <Widget>[
          TopBar(
            decided: 0,
            total: 0,
            progress: 0,
            onHelp: _showHelp,
          ),
          const SizedBox(height: 14),
          const Expanded(child: LoadingCard()),
          const SizedBox(height: 22),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.textMuted,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Text(
                'Reading your library…',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.stroke),
              ),
              child: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.textSecondary,
                size: 36,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'No photos here',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your library looks empty, or access is limited to no photos.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => _controller.restart(),
              child: const Text('Reload'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.trash,
              size: 44,
            ),
            const SizedBox(height: 18),
            const Text(
              'Something went wrong',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _controller.error ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => _controller.restart(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: const Color(0xFF07090D),
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LimitedBanner extends StatelessWidget {
  const _LimitedBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentWarm.withOpacity(0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.accentWarm,
                size: 18,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Limited access · some photos are hidden',
                  style: TextStyle(
                    color: AppColors.accentWarm,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Text(
                'Manage',
                style: TextStyle(
                  color: AppColors.accentWarm,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpSheet extends StatelessWidget {
  const _HelpSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'How Photo Sweep works',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 18),
            const _HelpRow(
              icon: Icons.swipe_left_rounded,
              color: AppColors.trash,
              title: 'Swipe left to remove',
              body:
                  'The photo is marked for removal and the next one slides in. '
                  'Nothing is deleted until the bin step.',
            ),
            const _HelpRow(
              icon: Icons.swipe_right_rounded,
              color: AppColors.keep,
              title: 'Swipe right to keep',
              body: 'It stays exactly where it is in your gallery.',
            ),
            const _HelpRow(
              icon: Icons.delete_sweep_outlined,
              color: AppColors.accent,
              title: 'Moving to the bin',
              body:
                  'Marked photos are moved in batches with a single Android '
                  'confirmation. Android requires this prompt for safety, so '
                  'it appears once per batch instead of after every swipe.',
            ),
            const _HelpRow(
              icon: Icons.restore_from_trash_outlined,
              color: AppColors.accentWarm,
              title: 'Undo & the recycle bin',
              body:
                  'Undo works before a batch is sent. After that, open Google '
                  'Photos → Library → Trash to restore photos or empty the bin.',
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.surfaceHi,
                  foregroundColor: AppColors.textPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
