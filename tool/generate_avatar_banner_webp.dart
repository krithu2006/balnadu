import 'dart:io';
import 'package:image/image.dart' as image;

Future<void> main() async {
  final input = Directory('assets/images/avatar_banners');
  final output = Directory('assets/images/avatar_banners_webp')
    ..createSync(recursive: true);
  final sources =
      input
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('_banner.png'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  if (sources.length != 16) {
    throw StateError(
      'Expected 16 source banner PNGs; found ${sources.length}.',
    );
  }

  var sourceBytes = 0;
  var outputBytes = 0;
  for (final source in sources) {
    final decoded = image.decodeImage(await source.readAsBytes());
    if (decoded == null) {
      throw FormatException('Could not decode ${source.path}.');
    }
    final bytes = image.encodeWebP(
      decoded,
      lossless: false,
      quality: 95,
      method: 4,
      exact: true,
      alphaQuality: 100,
    );
    final destination = File(
      '${output.path}/${source.uri.pathSegments.last.replaceFirst('.png', '.webp')}',
    );
    await destination.writeAsBytes(bytes);
    sourceBytes += source.lengthSync();
    outputBytes += bytes.length;
  }
  stdout.writeln(
    'Generated ${sources.length} WebP banners: $sourceBytes -> $outputBytes bytes '
    '(saved ${sourceBytes - outputBytes} bytes). Source PNGs were preserved.',
  );
}
