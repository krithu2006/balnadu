import 'package:flutter/widgets.dart';

/// Static definition of an earnable badge. `titleKey`/`descriptionKey` are
/// translation keys, resolved with `.tr` at render time — the definition
/// itself doesn't change per locale, only its displayed text does.
class BadgeDef {
  final String id;
  final IconData icon;
  final String titleKey;
  final String descriptionKey;

  const BadgeDef({
    required this.id,
    required this.icon,
    required this.titleKey,
    required this.descriptionKey,
  });
}
