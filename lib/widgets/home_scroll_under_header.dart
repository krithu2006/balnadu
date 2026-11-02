import 'package:flutter/material.dart';

/// Home content scrolls behind the independent floating navigation lenses.
///
/// Each control owns its clipped backdrop blur. The surrounding header stays
/// transparent, so artwork never disappears behind a full-width paint band.
/// Keeping the original scrollable intact preserves its controller, physics,
/// PageStorage restoration and nested shelf gestures.
class HomeScrollUnderHeader extends StatelessWidget {
  const HomeScrollUnderHeader({
    super.key,
    required this.scrollable,
    required this.header,
  });

  final Widget scrollable;
  final Widget header;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: scrollable),
      header,
    ],
  );
}
