import 'dart:async';

import 'package:flutter/material.dart';

class MarqueeText extends StatefulWidget {
  const MarqueeText({
    super.key,
    required this.text,
    required this.style,
    this.pauseDuration = const Duration(seconds: 3),
    this.scrollVelocity = 30.0, // pixels per second
  });

  final String text;
  final TextStyle? style;
  final Duration pauseDuration;
  final double scrollVelocity;

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> {
  final ScrollController _scrollController = ScrollController();
  bool _needsScroll = false;
  int _animationGeneration = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndStart());
  }

  @override
  void didUpdateWidget(covariant MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.style != widget.style ||
        oldWidget.pauseDuration != widget.pauseDuration ||
        oldWidget.scrollVelocity != widget.scrollVelocity) {
      _stopAnimation();
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndStart());
    }
  }

  @override
  void dispose() {
    _stopAnimation();
    _scrollController.dispose();
    super.dispose();
  }

  void _stopAnimation() {
    _animationGeneration++;
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _checkAndStart() {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }

    final maxScroll = _scrollController.position.maxScrollExtent;
    final needsScroll = maxScroll > 0 && widget.scrollVelocity > 0;
    if (_needsScroll != needsScroll) {
      setState(() {
        _needsScroll = needsScroll;
      });
    }

    if (needsScroll) {
      final generation = ++_animationGeneration;
      unawaited(_runAnimationLoop(maxScroll, generation));
    }
  }

  Future<void> _runAnimationLoop(double maxScroll, int generation) async {
    final durationMs = (maxScroll / widget.scrollVelocity * 1000).round();
    if (durationMs <= 0) {
      return;
    }
    final duration = Duration(milliseconds: durationMs);

    while (mounted &&
        _scrollController.hasClients &&
        generation == _animationGeneration) {
      await Future<void>.delayed(widget.pauseDuration);
      if (!mounted ||
          !_scrollController.hasClients ||
          generation != _animationGeneration) {
        return;
      }

      await _scrollController.animateTo(
        maxScroll,
        duration: duration,
        curve: Curves.linear,
      );
      if (!mounted ||
          !_scrollController.hasClients ||
          generation != _animationGeneration) {
        return;
      }

      await Future<void>.delayed(widget.pauseDuration);
      if (!mounted ||
          !_scrollController.hasClients ||
          generation != _animationGeneration) {
        return;
      }

      await _scrollController.animateTo(
        0,
        duration: duration,
        curve: Curves.linear,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget scrollView = SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Text(
        widget.text,
        style: widget.style,
        maxLines: 1,
        softWrap: false,
      ),
    );

    if (_needsScroll) {
      return ShaderMask(
        shaderCallback: (Rect bounds) {
          return const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.transparent,
              Colors.black,
              Colors.black,
              Colors.transparent,
            ],
            // FIX: Reduced the fade area so text is more readable at the edges
            stops: [0.0, 0.02, 0.98, 1.0],
          ).createShader(bounds);
        },
        blendMode: BlendMode.dstIn,
        child: scrollView,
      );
    }

    return scrollView;
  }
}
