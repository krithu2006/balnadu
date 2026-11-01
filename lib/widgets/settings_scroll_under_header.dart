import 'package:flutter/material.dart';

import 'floating_page_header.dart';

/// Settings keeps its own scroll-under protection, but protects by clipping
/// list paint instead of covering the page atmosphere with an opaque band.
/// This is stable at the origin, during flings and at restored scroll offsets.
class SettingsScrollUnderProtection extends StatelessWidget {
  const SettingsScrollUnderProtection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      FloatingPageContentViewport(child: child);
}
