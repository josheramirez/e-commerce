import 'dart:math';

import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// News bar like the ones on TV, with a retro pixel font and the news moving to the left.
class NewsTicker extends StatefulWidget {
  const NewsTicker({super.key, required this.news, this.speed = 45});

  final List<String> news;

  /// Pixels per second
  final double speed;

  @override
  State<NewsTicker> createState() => _NewsTickerState();
}

class _NewsTickerState extends State<NewsTicker> with SingleTickerProviderStateMixin {
  static const double height = 30.4;

  final scrollController = ScrollController();
  late final Ticker ticker = createTicker(move);
  Duration lastTick = Duration.zero;

  void move(Duration elapsed) {
    // Limited, so the text doesn't jump after the app was in the background
    final seconds = min((elapsed - lastTick).inMicroseconds / Duration.microsecondsPerSecond, 0.1);
    lastTick = elapsed;
    if (scrollController.hasClients) {
      scrollController.jumpTo(scrollController.offset + widget.speed * seconds);
    }
  }

  /// Scroll of the screen that contains the bar
  ScrollPosition? screenScroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != screenScroll) {
      screenScroll?.removeListener(onScreenScroll);
      screenScroll = position?..addListener(onScreenScroll);
    }
    updateTicker();
  }

  /// Waits for the frame to be drawn, because until then the bar is in its old position
  void onScreenScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) updateTicker();
    });
  }

  /// The news only move while the bar can be seen, to save work
  void updateTicker() {
    final box = context.findRenderObject();
    final onScreen = box is! RenderBox || !box.hasSize || box.localToGlobal(Offset.zero).dy > -height;
    final animate = onScreen && !MediaQuery.disableAnimationsOf(context);
    if (animate && !ticker.isActive) {
      lastTick = Duration.zero;
      ticker.start();
    } else if (!animate && ticker.isActive) {
      ticker.stop();
    }
  }

  @override
  void dispose() {
    screenScroll?.removeListener(onScreenScroll);
    ticker.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.news.isEmpty) return const SizedBox(height: height);

    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: 'Noticias: ${widget.news.join('. ')}',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          color: Theme.of(context).scaffoldBackgroundColor,
          // The news are repeated without end
          child: ListView.builder(
            controller: scrollController,
            scrollDirection: Axis.horizontal,
            physics: MediaQuery.disableAnimationsOf(context) ? null : const NeverScrollableScrollPhysics(),
            itemBuilder: (_, index) => Row(
              children: [
                const SizedBox(width: USizes.md),
                Text(
                  widget.news[index % widget.news.length],
                  style: TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                    height: 1,
                    color: colors.onSurface,
                    // The font has a single weight: this makes its 1.28px strokes 20% thicker
                    shadows: [Shadow(color: colors.onSurface, offset: const Offset(0.26, 0))],
                  ),
                ),
                const SizedBox(width: USizes.md),
                // Square, like the pixels of the font
                Container(width: 6, height: 6, color: colors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
