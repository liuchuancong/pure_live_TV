import 'package:dpad/dpad.dart';
import 'package:pure_live/exports/exports.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pure_live/core/utils/dpad_long_press_gate.dart';
import 'package:pure_live/modules/live/playback/models/live_play_args.dart';

class TvRoomCard extends ConsumerStatefulWidget {
  const TvRoomCard({
    super.key,
    required this.room,
    this.onLongPress,
    this.onTap,
    this.showFollowedMark = true,
    this.playlist = const <LiveRoom>[],
    this.index,
    this.fit = BoxFit.cover,
  });

  final LiveRoom room;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;
  final BoxFit fit;

  /// Whether the followed badge is shown.
  final bool showFollowedMark;

  /// The room list this card came from. Without an [onTap] it travels with the
  /// player and becomes the channel list.
  final List<LiveRoom> playlist;

  /// The card's position in that list, which an IPTV card shows as its channel
  /// number. Null keeps the platform avatar.
  final int? index;

  @override
  ConsumerState<TvRoomCard> createState() => _TvRoomCardState();
}

class _TvRoomCardState extends ConsumerState<TvRoomCard> {
  late bool _followed;

  /// Keeps a long press from also being reported as a select — see
  /// [DpadLongPressGate].
  final DpadLongPressGate _longPressGate = DpadLongPressGate();

  @override
  void initState() {
    super.initState();
    _followed = SettingsService.to.fav.isFavorite(widget.room);
  }

  /// Cover cache key for the current cache epoch.
  ///
  /// refresh live thumbnails clears the encoded-image cache and bumps the epoch; folding
  /// it into the key makes the visible covers reload instead of keeping
  /// the bitmaps they already decoded.
  String get coverCacheKey {
    final int epoch = ref.watch(cacheControllerProvider.select((m) => m.imageCacheEpoch));
    return epoch == 0 ? widget.room.cover : '${widget.room.cover}#$epoch';
  }

  /// Audience text for the card: the concurrent online count when the user
  /// prefers it and this platform really publishes it, otherwise the platform's
  /// native heat, cumulative or legacy value.
  String get _audienceText {
    // Narrow selects: watching the whole models rebuilt every mounted card
    // whenever any unrelated setting (cache scan, any toggle) changed.
    final preferRealOnline = ref.watch(appSettingsControllerProvider.select((s) => s.preferRealOnlineCounts));
    ref.watch(appSettingsControllerProvider.select((s) => s.realOnlinePlatforms));
    final value = widget.room.audienceValue(
      preferRealOnline: preferRealOnline,
      platformEnabled: ref.read(appSettingsControllerProvider.notifier).isRealOnlineEnabledFor(widget.room.platform),
    );
    return readableCount(value);
  }

  /// Without an [onTap] the card opens the live player and passes the list along
  /// as the channel list.
  void _openLivePlay() {
    if (!mounted) return;
    // A saved follow of a retired platform stays on the page (history and the
    // saved list must remain readable) but cannot be played.
    if (Sites.isRetired(widget.room.platform)) {
      ToastUtil.show(i18n('platform_retired'));
      return;
    }
    LivePlayRoute(LivePlayArgs.fromRoom(widget.room, playlist: widget.playlist)).push(context);
  }

  @override
  Widget build(BuildContext context) {
    final tvTheme = context.tvTheme;
    final borderRadius = BorderRadius.circular(24.sp);
    // Evaluated once per build, outside the effects closure, so the effect
    // never watches settings while a descendant is building.
    final String audience = _audienceText;

    final Widget coverSection = Expanded(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24.sp),
              color: tvTheme.cardColor,
            ),
            child: CachedNetworkImage(
              imageUrl: widget.room.cover,
              cacheManager: CustomImageCacheManager.instance,
              cacheKey: coverCacheKey,
              fit: widget.room.platform == Sites.iptvSite ? BoxFit.contain : widget.fit,
              memCacheWidth: 440,
              maxWidthDiskCache: 640,
              fadeInDuration: Duration.zero,
              fadeOutDuration: Duration.zero,
              placeholder: (context, url) => ColoredBox(color: tvTheme.cardColor),
              errorWidget: (context, url, error) {
                debugPrint(error.toString());
                return AppStatusView(type: AppStatusType.error, title: "", subtitle: "", isMini: true);
              },
            ),
          ),
          Positioned(
            left: 12.sp,
            top: 12.sp,
            child: Wrap(
              spacing: 8.sp,
              runSpacing: 6.sp,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TvCoverChip(label: widget.room.platform.toUpperCase()),
                if (widget.showFollowedMark && _followed)
                  TvCoverChip(
                    icon: Icons.favorite,
                    iconColor: const Color(0xFFFF5C7A),
                    label: i18n('followed'),
                  ),
              ],
            ),
          ),
          if (widget.room.isRecord == true)
            Positioned(
              right: 12.sp,
              top: 12.sp,
              child: TvCoverChip(icon: Icons.videocam_rounded, label: i18n('ui_replay')),
            ),
          if (widget.room.isRecord == false &&
              widget.room.liveStatus == LiveStatus.live &&
              audience.isNotEmpty)
            Positioned(
              right: 12.sp,
              bottom: 12.sp,
              child: TvCoverChip(icon: Icons.whatshot_rounded, label: audience),
            ),
        ],
      ),
    );

    final int? channelNumber =
        widget.room.platform == Sites.iptvSite && widget.index != null ? widget.index! + 1 : null;
    final Widget? cachedAvatar =
        channelNumber == null ? TvCommonAvatar(avatarUrl: widget.room.avatar, fallbackName: widget.room.nick) : null;

    final List<DpadEffect> effects = [
      DpadScaleEffect(
        scale: 1.01,
        pressedScale: 0.97,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
      ),
      DpadCustomEffect((ctx, state, child) {
        final isFocused = state.focused;
        final bgColor = isFocused ? tvTheme.focusedCardColor : tvTheme.cardColor;
        final titleColor = isFocused ? tvTheme.onFocusedCard : tvTheme.primaryTextColor;
        final subtitleColor = isFocused ? tvTheme.onFocusedCardSecondary : tvTheme.secondaryTextColor;

        return AnimatedContainer(
          duration: TvFocusStyle.focusDuration(isFocused),
          curve: TvFocusStyle.curve,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: borderRadius,
            border: Border.all(color: isFocused ? tvTheme.focusColor : Colors.transparent, width: 2.5.sp),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              child,
              Padding(
                padding: EdgeInsets.only(left: 6.sp, top: 6.sp, right: 0.sp, bottom: 6.sp),
                child: Row(
                  children: [
                    SizedBox(
                      width: 56.sp,
                      child: Center(
                        child: cachedAvatar ?? NumberLeading(channelNumber!, size: 28.sp, color: titleColor),
                      ),
                    ),
                    SizedBox(width: 8.sp),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TvMarqueeText(
                            text: widget.room.title,
                            isFocused: isFocused,
                            style: AppTextStyles.t18
                                .copyWith(fontWeight: FontWeight.w700)
                                .copyWith(color: titleColor),
                          ),
                          SizedBox(height: 3.sp),
                          Text(
                            widget.room.nick,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.t16
                                .copyWith(fontWeight: FontWeight.w700)
                                .copyWith(color: subtitleColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
          final onTap = widget.onTap;
          if (onTap != null) {
            onTap();
            return;
          }
          _openLivePlay();
        },
        onLongSelect: widget.onLongPress == null
            ? null
            : () {
                if (tvDialogLockedNow) return;
                _longPressGate.markLongPress();
                widget.onLongPress!.call();
              },
        child: coverSection,
      ),
    );
  }
}
