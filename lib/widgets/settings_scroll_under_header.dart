import 'package:flutter/material.dart';

import 'floating_page_header.dart';

/// Settings keeps its own protection entry point. Its floating sliver viewport
/// allows live content beneath the small glass lenses while reserving native
/// focus/semantics clearance, without an opaque band or scroll-linked rebuild.
class SettingsScrollUnderProtection extends StatelessWidget {
  const SettingsScrollUnderProtection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      FloatingPageContentViewport(child: child);
}
