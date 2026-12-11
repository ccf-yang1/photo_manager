import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

import '../theme/app_theme.dart';
import 'triage_screen.dart';

class PermissionGate extends StatefulWidget {
  const PermissionGate({super.key});

  @override
  State<PermissionGate> createState() => _PermissionGateState();
}

class _PermissionGateState extends State<PermissionGate> {
  bool _checking = true;
  PermissionState? _state;

  @override
  void initState() {
    super.initState();
    _request();
  }

  Future<void> _request() async {
    setState(() => _checking = true);
    PermissionState state;
    try {
      state = await PhotoManager.requestPermissionExtend();
    } catch (_) {
      state = PermissionState.denied;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _state = state;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const _Splash();
    }
    final bool hasAccess = _state?.hasAccess ?? false;
    if (hasAccess) {
      return TriageScreen(limitedAccess: !(_state?.isAuth ?? false));
    }
    return _AccessScreen(onTryAgain: _request);
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 1.1,
            colors: <Color>[Color(0xFF141A26), AppColors.bg],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _Logo(size: 66),
              SizedBox(height: 26),
              Text(
                'Photo Sweep',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'Getting your library ready…',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
              ),
              SizedBox(height: 28),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessScreen extends StatelessWidget {
  const _AccessScreen({required this.onTryAgain});

  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.5),
            radius: 1.2,
            colors: <Color>[Color(0xFF161C28), AppColors.bg],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
            child: Column(
              children: <Widget>[
                const Spacer(),
                const _Logo(size: 76),
                const SizedBox(height: 30),
                const Text(
                  'Your photos, your call',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Photo Sweep needs access to your photo library so it can '
                  'show them to you, one card at a time. Nothing ever leaves '
                  'your device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14.5,
                    height: 1.5,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onTryAgain,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: const Color(0xFF07090D),
                      padding: const EdgeInsets.symmetric(vertical: 17),
                      textStyle: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Allow photo access'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => PhotoManager.openSetting(),
                  child: const Text('Open system settings'),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.accent, Color(0xFF9B7CFF)],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.accent.withOpacity(0.4),
            blurRadius: 34,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Icon(
        Icons.auto_awesome_rounded,
        color: const Color(0xFF07090D),
        size: size * 0.46,
      ),
    );
  }
}
