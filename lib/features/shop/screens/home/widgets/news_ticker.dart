import 'dart:math';

import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// News bar like the ones on TV, with the news moving to the left.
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Without movement if the user turned off animations on the device. The news can be swiped
    final animate = !MediaQuery.disableAnimationsOf(context);
    if (animate && !ticker.isActive) {
      lastTick = Duration.zero;
      ticker.start();
    } else if (!animate && ticker.isActive) {
      ticker.stop();
    }
  }

  @override
  void dispose() {
    ticker.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.news.isEmpty) return const SizedBox();

    const textStyle = TextStyle(color: UColors.white, fontSize: 13, height: 1.2);

    return Semantics(
      label: 'Noticias: ${widget.news.join('. ')}',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(USizes.borderRadiusMd),
          child: Container(
            height: height,
            // Lighter in dark mode, to stand out from the background
            color: HelperFunctions.isDarkMode(context) ? UColors.darkerGrey : UColors.black,
            // The news are repeated without end
            child: ListView.builder(
              controller: scrollController,
              scrollDirection: Axis.horizontal,
              physics: MediaQuery.disableAnimationsOf(context) ? null : const NeverScrollableScrollPhysics(),
              itemBuilder: (_, index) => Row(
                children: [
                  const SizedBox(width: USizes.md),
                  Text(widget.news[index % widget.news.length], style: textStyle),
                  const SizedBox(width: USizes.md),
                  const Icon(Icons.circle, size: 6, color: UColors.secondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
