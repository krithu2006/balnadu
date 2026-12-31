/// Offline, ground-anchored characters for Jina Trails.
///
/// [CharacterLibrary] owns shared textures, [TrailCharacter] owns one playback
/// cursor. No game singleton, app shell or backend is required.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart' show Anchor, PositionComponent, Vector2;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

part 'artwork.dart';
part 'motion.dart';
part 'renderer.dart';
part 'trail_character.dart';
part 'trail_items.dart';
