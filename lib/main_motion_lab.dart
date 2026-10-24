import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dev/motion_lab/motion_lab.dart';

/// Explicit developer target only; the normal app never imports this file.
void main() {
  if (!kDebugMode) {
    throw UnsupportedError(
      'Balnadu Motion Lab is available in debug builds only.',
    );
  }
  runApp(const BalnaduMotionLab());
}
