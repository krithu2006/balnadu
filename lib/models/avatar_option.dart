import 'package:flutter/widgets.dart';

/// One preset profile avatar — icon-based rather than illustrated art.
class AvatarOption {
  final String id;
  final IconData icon;
  final Color color;

  const AvatarOption({
    required this.id,
    required this.icon,
    required this.color,
  });
}
