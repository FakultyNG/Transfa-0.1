import 'package:flutter/material.dart';

/// Wraps a tappable child with an async handler. While the handler runs, the
/// child is replaced by an inline spinner and the tap is disabled. When the
/// handler completes (success or failure), the original child fades back in.
///
/// Use this **instead of** `GestureDetector` for buttons that trigger a
/// network call. Keep `GestureDetector` for navigation / sheet-opening /
/// UI-toggling taps — a spinner there feels laggy.
class AsyncActionButton extends StatefulWidget {
  final Future<void> Function() onPressed;
  final Widget child;

  /// Custom spinner to show while loading. Defaults to a white
  /// [CircularProgressIndicator].
  final Widget? loadingChild;

  /// Optional: shown only while loading. If null, [loadingChild] is used.
  final Duration minDuration;

  final HitTestBehavior hitTestBehavior;

  const AsyncActionButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.loadingChild,
    this.minDuration = Duration.zero,
    this.hitTestBehavior = HitTestBehavior.opaque,
  });

  @override
  State<AsyncActionButton> createState() => _AsyncActionButtonState();
}

class _AsyncActionButtonState extends State<AsyncActionButton> {
  bool _loading = false;

  Future<void> _handleTap() async {
    if (_loading) return;
    setState(() => _loading = true);
    final stopwatch = Stopwatch()..start();
    try {
      await widget.onPressed();
    } finally {
      final elapsed = stopwatch.elapsed;
      if (elapsed < widget.minDuration) {
        await Future<void>.delayed(widget.minDuration - elapsed);
      }
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = _loading;
    return GestureDetector(
      behavior: widget.hitTestBehavior,
      onTap: loading ? null : _handleTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 140),
        opacity: loading ? 0.75 : 1.0,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 140),
          child: loading
              ? (widget.loadingChild ??
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ))
              : widget.child,
        ),
      ),
    );
  }
}
