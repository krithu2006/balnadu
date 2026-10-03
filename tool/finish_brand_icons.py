"""Compatibility entry point; the icon workflow now uses Dart, without Pillow.

Prefer: dart run tool/regenerate_brand_icons.dart
This legacy command reruns the complete pipeline to avoid stale derived inputs.
"""
from pathlib import Path
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
dart = shutil.which('dart')
if not dart:
    raise SystemExit('Dart not found. Add the Flutter bin directory to PATH.')
sys.exit(subprocess.call([dart, 'run', 'tool/regenerate_brand_icons.dart'], cwd=root))
