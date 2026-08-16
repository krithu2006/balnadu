import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/badge_def.dart';
import '../theme/app_theme.dart';
import '../widgets/share_card.dart';

/// Renders [ShareCard] to a PNG and hands it to the OS share sheet.
///
/// The card is mounted into the Overlay just off-screen so it gets a real
/// layout and paint pass — RepaintBoundary.toImage needs a painted render
/// object, which is why Offstage/Opacity-0 can't be used here.
class ShareService {
  static Future<void> shareAchievement({
    required String childName,
    required String storyTitle,
    required int score,
    required int total,
    required int stars,
    BadgeDef? badge,
  }) async {
    try {
      final bytes = await _renderCard(
        ShareCard(
          childName: childName,
          storyTitle: storyTitle,
          score: score,
          total: total,
          stars: stars,
          badge: badge,
        ),
      );
      if (bytes == null) {
        _showFailure();
        return;
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/thirtu_achievement_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: 'share_card_message'.trParams({
            'name': childName,
            'score': '$score',
            'total': '$total',
          }),
          subject: 'share_card_heading'.tr,
        ),
      );
    } catch (_) {
      // Sharing is a nice-to-have; a failure here should never take down the
      // results screen the child just earned.
      _showFailure();
    }
  }

  static void _showFailure() {
    Get.snackbar(
      'share_failed_title'.tr,
      'share_failed_message'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
      duration: const Duration(seconds: 3),
    );
  }

  static Future<Uint8List?> _renderCard(Widget card) async {
    final navContext = Get.context;
    if (navContext == null) return null;
    // Not Overlay.of(Get.overlayContext): that context is already inside the
    // overlay, and an ancestor lookup from a context that IS the overlay
    // finds nothing above it — it throws "No Overlay widget found." Getting
    // the OverlayState straight off the root Navigator sidesteps that.
    final overlay = Navigator.of(navContext, rootNavigator: true).overlay;
    if (overlay == null) return null;

    final boundaryKey = GlobalKey();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        // Parked off-screen: still laid out and painted, never visible.
        left: -ShareCard.width - 100,
        top: 0,
        child: RepaintBoundary(
          key: boundaryKey,
          child: MediaQuery(
            // Pin textScaler so a device-level font scale can't reflow the
            // card's fixed layout and clip its text.
            data: const MediaQueryData(textScaler: TextScaler.linear(1.0)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Material(color: Colors.transparent, child: card),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      // Let it lay out and paint before capturing.
      await WidgetsBinding.instance.endOfFrame;
      var boundary =
          boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      for (var i = 0; boundary == null || boundary.debugNeedsPaint; i++) {
        if (i > 5) return null;
        await Future.delayed(const Duration(milliseconds: 32));
        await WidgetsBinding.instance.endOfFrame;
        boundary =
            boundaryKey.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
      }

      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data?.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }
}
