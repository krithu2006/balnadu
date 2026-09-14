import 'package:flutter/widgets.dart';

/// Fixed enamel colors used by the badge painter. These are intentionally
/// independent from the app's selectable color themes.
enum BadgeTone { emerald, ruby, amber, sapphire, amethyst, teal }

/// Static definition of an earnable badge. `titleKey`/`descriptionKey` are
/// translation keys, resolved with `.tr` at render time — the definition
/// itself doesn't change per locale, only its displayed text does.
class BadgeDef {
  final String id;
  final IconData icon;
  final BadgeTone tone;
  final String titleKey;
  final String descriptionKey;

  const BadgeDef({
    required this.id,
    required this.icon,
    required this.tone,
    required this.titleKey,
    required this.descriptionKey,
  });
}
