import 'package:flutter/material.dart';

/// Shows one of the [children]. Each one is built the first time it is shown and then
/// kept, so going back to it is immediate and it keeps its scroll position.
class LazyIndexedStack extends StatefulWidget {
  const LazyIndexedStack({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<LazyIndexedStack> {
  final shown = <int>{};

  @override
  Widget build(BuildContext context) {
    shown.add(widget.index);

    return IndexedStack(
      index: widget.index,
      sizing: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          // The animations of the hidden screens are paused
          TickerMode(
            enabled: i == widget.index,
            child: shown.contains(i)
                // Without this, all the screens would share the same scroll controller
                ? PrimaryScrollController.none(child: widget.children[i])
                : const SizedBox(),
          ),
      ],
    );
  }
}
