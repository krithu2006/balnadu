// Deterministic launcher composition from the user's artwork. No redraw or AI.
// Run from the repository root: dart run tool/regenerate_brand_icons.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as im;
import 'package:flutter_launcher_icons/main.dart' as launcher;

const sourcePath = 'assets/logo/app_logo.png';
const iconRoot = 'assets/logo/launcher';
const androidRes = 'android/app/src/main/res';
final ivory = im.ColorRgb8(255, 246, 229);

im.Image read(String path) =>
    im.decodeImage(File(path).readAsBytesSync()) ??
    (throw StateError('Cannot decode $path'));
void save(im.Image image, String path) {
  File(path).parent.createSync(recursive: true);
  File(path).writeAsBytesSync(im.encodePng(image));
}

im.Image resize(im.Image image, int size) => im.copyResize(
  image,
  width: size,
  height: size,
  interpolation: im.Interpolation.average,
);
im.Image canvas(int size, {bool transparent = false}) {
  final image = im.Image(
    width: size,
    height: size,
    numChannels: transparent ? 4 : 3,
  );
  if (!transparent) im.fill(image, color: ivory);
  return image;
}

/// The uploaded artwork's circular emblem is slightly above image center.
/// Normalized crop includes its gold ring, children and shadow, but excludes
/// the baked rounded-square tile and corner ribbons. Preserve original pixels.
im.Image emblem() {
  final src = read(sourcePath);
  if (src.width != src.height || src.width < 1024) {
    throw StateError(
      'Expected square source artwork at least 1024px. Review crop before replacing with a different composition.',
    );
  }
  final diameter = (src.width * .836).round();
  final crop = im
      .copyCrop(
        src,
        x: ((src.width - diameter) / 2).round(),
        y: (src.height * .476 - diameter / 2).round(),
        width: diameter,
        height: diameter,
      )
      .convert(numChannels: 4);
  final radius = diameter / 2;
  for (final pixel in crop) {
    final distance = math.sqrt(
      math.pow(pixel.x + .5 - radius, 2) + math.pow(pixel.y + .5 - radius, 2),
    );
    // Feather only the neutral outer rim; the gold and children remain intact.
    pixel.a = (255 * ((radius - distance) / 5).clamp(0, 1)).round();
  }
  return crop;
}

im.Image compose(
  im.Image mark,
  int size,
  double fraction, {
  bool transparent = false,
}) {
  final image = canvas(size, transparent: transparent);
  im.compositeImage(
    image,
    resize(mark, (size * fraction).round()),
    center: true,
  );
  return image;
}

im.Image masked(im.Image source, String shape) {
  final image = source.convert(numChannels: 4);
  final half = image.width / 2;
  for (final pixel in image) {
    final x = (pixel.x + .5 - half).abs() / half;
    final y = (pixel.y + .5 - half).abs() / half;
    final double edge;
    if (shape == 'Circle') {
      edge = math.sqrt(x * x + y * y);
    } else if (shape == 'Squircle') {
      edge = math.pow(math.pow(x, 4) + math.pow(y, 4), .25).toDouble();
    } else if (shape == 'Rounded square') {
      const corner = .26;
      final dx = math.max(0.0, x - (1 - corner));
      final dy = math.max(0.0, y - (1 - corner));
      edge = 1 - corner + math.sqrt(dx * dx + dy * dy);
    } else {
      edge = math.max(x, y);
    }
    pixel.a = (pixel.a * ((1 - edge) * half).clamp(0, 1)).round();
  }
  return image;
}

void finish(im.Image mark) {
  // Android <=25 round launchers need a raster; >=26 use the adaptive layers.
  for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
    final path = '$androidRes/mipmap-$density';
    save(
      masked(read('$path/ic_launcher.png'), 'Circle'),
      '$path/ic_launcher_round.png',
    );
  }
  File(
    '$androidRes/mipmap-anydpi-v26/ic_launcher.xml',
  ).copySync('$androidRes/mipmap-anydpi-v26/ic_launcher_round.xml');
  for (final size in [192, 512]) {
    // Essential content lies inside the central 80%-diameter maskable circle.
    save(compose(mark, size, .76), 'web/icons/Icon-maskable-$size.png');
  }
  save(resize(read('$iconRoot/icon.png'), 32), 'web/favicon.png');
  for (final relative in [
    'favicon.png',
    'icons/Icon-192.png',
    'icons/Icon-512.png',
    'icons/Icon-maskable-192.png',
    'icons/Icon-maskable-512.png',
  ]) {
    final target = File('client/$relative');
    if (target.parent.existsSync()) File('web/$relative').copySync(target.path);
  }
}

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void validate() {
  final foreground = read('$iconRoot/foreground.png');
  for (final p in foreground) {
    if (p.a == 0) continue;
    final radius = math.sqrt(
      math.pow(p.x + .5 - foreground.width / 2, 2) +
          math.pow(p.y + .5 - foreground.height / 2, 2),
    );
    require(
      radius <= foreground.width * 33 / 108,
      'Foreground escaped adaptive safe circle',
    );
  }
  var count = 0;
  for (final density in {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  }.entries) {
    for (final name in ['ic_launcher', 'ic_launcher_round']) {
      final image = read('$androidRes/mipmap-${density.key}/$name.png');
      require(
        image.width == density.value && image.height == density.value,
        'Wrong Android dimensions',
      );
      count++;
    }
    final layer = read(
      '$androidRes/drawable-${density.key}/ic_launcher_foreground.png',
    );
    require(
      layer.width == (density.value * 108 / 48).round() && layer.hasAlpha,
      'Invalid adaptive layer',
    );
    count++;
  }
  for (final platform in ['ios', 'macos']) {
    final root = '$platform/Runner/Assets.xcassets/AppIcon.appiconset';
    final catalog =
        jsonDecode(File('$root/Contents.json').readAsStringSync()) as Map;
    for (final entry in catalog['images'] as List) {
      if (entry['filename'] == null) continue;
      final image = read('$root/${entry['filename']}');
      final size = double.parse((entry['size'] as String).split('x').first);
      final scale = double.parse(
        (entry['scale'] as String).replaceAll('x', ''),
      );
      require(
        image.width == (size * scale).round() && image.height == image.width,
        'Wrong Apple catalog dimensions',
      );
      if (platform == 'ios') {
        require(!image.hasAlpha, 'iOS app icon must be opaque');
      }
      count++;
    }
  }
  for (final root in ['web', 'client']) {
    final manifest =
        jsonDecode(File('$root/manifest.json').readAsStringSync()) as Map;
    for (final entry in manifest['icons'] as List) {
      final image = read('$root/${entry['src']}');
      require(
        '${image.width}x${image.height}' == entry['sizes'],
        'Broken web manifest icon',
      );
      count++;
    }
  }
  require(
    File('windows/runner/resources/app_icon.ico').lengthSync() > 1000,
    'Missing Windows icon',
  );
  for (final name in ['ic_launcher', 'ic_launcher_round']) {
    final xml = File(
      '$androidRes/mipmap-anydpi-v26/$name.xml',
    ).readAsStringSync();
    require(
      xml.contains('@drawable/ic_launcher_foreground') &&
          xml.contains('@color/ic_launcher_background') &&
          xml.contains('android:inset="0%"'),
      'Broken adaptive reference or double inset',
    );
  }
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();
  require(
    manifest.contains('android:roundIcon="@mipmap/ic_launcher_round"'),
    'Missing round icon reference',
  );
  stdout.writeln(
    'Validated $count raster assets, Apple/web catalogs, adaptive safe area, Android references and Windows ICO.',
  );
}

void preview() {
  // Preview the actual generated xxxhdpi adaptive asset in the 72dp viewport.
  final layer = canvas(432);
  im.compositeImage(
    layer,
    read('$androidRes/drawable-xxxhdpi/ic_launcher_foreground.png'),
  );
  final viewport = im.copyCrop(layer, x: 72, y: 72, width: 288, height: 288);
  final sheet = im.Image(width: 1120, height: 1040, numChannels: 3);
  im.fill(sheet, color: im.ColorRgb8(237, 231, 222));
  im.drawString(
    sheet,
    'BALNADU  /  Generated launcher preview',
    font: im.arial24,
    x: 24,
    y: 16,
    color: im.ColorRgb8(54, 40, 27),
  );
  final shapes = ['Circle', 'Rounded square', 'Squircle', 'Square'];
  for (var row = 0; row < 3; row++) {
    final top = 64 + row * 258;
    for (var col = 0; col < 4; col++) {
      final left = 20 + col * 275;
      for (var y = top; y < top + 240; y++) {
        for (var x = left; x < left + 260; x++) {
          if (row == 0) {
            sheet.setPixelRgb(x, y, 255, 255, 255);
          } else if (row == 1) {
            sheet.setPixelRgb(x, y, 17, 21, 28);
          } else {
            final t = (x - left) / 260;
            final v = (y - top) / 240;
            sheet.setPixelRgb(
              x,
              y,
              (62 + 170 * t).round(),
              (146 - 65 * v).round(),
              (180 - 80 * t).round(),
            );
          }
        }
      }
      im.compositeImage(
        sheet,
        masked(resize(viewport, 174), shapes[col]),
        dstX: left + 43,
        dstY: top + 15,
      );
      im.drawString(
        sheet,
        shapes[col],
        font: im.arial14,
        x: left + 30,
        y: top + 211,
        color: row == 0
            ? im.ColorRgb8(54, 40, 27)
            : im.ColorRgb8(255, 255, 255),
      );
    }
  }
  final raster = read('$androidRes/mipmap-mdpi/ic_launcher.png');
  im.compositeImage(sheet, raster, dstX: 32, dstY: 880);
  im.drawString(
    sheet,
    'Actual 48px',
    font: im.arial14,
    x: 24,
    y: 944,
    color: im.ColorRgb8(54, 40, 27),
  );
  im.compositeImage(
    sheet,
    resize(read('$iconRoot/icon.png'), 128),
    dstX: 245,
    dstY: 858,
  );
  im.drawString(
    sheet,
    'iOS / standard',
    font: im.arial14,
    x: 240,
    y: 997,
    color: im.ColorRgb8(54, 40, 27),
  );
  im.compositeImage(
    sheet,
    masked(resize(read('web/icons/Icon-maskable-192.png'), 128), 'Circle'),
    dstX: 535,
    dstY: 858,
  );
  im.drawString(
    sheet,
    'Web maskable',
    font: im.arial14,
    x: 530,
    y: 997,
    color: im.ColorRgb8(54, 40, 27),
  );
  im.compositeImage(
    sheet,
    resize(read('web/favicon.png'), 64),
    dstX: 842,
    dstY: 884,
  );
  im.drawString(
    sheet,
    'Favicon enlarged 2x',
    font: im.arial14,
    x: 806,
    y: 968,
    color: im.ColorRgb8(54, 40, 27),
  );
  save(sheet, 'build/branding/icon-review.png');
  stdout.writeln('Preview: build/branding/icon-review.png');
}

/// Generate away from editor thumbnails. Windows can hold mapped PNGs open,
/// preventing the upstream generator from truncating them in place. Publishing
/// completed files by rename avoids partially written or locked icon outputs.
Future<void> generatePlatformIcons() async {
  final root = Directory.current;
  final stage = Directory('${root.path}/build/branding')
    ..createSync(recursive: true);
  final workspace = stage.createTempSync('launcher-');
  final paths = [
    'pubspec.yaml',
    'assets/logo/launcher',
    'android/app/src/main/AndroidManifest.xml',
    'android/app/src/main/res/values/colors.xml',
    'ios/Runner.xcodeproj/project.pbxproj',
    'ios/Runner/Assets.xcassets/AppIcon.appiconset',
    'macos/Runner/Assets.xcassets/AppIcon.appiconset',
    'web/manifest.json',
    'web/index.html',
    'windows/runner/resources/app_icon.ico',
  ];
  void stageFile(String relative) {
    final source = File('${root.path}/$relative');
    final target = File('${workspace.path}/$relative');
    target.parent.createSync(recursive: true);
    source.copySync(target.path);
  }

  for (final path in paths) {
    final directory = Directory('${root.path}/$path');
    if (directory.existsSync()) {
      for (final file
          in directory.listSync(recursive: true).whereType<File>()) {
        stageFile(file.path.substring(root.path.length + 1));
      }
    } else {
      stageFile(path);
    }
  }
  try {
    Directory.current = workspace;
    await launcher.createIconsFromArguments(['-f', 'pubspec.yaml']);
  } finally {
    Directory.current = root;
  }
  for (final folder in [
    androidRes,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset',
    'macos/Runner/Assets.xcassets/AppIcon.appiconset',
    'web/icons',
    'windows/runner/resources',
  ]) {
    for (final file in Directory(
      '${workspace.path}/$folder',
    ).listSync(recursive: true).whereType<File>()) {
      final relative = file.path.substring(workspace.path.length + 1);
      final target = File('${root.path}/$relative');
      target.parent.createSync(recursive: true);
      final pending = File('${target.path}.pending');
      file.copySync(pending.path);
      pending.renameSync(target.path);
    }
  }
  // Tiny staging exports stay under ignored build/ for diagnosis if a generator
  // or publication fails. No project directory is deleted by this command.
}

Future<void> main(List<String> args) async {
  final root = File.fromUri(Platform.script).parent.parent;
  Directory.current = root;
  if (args.contains('--validate')) {
    validate();
    return;
  }
  final mark = emblem();
  if (!args.contains('--finish')) {
    save(compose(mark, 1024, .88), '$iconRoot/icon.png');
    save(
      compose(mark, 1024, 64 / 108, transparent: true),
      '$iconRoot/foreground.png',
    );
    await generatePlatformIcons();
  }
  finish(mark);
  validate();
  preview();
}
