import 'package:material_ui/material_ui.dart';
import 'package:stepup/screens/history_screen.dart';
import 'package:stepup/screens/settings_screen.dart';
import 'package:stepup/screens/today_screen.dart';
import 'package:stepup/theme/motion_config.dart';
import 'package:stepup/widgets/animated_bottom_nav.dart';

/// Root navigation shell hosting Today, History, and Settings tabs with
/// fade-through + subtle directional slide transitions.
class StepUpShell extends StatefulWidget {
  const StepUpShell({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<StepUpShell> createState() => _StepUpShellState();
}

class _StepUpShellState extends State<StepUpShell> {
  late int _currentIndex;
  int _previousIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 2);
    _previousIndex = _currentIndex;
  }

  void _onSelectTab(int next) {
    if (next == _currentIndex) return;
    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = next;
    });
  }

  Widget _buildTab(int index) {
    return switch (index) {
      0 => const TodayScreen(key: ValueKey('tab-today')),
      1 => const HistoryScreen(key: ValueKey('tab-history')),
      _ => const SettingsScreen(key: ValueKey('tab-settings')),
    };
  }

  @override
  Widget build(BuildContext context) {
    final duration = MotionConfig.duration(context, MotionConfig.transition);
    final movingForward = _currentIndex >= _previousIndex;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: MotionConfig.easeOut,
          switchOutCurve: MotionConfig.easeOut,
          transitionBuilder: (child, animation) {
            if (duration == Duration.zero) return child;
            final beginOffset = movingForward
                ? const Offset(0.04, 0)
                : const Offset(-0.04, 0);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: beginOffset,
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: _buildTab(_currentIndex),
        ),
      ),
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _currentIndex,
        onTap: _onSelectTab,
      ),
    );
  }
}
