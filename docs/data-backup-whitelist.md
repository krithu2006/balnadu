# Balnadu backup data whitelist (schema version 1)

Backups contain only the active child's portable progress and selected app preferences. `lib/services/backup_service.dart` validates the versioned JSON envelope before any restore starts.

Included progress: child display name and preset avatar ID; quiz results; reader and comic resume positions; current and longest streak, last-opened date, opened and reader-activity dates; cumulative, daily, per-story, story-reader and comic-reader reading time; completed comic/page counts and language counts; earned badge IDs and dates, pinned badge IDs, time-of-day achievements; completed languages, glossary words learned, and perfect-score count.

Included preferences: reader text size, line spacing, dyslexia font, narration enabled/autoplay/voice/rate/pitch, daily reminder enabled/time, streak warning, badge and new-story notification preferences, appearance mode, selected color theme, and app language.

Excluded: parent PIN, PIN/recovery answers and all secure-storage values; parent-zone limits/quiet hours/language lock; authentication or temporary unlock state; profile registry and other child profiles; avatar photo bytes or device-specific photo paths; notification delivery/scheduling caches; cached share images, APKs, other app files and bundled assets; temporary UI state.

Restore replaces the backed-up keys for the currently active profile. It does not create additional profiles or infer missing history. `appVersion` is informational; compatibility is governed by `backupVersion`.
