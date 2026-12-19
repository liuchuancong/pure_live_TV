import 'package:dpad/dpad.dart';
import 'package:flutter/material.dart';
import 'package:pure_live/exports/common_export.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pure_live/core/utils/dpad_long_press_gate.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:pure_live/services/area_images/area_image_matcher.dart';

class TvAreaCard extends StatefulWidget {
  const TvAreaCard({super.key, required this.area, required this.onTap, required this.onLongPress});

  final LiveArea area;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  State<TvAreaCard> createState() => _TvAreaCardState();
}

class _TvAreaCardState extends State<TvAreaCard> {
  /// Keeps a long press from also being reported as a select — see
  /// [DpadLongPressGate]. The card is stateful for this alone.
  final DpadLongPressGate _longPressGate = DpadLongPressGate();

  @override
  Widget build(BuildContext context) {
    final LiveArea area = widget.area;
    final tvTheme = context.tvTheme;
    final displayImageUrl = area.areaPic;

    final borderRadius = BorderRadius.circular(18.sp);
    final imageRadius = BorderRadius.circular(12.sp);

    final titleColor = tvTheme.primaryTextColor;
    final Widget artworkSection = Expanded(
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: imageRadius,
            clipBehavior: Clip.antiAlias,
            child: displayImageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: displayImageUrl,
                    cacheManager: CustomImageCacheManager.instance,
                    memCacheWidth: 256,
                    maxWidthDiskCache: 384,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => ColoredBox(color: tvTheme.cardColor),
                    errorWidget: (context, url, error) {
                      AreaImageMatcher.instance.reportBroken(url);
                      return AppStatusView(
                        type: AppStatusType.error,
                        title: "",
                        subtitle: "",
                        isMini: true,
                      );
                    },
                  )
                : Center(
                    child: Icon(Icons.live_tv_rounded, size: 40.ts(context), color: titleColor),
                  ),
          ),
        ),
      ),
    );

    final List<DpadEffect> effects = [
      DpadScaleEffect(
        scale: 1.04,
        pressedScale: 0.97,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
      ),
      DpadCustomEffect((ctx, state, child) {
        final isFocused = state.focused;
        final bgColor = tvTheme.backgroundColor;

        return AnimatedContainer(
          duration: TvFocusStyle.focusDuration(isFocused),
          curve: TvFocusStyle.curve,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: borderRadius,
            border: Border.all(color: isFocused ? tvTheme.focusColor : Colors.transparent, width: 2.5.sp),
          ),
          child: Padding(
            padding: EdgeInsets.all(9.ts(context)),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double nameLineHeight = 17.ts(context);
                final double nameGap = 8.ts(context);
                final int nameLines = constraints.maxHeight - nameGap >= nameLineHeight * 2 ? 2 : 1;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    child,
                    SizedBox(height: nameGap),
                    Text(
                      area.areaName,
                      maxLines: nameLines,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.t18.copyWith(
                        color: titleColor,
                        height: 1.15,
                        fontWeight: isFocused ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      }),
    ];

    return RepaintBoundary(
      child: DpadFocusable(
        autofocus: false,
        effects: effects,
        onSelect: () {
          if (tvDialogLockedNow) return;
          if (_longPressGate.swallowSelect()) return;
          widget.onTap();
        },
        onLongSelect: () {
          if (tvDialogLockedNow) return;
          _longPressGate.markLongPress();
          widget.onLongPress();
        },
        child: artworkSection,
      ),
    );
  }
}
