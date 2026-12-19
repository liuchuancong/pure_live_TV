import 'package:dpad/dpad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:pure_live/core/theme/tv_theme_x.dart';
import 'package:pure_live/core/widgets/tv_focus_style.dart';
import 'package:pure_live/core/utils/dpad_long_press_gate.dart';
import 'package:pure_live/core/dialog/tv_dialog_lock_provider.dart';

typedef TvFocusableBuilder = Widget Function(BuildContext context, bool isFocused, Widget? child);

class TvFocusable extends StatefulWidget {
  final Widget? child;
  final TvFocusableBuilder? builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool autofocus;

  /// External node, for callers that steer focus programmatically (a list that
  /// puts the focus back on the playing row). Null keeps DpadFocusable's own.
  final FocusNode? focusNode;

  /// Directional keys while focused. Return `true` to consume the press
  /// (a row that opens its context menu on Right, for example); `false` lets
  /// the dpad layer move the focus. Null keeps plain traversal.
  final DpadDirectionCallback? onDirection;

  const TvFocusable({
    super.key,
    this.child,
    this.builder,
    this.onTap,
    this.onLongPress,
    this.autofocus = false,
    this.focusNode,
    this.onDirection,
  });

  @override
  State<TvFocusable> createState() => _TvFocusableState();
}

class _TvFocusableState extends State<TvFocusable> {
  /// TvRoomCard's long-press semantics, shared by every focusable: the card
  /// marks its long-press action and drops the next select if it is that
  /// press's release — a disturbed hold then never fires the tap on its way
  /// out (the card opened the menu and also navigated, the classic bug).
  final DpadLongPressGate _longPressGate = DpadLongPressGate();

  @override
  Widget build(BuildContext context) {
    final activeTheme = context.tvTheme;

    return DpadFocusable(
      autofocus: widget.autofocus,
      focusNode: widget.focusNode,
      onDirection: widget.onDirection,
      onSelect: () {
        if (tvDialogLockedNow) return;
        if (_longPressGate.swallowSelect()) return;
        widget.onTap?.call();
      },
      onLongSelect: widget.onLongPress == null
          ? null
          : () {
              if (tvDialogLockedNow) return;
              _longPressGate.markLongPress();
              widget.onLongPress!.call();
            },
      // No manual `Scrollable.ensureVisible` here: `DpadFocusable` already
      // reveals the focused item through `DpadScroll.ensureVisible`, which
      // walks every scrollable ancestor and keeps `scrollPadding` around the
      // item for its focus glow. Calling `Scrollable.ensureVisible` as well
      // animated to a second, slightly different offset.
      builder: (context, state, child) {
        final isFocused = state.focused;
        final content = widget.builder != null ? widget.builder!(context, isFocused, child) : child;
        final radius = BorderRadius.circular(20.sp);
        return AnimatedScale(
          scale: isFocused ? 1.05 : 1.0,
          duration: TvFocusStyle.focusDuration(isFocused),
          curve: TvFocusStyle.curve,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: isFocused ? Border.all(color: activeTheme.focusColor, width: 2.5.sp) : null,
            ),
            child: content,
          ),
        );
      },
      child: widget.child ?? const SizedBox.shrink(),
    );
  }
}
