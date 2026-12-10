import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  testWidgets('existing typefaces load from assets without network access', (
    tester,
  ) async {
    final previous = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
    addTearDown(() => GoogleFonts.config.allowRuntimeFetching = previous);

    await tester.runAsync(() async {
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      final families = manifest.cast<Map<String, dynamic>>().where(
        (family) => (family['fonts'] as List).any(
          (font) => (font['asset'] as String).startsWith('assets/fonts/'),
        ),
      );
      expect(
        families.map((family) => family['family']),
        unorderedEquals([
          'AtkinsonHyperlegible',
          'Baloo2',
          'BalooTamma2',
          'Bangers',
          'Lora',
          'NotoSansDevanagari',
          'NotoSansKannada',
          'Nunito',
        ]),
      );
      final faces = families.expand((family) => family['fonts'] as List);
      expect(faces.map((face) => face['asset']).toSet(), hasLength(57));
      for (final typeface in [
        GoogleFonts.atkinsonHyperlegible,
        GoogleFonts.baloo2,
        GoogleFonts.balooTamma2,
        GoogleFonts.bangers,
        GoogleFonts.lora,
        GoogleFonts.notoSansDevanagari,
        GoogleFonts.notoSansKannada,
        GoogleFonts.nunito,
      ]) {
        for (final weight in FontWeight.values) {
          for (final style in FontStyle.values) {
            typeface(fontWeight: weight, fontStyle: style);
          }
        }
      }
      await GoogleFonts.pendingFonts();
    });
    expect(tester.takeException(), isNull);
  });
}
