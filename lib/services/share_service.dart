import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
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
    required BuildContext context,
    required String childName,
    required String storyTitle,
    required int score,
    required int total,
    required int stars,
    BadgeDef? badge,
  }) async {
    try {
      // The Web Share API requires a live tap gesture. Waiting for Flutter to
      // render a PNG first can consume that gesture on mobile browsers, so the
      // deployed web app shares the result text immediately. Native apps keep
      // the richer image-card experience below.
      if (kIsWeb) {
        await _shareWebResult(childName: childName, score: score, total: total);
        return;
      }

      final bytes = await _renderCard(
        context,
        ShareCard(
          childName: childName,
          storyTitle: storyTitle,
          score: score,
          total: total,
          stars: stars,
          badge: badge,
        ),
      );
      await SharePlus.instance.share(
        ShareParams(
          // XFile.fromData works on every supported platform. In particular,
          // browsers cannot create a dart:io File or access a temporary app
          // directory; share_plus turns these bytes into a Web Share file (or
          // downloads it when the browser does not support sharing files).
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'image/png',
              name: 'balnadu_achievement.png',
            ),
          ],
          fileNameOverrides: const ['balnadu_achievement.png'],
          text: 'share_card_message'.trParams({
            'name': childName,
            'score': '$score',
            'total': '$total',
          }),
          subject: 'share_card_heading'.tr,
          title: 'share_card_heading'.tr,
          // Browsers without Web Share support should still give the child a
          // useful result: download the image, or open a pre-filled email.
          downloadFallbackEnabled: true,
          mailToFallbackEnabled: true,
        ),
      );
    } catch (error, stackTrace) {
      // Sharing is a nice-to-have; a failure here should never take down the
      // results screen the child just earned.
      debugPrint('[ShareService] share failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      _showFailure();
    }
  }

  static Future<void> _shareWebResult({
    required String childName,
    required int score,
    required int total,
  }) {
    return SharePlus.instance.share(
      ShareParams(
        text: 'share_card_message'.trParams({
          'name': childName,
          'score': '$score',
          'total': '$total',
        }),
        subject: 'share_card_heading'.tr,
        title: 'share_card_heading'.tr,
        // On a browser without the Web Share API, share_plus opens a
        // pre-filled email instead of reporting a failed share.
        mailToFallbackEnabled: true,
      ),
    );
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

  static Future<Uint8List> _renderCard(
    BuildContext context,
    Widget card,
  ) async {
    // Use the Results screen's live context rather than Get.context: during a
    // route transition Get.context may refer to a stale overlay (or be null),
    // which made card generation fail before an OverlayEntry was inserted.
    final overlay = Navigator.maybeOf(context, rootNavigator: true)?.overlay;
    if (overlay == null) {
      throw StateError('No root Navigator overlay available for share card');
    }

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
      // Let it lay out and paint before capturing. The first frame after an
      // OverlayEntry insertion can still be in the layout phase, especially
      // on a cold start while GoogleFonts resolves its fallback.
      RenderRepaintBoundary? boundary;
      for (var i = 0; i < 12; i++) {
        await WidgetsBinding.instance.endOfFrame;
        boundary =
            boundaryKey.currentContext?.findRenderObject()
                as RenderRepaintBoundary?;
        if (boundary != null &&
            boundary.attached &&
            boundary.hasSize &&
            !boundary.debugNeedsLayout &&
            !boundary.debugNeedsPaint) {
          break;
        }
        await Future.delayed(const Duration(milliseconds: 32));
      }
      if (boundary == null ||
          !boundary.attached ||
          !boundary.hasSize ||
          boundary.debugNeedsLayout ||
          boundary.debugNeedsPaint) {
        throw StateError('Share card was not laid out and painted in time');
      }

      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null || data.lengthInBytes == 0) {
        throw StateError('Share card PNG encoding returned no bytes');
      }
      return data.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }
}
