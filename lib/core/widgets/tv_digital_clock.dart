import 'dart:async';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';

class TvDigitalClock extends StatefulWidget {
  final TextStyle? style;
  final String format;
  const TvDigitalClock({super.key, this.style, this.format = 'HH:mm'});

  @override
  State<TvDigitalClock> createState() => _TvDigitalClockState();
}

class _TvDigitalClockState extends State<TvDigitalClock> {
  Timer? _timer;
  late DateFormat _formatter;
  late String _text;

  bool get _needsSecondPrecision => widget.format.contains('s');

  @override
  void initState() {
    super.initState();
    _formatter = DateFormat(widget.format);
    _text = _formatter.format(DateTime.now());
    _scheduleNextTick();
  }

  @override
  void didUpdateWidget(covariant TvDigitalClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.format != widget.format) {
      _formatter = DateFormat(widget.format);
      _text = _formatter.format(DateTime.now());
      _timer?.cancel();
      _scheduleNextTick();
    }
  }

  void _scheduleNextTick() {
    final now = DateTime.now();
    final Duration delay;
    if (_needsSecondPrecision) {
      delay = Duration(milliseconds: 1000 - now.millisecond + 10);
    } else {
      final remainingSeconds = 60 - now.second;
      delay = Duration(milliseconds: remainingSeconds * 1000 - now.millisecond + 50);
    }

    _timer = Timer(delay, () {
      if (!mounted) return;
      final next = _formatter.format(DateTime.now());
      if (next != _text) {
        setState(() => _text = next);
      }
      _scheduleNextTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: Text(_text, style: widget.style));
  }
}
