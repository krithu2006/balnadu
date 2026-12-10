import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Real, licensed local fonts keep account-layout tests independent of HTTP.
/// This alters only the test asset channel, never production font configuration.
Future<void> installAccountFontFixture() async {
  const codec = StandardMessageCodec();
  final manifest = Map<Object?, Object?>.from(
    codec.decodeMessage(await rootBundle.load('AssetManifest.bin')) as Map,
  );
  final assets = <String, ByteData>{};
  for (final family in [
    'Baloo2',
    'Nunito',
    'Lora',
    'NotoSansKannada',
    'NotoSansDevanagari',
  ]) {
    final bytes = ByteData.sublistView(
      await File('test/fixtures/auth_fonts/$family.ttf').readAsBytes(),
    );
    await (FontLoader(family)..addFont(Future.value(bytes))).load();
    for (final variant in [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
      'Black',
      'Italic',
      'MediumItalic',
      'SemiBoldItalic',
      'BoldItalic',
    ]) {
      final path = 'account-test-fonts/$family-$variant.ttf';
      assets[path] = bytes;
      manifest[path] = [
        {'asset': path},
      ];
    }
  }
  assets['AssetManifest.bin'] = codec.encodeMessage(manifest)!;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final path = String.fromCharCodes(message!.buffer.asUint8List());
        if (assets.containsKey(path)) return assets[path];
        final bundled = File('build/unit_test_assets/$path');
        final file = bundled.existsSync() ? bundled : File(path);
        return file.existsSync()
            ? ByteData.sublistView(await file.readAsBytes())
            : null;
      });
}
