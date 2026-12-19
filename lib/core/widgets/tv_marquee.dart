import 'package:flutter/material.dart';
import 'package:marquee_list/marquee_list.dart';
import 'package:pure_live/core/theme/tv_text_scale.dart';

class TvMarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final bool isFocused;

  const TvMarqueeText({super.key, required this.text, required this.style, required this.isFocused});

  @override
  State<TvMarqueeText> createState() => _TvMarqueerTextState();
}

class _TvMarqueerTextState extends State<TvMarqueeText> {
  bool _overflows(BuildContext context, double maxWidth) {
    if (!maxWidth.isFinite || maxWidth <= 0) return false;
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final exceeds = painter.width > maxWidth + 1.0;
    painter.dispose();
    return exceeds;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isFocused) {
      return Text(widget.text, style: widget.style, maxLines: 1, overflow: TextOverflow.ellipsis);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_overflows(context, constraints.maxWidth)) {
          return Text(widget.text, style: widget.style, maxLines: 1, overflow: TextOverflow.ellipsis);
        }

        final fontSize = widget.style.fontSize ?? 16.0;
        return RepaintBoundary(
          child: MarqueeList(
            scrollDirection: Axis.horizontal,
            scrollDuration: const Duration(seconds: 2),
            children: [
              Text(widget.text, style: widget.style, maxLines: 1),
              SizedBox(width: fontSize * 3 * TvTextScale.factorOf(context)),
            ],
          ),
        );
      },
    );
  }
}
