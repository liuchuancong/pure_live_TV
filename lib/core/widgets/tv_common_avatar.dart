import 'package:flutter/material.dart';
import 'package:pure_live/core/theme/tv_theme_x.dart';
import 'package:pure_live/core/utils/cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';

class TvCommonAvatar extends StatelessWidget {
  final String? avatarUrl;
  final double? radius;
  final String? fallbackName;
  const TvCommonAvatar({super.key, required this.avatarUrl, this.radius, this.fallbackName});

  @override
  Widget build(BuildContext context) {
    final tvTheme = context.tvTheme;
    final double r = radius ?? 28.sp;
    final double size = r * 2;
    final hasAvatar = avatarUrl != null && avatarUrl!.isNotEmpty;

    Widget fallback() {
      final String text = (fallbackName != null && fallbackName!.isNotEmpty)
          ? fallbackName!.characters.first.toUpperCase()
          : '';
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: tvTheme.secondaryTextColor.withValues(alpha: 0.25)),
        child: Text(
          text,
          // The initial is sized from the circle it fills, like an icon does, so
          // it opts out of the app text scale: scaled on top of that it painted
          // past the edge of the circle and was cut off by the oval.
          textScaler: TextScaler.noScaling,
          style: TextStyle(fontSize: r * 0.8, fontWeight: FontWeight.bold, color: tvTheme.primaryTextColor),
        ),
      );
    }

    if (!hasAvatar) return fallback();

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl!,
          // Avatars render in a small circle; share the app image cache and decode
          // at display size.
          cacheManager: CustomImageCacheManager.instance,
          memCacheWidth: 128,
          maxWidthDiskCache: 160,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(color: tvTheme.secondaryTextColor.withValues(alpha: 0.15)),
          errorWidget: (_, _, _) => fallback(),
        ),
      ),
    );
  }
}
