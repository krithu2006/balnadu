import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../models/story.dart';
import '../models/story_chapter.dart';
import '../models/story_page.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/chapter_complete_toast.dart';
import '../widgets/decorations.dart';
import '../widgets/glossary_text.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

class ReaderController extends GetxController {
  final String storyId;

  ReaderController(this.storyId);

  final PageFlipViewController flipController = PageFlipViewController();
  final RxInt currentPage = 0.obs;

  /// Chapter number of each page, indexed like [Story.pages], and how many
  /// chapters there are. Chapter *numbers*
  /// are locale-independent, so this survives a language toggle unchanged.
  List<int> pageChapters = const [];
  int chapterCount = 0;

  /// Chapter number whose completion toast is currently showing, or null.
  /// Purely an announcement — nothing in the reading flow waits on it.
  final RxnInt chapterCompleteToast = RxnInt();

  /// Chapters already announced this session, so flipping back and forth
  /// across a boundary doesn't re-fire the same toast.
  final Set<int> _announcedChapters = {};

  Timer? _toastTimer;

  /// Scene the reader opens on — the furthest one previously reached.
  late final int initialPage;

  /// Set by the screen: where to go once the last scene is read.
  VoidCallback? onStoryFinished;

  DateTime? _openedAt;
  Worker? _narrationWorker;
  Worker? _languageWorker;

  final FlutterTts _tts = FlutterTts();
  final RxBool isNarrating = false.obs;

  /// Current karaoke ranges in the displayed (unsanitized) page text.
  /// Null is also the graceful fallback when a platform gives no usable
  /// progress callbacks or the offsets cannot be mapped safely.
  final Rxn<NarrationHighlight> narrationHighlight = Rxn<NarrationHighlight>();
  int _narrationRequest = 0;
  int? _activeTtsRequest;
  String? _activeTtsText;
  String? _activeTtsLocale;
  bool _utteranceStarted = false;
  bool _preferredVoiceActive = false;
  bool _fallbackAttempted = false;
  final Map<String, NarrationVoiceSelection?> _voiceCache = {};
  String? _activeDisplayedText;
  String? _activeSpokenText;
  List<_SpokenWordMap> _spokenWordMap = const [];
  Timer? _karaokeLeadTimer;
  DateTime? _lastProgressAt;
  final List<int> _recentProgressGaps = [];
  int _lastMappedTokenIndex = -1;
  int _unreliableProgressStrikes = 0;
  bool _sentenceOnlyKaraoke = false;
  bool _nonLatinKaraoke = false;

  SettingsService get _settings => Get.find<SettingsService>();
  ProgressService get _progress => Get.find<ProgressService>();

  String get _currentPageText =>
      localizedNarrationTextFor(storyId, currentPage.value);

  /// Resolves prose from the active locale at the moment speech starts.
  /// Keeping this independent of the last widget build prevents a rapid
  /// language switch followed by a tap from pairing stale text with the new
  /// locale's voice.
  static String localizedNarrationTextFor(String storyId, int pageIndex) {
    final pages = storyForId(storyId).pages;
    if (pageIndex < 0 || pageIndex >= pages.length) return '';
    return pages[pageIndex].text;
  }

  static String ttsLocaleFor(Locale locale) => switch (locale.languageCode) {
    'hi' => 'hi-IN',
    'kn' => 'kn-IN',
    _ => 'en-US',
  };

  int get pageCount => pageChapters.length;

  /// Announces the chapter left behind when a page turn crosses a chapter
  /// boundary. Called after the turn, so the toast rides in over the first
  /// scene of the *next* chapter rather than gating the way into it.
  ///
  /// Deliberately compares the chapter either side of the move rather than
  /// assuming a single-page step, and stays quiet when the reader is going
  /// backwards to re-read.
  void _maybeAnnounceChapterComplete(int from, int to) {
    if (to <= from) return;
    if (from < 0 || to >= pageChapters.length) return;
    final completed = pageChapters[from];
    if (completed == pageChapters[to]) return;
    if (!_announcedChapters.add(completed)) return;

    chapterCompleteToast.value = completed;
    _toastTimer?.cancel();
    _toastTimer = Timer(ChapterCompleteToast.visibleDuration, () {
      chapterCompleteToast.value = null;
    });
  }

  /// The story has been read through — drop the resume point so the Home
  /// card offers a fresh read again, then move on to the final quiz. The
  /// last chapter deliberately gets no completion toast: the quiz is the
  /// transition, and a toast would flash past on the way out.
  void finishStory() {
    _toastTimer?.cancel();
    chapterCompleteToast.value = null;
    _progress.clearReaderPosition(storyId);
    onStoryFinished?.call();
  }

  @override
  void onInit() {
    super.onInit();
    _openedAt = DateTime.now();
    initialPage = Get.find<ProgressService>().readerPosition(storyId);
    currentPage.value = initialPage;

    // Turning narration off mid-read should silence playback immediately,
    // not just hide the button.
    _narrationWorker = ever<bool>(_settings.audioNarrationEnabled, (enabled) {
      if (!enabled) unawaited(stopNarration());
    });
    _languageWorker = ever<Locale>(
      Get.find<LanguageService>().currentLocale,
      (_) => unawaited(stopNarration()),
    );

    _ttsLog('handlers initialized; platform=${kIsWeb ? 'web' : 'native'}');
    _tts.setStartHandler(() {
      _ttsLog('start callback; request=$_activeTtsRequest');
      _utteranceStarted = true;
      isNarrating.value = true;
    });
    _tts.setCompletionHandler(() {
      _ttsLog('completion callback; request=$_activeTtsRequest');
      _clearActiveUtterance();
    });
    _tts.setCancelHandler(() {
      _ttsLog('cancel callback; request=$_activeTtsRequest');
      _clearActiveUtterance();
    });
    _tts.setErrorHandler((error) => _handleTtsError(error));
    _tts.setProgressHandler((_, start, end, word) {
      _handleTtsProgress(start, end, word);
    });

    // Deferred to post-frame: onInit runs mid-build (as part of Get.put
    // inside StoryReaderScreen's constructor), and a badge unlock here would
    // try to show a dialog before the overlay exists yet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<ProgressService>().recordStoryOpened();
      _maybeAutoplay();
    });
  }

  @override
  void onClose() {
    _toastTimer?.cancel();
    _narrationWorker?.dispose();
    _languageWorker?.dispose();
    unawaited(stopNarration());
    final opened = _openedAt;
    if (opened != null) {
      Get.find<ProgressService>().addReadingTime(
        DateTime.now().difference(opened),
        storyId: storyId,
        kind: ReadingTimeKind.story,
      );
    }
    super.onClose();
  }

  void onPageChanged(int index) {
    final previous = currentPage.value;
    currentPage.value = index;
    narrationHighlight.value = null;
    _progress.saveReaderPosition(storyId, index);
    unawaited(_restartNarrationForPage());
    _maybeAnnounceChapterComplete(previous, index);
  }

  Future<void> _restartNarrationForPage() async {
    await stopNarration();
    _maybeAutoplay();
  }

  void _maybeAutoplay() {
    if (!_settings.audioNarrationEnabled.value) return;
    if (!_settings.autoplayNarration.value) return;
    unawaited(_speakCurrentPage());
  }

  /// Reads the visible page from the beginning, or stops immediately when
  /// the button is tapped a second time. Completion deliberately leaves the
  /// reader on the same page; children remain in control of page turns.
  Future<void> toggleNarration() async {
    if (isNarrating.value) {
      await stopNarration();
      return;
    }
    await _speakCurrentPage();
  }

  Future<void> stopNarration() async {
    _narrationRequest++;
    _ttsLog('stop requested; generation=$_narrationRequest');
    _clearActiveUtterance();
    narrationHighlight.value = null;
    try {
      await _tts.stop();
    } catch (error) {
      _ttsLog('stop failed: $error');
      // A missing platform TTS implementation must never close the reader.
    } finally {
      isNarrating.value = false;
    }
  }

  Future<void> _speakCurrentPage() async {
    final appLocale = Get.find<LanguageService>().currentLocale.value;
    final displayedText = _currentPageText.trim();
    if (displayedText.isEmpty) return;
    final text = sanitizeNarrationText(displayedText);
    if (text.isEmpty) return;
    final request = ++_narrationRequest;
    _activeDisplayedText = displayedText;
    _activeSpokenText = text;
    _spokenWordMap = _buildSpokenWordMap(displayedText, text);
    _resetKaraokeTracking(
      isNonLatin:
          appLocale.languageCode == 'hi' || appLocale.languageCode == 'kn',
    );
    narrationHighlight.value = null;

    final locale = ttsLocaleFor(appLocale);
    final genderPreference = _settings.narrationVoiceGender.value;
    final savedRate = _settings.narrationSpeechRate.value;
    final appliedRate = speechRateForPlatform(savedRate, isWeb: kIsWeb);
    final pitch = _settings.narrationPitch.value;
    _ttsLog(
      'speak requested; request=$request story=$storyId page=${currentPage.value + 1} '
      'appLocale=${appLocale.toLanguageTag()} ttsLocale=$locale '
      'gender=${genderPreference.name} savedRate=$savedRate '
      'appliedRate=$appliedRate pitch=$pitch',
    );
    _ttsLog('text before=${jsonEncode(displayedText)}');
    _ttsLog('text after=${jsonEncode(text)}');
    try {
      await _tts.stop();
      if (request != _narrationRequest) return;
      isNarrating.value = true;
      // Resolve a locale-matching voice before speaking. This prevents an
      // engine from silently retaining the previous language when a locale
      // switch or language configuration fails.
      final voiceSelection = await _preferredVoice(locale, genderPreference);
      final preferredVoice = voiceSelection?.voice;
      _ttsLog('voice lookup result for $locale: $voiceSelection');
      if (request != _narrationRequest) return;
      if (genderPreference == NarrationVoiceGender.female &&
          (voiceSelection == null || !voiceSelection.matchesGenderPreference)) {
        _showFemaleVoiceFallback();
      }

      dynamic languageResult;
      var languageConfigured = false;
      try {
        languageResult = await _tts.setLanguage(locale);
        // flutter_tts_web always returns 1 even when it found no matching
        // browser voice. On web, only a successfully selected matching voice
        // proves that the requested language is actually configured.
        languageConfigured =
            !kIsWeb && (languageResult == 1 || languageResult == true);
        _ttsLog(
          'setLanguage locale=$locale returned=$languageResult '
          'accepted=$languageConfigured',
        );
      } catch (error) {
        _ttsLog('setLanguage locale=$locale threw: $error');
      }

      var selectedPreferredVoice = false;
      if (preferredVoice != null) {
        try {
          final voiceResult = await _tts.setVoice(preferredVoice);
          // flutter_tts_web applies the voice but returns void/null.
          selectedPreferredVoice = kIsWeb
              ? voiceResult == null || voiceResult == 1
              : voiceResult == 1 || voiceResult == true;
          _ttsLog(
            'setVoice returned $voiceResult (${voiceResult.runtimeType}); '
            'selected=$selectedPreferredVoice',
          );
        } catch (error) {
          _ttsLog('setVoice failed, using engine default: $error');
          // Continue with the engine-selected fallback voice.
        }
      }

      // Never let a rejected locale silently reuse the previous utterance's
      // voice. A successfully selected locale-matching voice is sufficient;
      // otherwise this device genuinely cannot narrate the active language.
      if (!languageConfigured && !selectedPreferredVoice) {
        _ttsLog(
          'no valid locale configuration or matching voice for $locale; '
          'aborting before speak',
        );
        _clearActiveUtterance();
        _showVoiceUnavailable();
        return;
      }

      try {
        await _tts.setSpeechRate(appliedRate);
        await _tts.setPitch(pitch);
        await _tts.setVolume(1.0);
        _ttsLog(
          'speak-time tuning appliedRate=$appliedRate pitch=$pitch volume=1.0',
        );
      } catch (error) {
        _ttsLog('rate/pitch/volume configuration failed: $error');
        // Non-critical tuning must not prevent the engine from speaking.
      }
      if (request != _narrationRequest) return;

      _activeTtsRequest = request;
      _activeTtsText = text;
      _activeTtsLocale = locale;
      _utteranceStarted = false;
      _preferredVoiceActive = selectedPreferredVoice;
      _fallbackAttempted = false;
      final result = await _tts.speak(text);
      _ttsLog(
        'speak returned $result (${result.runtimeType}); '
        'accepted=${speakResultWasAccepted(result, isWeb: kIsWeb)}',
      );
      if (!speakResultWasAccepted(result, isWeb: kIsWeb) &&
          request == _narrationRequest) {
        await _confirmSpeechDidNotStart(request);
      }
    } catch (error) {
      _ttsLog('speak setup/invocation threw: $error');
      if (request == _narrationRequest) {
        _clearActiveUtterance();
        _showVoiceUnavailable();
      }
    }
  }

  void _handleTtsProgress(int start, int end, String word) {
    final displayed = _activeDisplayedText;
    final spoken = _activeSpokenText;
    if (_activeTtsRequest == null ||
        displayed == null ||
        spoken == null ||
        _spokenWordMap.isEmpty) {
      return;
    }
    if (start < 0 || end <= start) {
      _handleUnusableProgress();
      return;
    }
    final tokenIndex = _tokenIndexForProgress(
      _spokenWordMap,
      spoken,
      start,
      end,
      word,
      previousTokenIndex: _lastMappedTokenIndex,
    );
    if (tokenIndex < 0) {
      _handleUnusableProgress();
      return;
    }
    _karaokeLeadTimer?.cancel();
    _recordProgressTiming(tokenIndex);
    _lastMappedTokenIndex = tokenIndex;
    _publishHighlight(tokenIndex, sentenceOnly: _sentenceOnlyKaraoke);
    _scheduleNonLatinLead(tokenIndex);
  }

  void _publishHighlight(int tokenIndex, {required bool sentenceOnly}) {
    final displayed = _activeDisplayedText;
    if (displayed == null ||
        tokenIndex < 0 ||
        tokenIndex >= _spokenWordMap.length) {
      return;
    }
    final token = _spokenWordMap[tokenIndex];
    final sentence = _sentenceBounds(displayed, token.displayStart);
    narrationHighlight.value = NarrationHighlight(
      pageIndex: currentPage.value,
      sentenceStart: sentence.$1,
      sentenceEnd: sentence.$2,
      wordStart: sentenceOnly ? null : token.displayStart,
      wordEnd: sentenceOnly ? null : token.displayEnd,
    );
  }

  void _handleUnusableProgress() {
    if (!_nonLatinKaraoke) {
      _disableKaraoke();
      return;
    }
    _unreliableProgressStrikes += 2;
    if (_unreliableProgressStrikes >= 3) {
      _enableSentenceOnlyKaraoke('unmappable Unicode word boundaries');
    }
  }

  void _recordProgressTiming(int tokenIndex) {
    final now = DateTime.now();
    final previousAt = _lastProgressAt;
    final previousToken = _lastMappedTokenIndex;
    _lastProgressAt = now;
    if (!_nonLatinKaraoke ||
        previousAt == null ||
        tokenIndex <= previousToken) {
      return;
    }

    final gap = now.difference(previousAt).inMilliseconds;
    _recentProgressGaps.add(gap);
    if (_recentProgressGaps.length > 6) _recentProgressGaps.removeAt(0);
    final orderedGaps = [..._recentProgressGaps]..sort();
    final medianGap = orderedGaps[orderedGaps.length ~/ 2];
    final irregularGap =
        orderedGaps.length >= 4 && gap > 1100 && gap > medianGap * 2.4;

    // Sentence pauses are naturally longer, so one slow callback is not
    // enough to downgrade. Missing multiple words or three persistently late
    // boundaries is strong evidence that this engine's timings are unusable.
    if (tokenIndex - previousToken > 2) {
      _unreliableProgressStrikes += 2;
    } else if (gap > 1600 || irregularGap) {
      _unreliableProgressStrikes++;
    } else if (gap < 1100 && _unreliableProgressStrikes > 0) {
      _unreliableProgressStrikes--;
    }

    if (_unreliableProgressStrikes >= 3) {
      _enableSentenceOnlyKaraoke('late or skipped word boundaries');
    }
  }

  void _scheduleNonLatinLead(int tokenIndex) {
    if (!_nonLatinKaraoke ||
        _sentenceOnlyKaraoke ||
        _recentProgressGaps.length < 2 ||
        tokenIndex + 1 >= _spokenWordMap.length) {
      return;
    }
    final displayed = _activeDisplayedText;
    if (displayed == null) return;
    final current = _spokenWordMap[tokenIndex];
    final next = _spokenWordMap[tokenIndex + 1];
    // Never predict across a sentence pause; those durations vary too much.
    if (_sentenceBounds(displayed, current.displayStart).$1 !=
        _sentenceBounds(displayed, next.displayStart).$1) {
      return;
    }

    final sorted = [..._recentProgressGaps]..sort();
    final median = sorted[sorted.length ~/ 2];
    if (median < 220 || median > 1200) return;
    final delay = (median - 90).clamp(180, 750);
    final request = _activeTtsRequest;
    _karaokeLeadTimer = Timer(Duration(milliseconds: delay), () {
      if (request == null ||
          request != _activeTtsRequest ||
          _sentenceOnlyKaraoke ||
          _lastMappedTokenIndex != tokenIndex) {
        return;
      }
      _publishHighlight(tokenIndex + 1, sentenceOnly: false);
    });
  }

  void _enableSentenceOnlyKaraoke(String reason) {
    if (_sentenceOnlyKaraoke) return;
    _sentenceOnlyKaraoke = true;
    _karaokeLeadTimer?.cancel();
    _ttsLog('karaoke switched to sentence-only: $reason');
    if (_lastMappedTokenIndex >= 0) {
      _publishHighlight(_lastMappedTokenIndex, sentenceOnly: true);
    }
  }

  void _resetKaraokeTracking({required bool isNonLatin}) {
    _karaokeLeadTimer?.cancel();
    _lastProgressAt = null;
    _recentProgressGaps.clear();
    _lastMappedTokenIndex = -1;
    _unreliableProgressStrikes = 0;
    _sentenceOnlyKaraoke = false;
    _nonLatinKaraoke = isNonLatin;
  }

  void _disableKaraoke() {
    _karaokeLeadTimer?.cancel();
    _spokenWordMap = const [];
    narrationHighlight.value = null;
  }

  static List<_SpokenWordMap> _buildSpokenWordMap(
    String displayed,
    String spoken,
  ) {
    final displayedWords = _wordMatches(displayed);
    final spokenWords = _wordMatches(spoken);
    if (displayedWords.length != spokenWords.length) return const [];
    final mapped = <_SpokenWordMap>[];
    for (var i = 0; i < spokenWords.length; i++) {
      final displayWord = displayed.substring(
        displayedWords[i].start,
        displayedWords[i].end,
      );
      final spokenWord = spoken.substring(
        spokenWords[i].start,
        spokenWords[i].end,
      );
      if (_normalizeWord(displayWord) != _normalizeWord(spokenWord)) {
        return const [];
      }
      mapped.add(
        _SpokenWordMap(
          spokenStart: spokenWords[i].start,
          spokenEnd: spokenWords[i].end,
          spokenRuneStart: _runeOffset(spoken, spokenWords[i].start),
          spokenRuneEnd: _runeOffset(spoken, spokenWords[i].end),
          spokenGraphemeStart: _graphemeOffset(spoken, spokenWords[i].start),
          spokenGraphemeEnd: _graphemeOffset(spoken, spokenWords[i].end),
          displayStart: displayedWords[i].start,
          displayEnd: displayedWords[i].end,
        ),
      );
    }
    return mapped;
  }

  static final RegExp _narrationWordPattern = RegExp(
    // Keep Indic combining marks with their base word, while excluding the
    // Devanagari danda sentence marks (U+0964/U+0965).
    r'[A-Za-z0-9\u0900-\u0963\u0966-\u097F\u0C80-\u0CFF\u200C\u200D]+',
  );

  static List<Match> _wordMatches(String text) =>
      _narrationWordPattern.allMatches(text).toList(growable: false);

  static String _wordToken(String word) {
    final match = _narrationWordPattern.firstMatch(word);
    return match?.group(0) ?? '';
  }

  static String _normalizeWord(String word) => word.toLowerCase();

  static int _runeOffset(String text, int codeUnitOffset) =>
      text.substring(0, codeUnitOffset).runes.length;

  static int _graphemeOffset(String text, int codeUnitOffset) =>
      text.substring(0, codeUnitOffset).characters.length;

  static int _tokenIndexForProgress(
    List<_SpokenWordMap> map,
    String spoken,
    int start,
    int end,
    String callbackWord, {
    int previousTokenIndex = -1,
  }) {
    final normalizedCallback = _normalizeWord(_wordToken(callbackWord));
    bool callbackMatches(int index) {
      if (normalizedCallback.isEmpty) return true;
      final token = map[index];
      return _normalizeWord(
            spoken.substring(token.spokenStart, token.spokenEnd),
          ) ==
          normalizedCallback;
    }

    final candidates = <int>{};
    for (var i = 0; i < map.length; i++) {
      final token = map[i];
      if ((start < token.spokenEnd && end > token.spokenStart) ||
          (start < token.spokenRuneEnd && end > token.spokenRuneStart) ||
          (start < token.spokenGraphemeEnd &&
              end > token.spokenGraphemeStart)) {
        candidates.add(i);
      }
    }
    for (final candidate in candidates) {
      if (callbackMatches(candidate)) return candidate;
    }

    // Some engines expose a trustworthy callback word but offsets in an
    // undocumented coordinate system. Resolve that word near the last known
    // boundary rather than ever highlighting a mismatched token.
    if (normalizedCallback.isNotEmpty) {
      final matching = <int>[
        for (var i = 0; i < map.length; i++)
          if (callbackMatches(i)) i,
      ];
      for (final index in matching) {
        if (index >= previousTokenIndex) return index;
      }
    }
    return -1;
  }

  @visibleForTesting
  static (int, int)? displayedWordRangeForProgress({
    required String displayed,
    required String spoken,
    required int start,
    required int end,
    required String word,
  }) {
    final map = _buildSpokenWordMap(displayed, spoken);
    final index = _tokenIndexForProgress(map, spoken, start, end, word);
    if (index < 0) return null;
    return (map[index].displayStart, map[index].displayEnd);
  }

  static (int, int) _sentenceBounds(String text, int position) {
    final terminator = RegExp(r'[.!?।॥！？]');
    var start = 0;
    for (var i = position - 1; i >= 0; i--) {
      if (terminator.hasMatch(text[i])) {
        start = i + 1;
        break;
      }
    }
    while (start < text.length && text[start].trim().isEmpty) {
      start++;
    }
    var end = text.length;
    for (var i = position; i < text.length; i++) {
      if (terminator.hasMatch(text[i])) {
        end = i + 1;
        break;
      }
    }
    return (start, end);
  }

  Future<NarrationVoiceSelection?> _preferredVoice(
    String locale,
    NarrationVoiceGender genderPreference,
  ) async {
    final cacheKey = '$locale:${genderPreference.name}';
    if (_voiceCache.containsKey(cacheKey)) return _voiceCache[cacheKey];
    NarrationVoiceSelection? selected;
    try {
      // Browser voice lists commonly arrive shortly after page load. Retry a
      // genuinely empty inventory instead of retaining the previous locale's
      // voice or declaring the language unavailable on the first tap.
      for (var attempt = 1; attempt <= 3 && selected == null; attempt++) {
        final rawVoices = await _tts.getVoices.timeout(
          const Duration(milliseconds: 900),
        );
        if (rawVoices is Iterable) {
          selected = voiceSelectionFor(
            rawVoices,
            locale,
            genderPreference: genderPreference,
          );
          _ttsLog(
            'voice inventory attempt=$attempt total=${rawVoices.length} '
            'locale=$locale selected=$selected',
          );
        }
        if (selected == null && attempt < 3) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    } catch (error) {
      _ttsLog('getVoices failed/timed out for $locale: $error');
      // Voice enumeration is optional; the engine default remains usable.
    }
    if (selected != null) _voiceCache[cacheKey] = selected;
    return selected;
  }

  /// Picks the best locale match exposed by the platform. Android supplies
  /// quality/network metadata, while Apple platforms may also supply gender
  /// and enhanced/premium quality. Female is only a tie-breaker when that
  /// metadata exists; Android does not expose reliable voice gender.
  static Map<String, String>? preferredVoiceFor(
    Iterable<dynamic> rawVoices,
    String locale, {
    NarrationVoiceGender? genderPreference,
  }) => voiceSelectionFor(
    rawVoices,
    locale,
    genderPreference: genderPreference,
  )?.voice;

  /// Finds a locale voice and records whether a requested gender could be
  /// positively identified. Android commonly omits gender metadata, so names
  /// are only best-effort hints and the engine's locale default remains the
  /// fallback when no matching voice can be proven available.
  static NarrationVoiceSelection? voiceSelectionFor(
    Iterable<dynamic> rawVoices,
    String locale, {
    NarrationVoiceGender? genderPreference,
  }) {
    final target = _normalizeTtsLocale(locale);
    final targetLanguage = target.split('-').first;
    Map<String, String>? best;
    Map<String, String>? bestGenderMatch;
    var bestScore = -100000;
    var bestGenderScore = -100000;

    for (final raw in rawVoices) {
      if (raw is! Map) continue;
      final name = raw['name']?.toString();
      final voiceLocale = raw['locale']?.toString();
      if (name == null || voiceLocale == null) continue;
      final normalizedLocale = _normalizeTtsLocale(voiceLocale);
      if (normalizedLocale.split('-').first != targetLanguage) continue;

      final values = <String, String>{
        for (final entry in raw.entries)
          if (entry.key != null && entry.value != null)
            entry.key.toString(): entry.value.toString(),
      };
      final searchable =
          '${values['name']} ${values['quality']} '
                  '${values['features']}'
              .toLowerCase();
      var score = normalizedLocale == target ? 160 : 12;
      score += switch (values['quality']?.toLowerCase()) {
        'very high' || 'premium' => 70,
        'high' || 'enhanced' => 50,
        'normal' || 'default' => 20,
        'low' => -10,
        'very low' => -25,
        _ => 0,
      };
      // A network-required voice can disappear or stall after selection. A
      // locally installed voice is the reliable default for read-aloud; a
      // network voice remains eligible only when no stronger local match is
      // available.
      final networkRequired =
          values['network_required'] == '1' ||
          values['network_required']?.toLowerCase() == 'true';
      score += networkRequired ? -100 : 150;
      score += switch (values['latency']?.toLowerCase()) {
        'very low' => 30,
        'low' => 20,
        'normal' => 5,
        'high' => -20,
        'very high' => -35,
        _ => 0,
      };
      if (searchable.contains('premium')) score += 65;
      if (searchable.contains('enhanced')) score += 55;
      if (searchable.contains('neural') || searchable.contains('wavenet')) {
        score += 60;
      }
      if (searchable.contains('network')) score -= 35;
      if (searchable.contains('natural')) score += 35;
      final genderHint = _voiceGenderHint(values, searchable);
      if (genderPreference != null && genderHint != null) {
        score += genderHint == genderPreference ? 110 : -90;
      }
      if (searchable.contains('compact') || searchable.contains('very low')) {
        score -= 25;
      }

      if (score > bestScore) {
        bestScore = score;
        best = {'name': name, 'locale': voiceLocale};
      }
      if (genderPreference != null &&
          genderHint == genderPreference &&
          score > bestGenderScore) {
        bestGenderScore = score;
        bestGenderMatch = {'name': name, 'locale': voiceLocale};
      }
    }
    final selected = bestGenderMatch ?? best;
    if (selected == null) return null;
    return NarrationVoiceSelection(
      voice: selected,
      matchesGenderPreference:
          genderPreference == null || bestGenderMatch != null,
    );
  }

  static String _normalizeTtsLocale(String locale) =>
      locale.replaceAll('_', '-').toLowerCase();

  /// flutter_tts forwards rate directly to Web Speech, whose normal speed is
  /// 1.0. Native flutter_tts engines use the package's established 0–1 scale,
  /// where 0.5 is the normal baseline exposed by Settings.
  static double speechRateForPlatform(
    double savedRate, {
    required bool isWeb,
  }) => isWeb ? (savedRate * 2).clamp(.7, 1.4) : savedRate;

  static NarrationVoiceGender? _voiceGenderHint(
    Map<String, String> values,
    String searchable,
  ) {
    final metadata = values['gender']?.toLowerCase();
    if (metadata == 'female') return NarrationVoiceGender.female;
    if (metadata == 'male') return NarrationVoiceGender.male;
    if (searchable.contains('female') ||
        searchable.contains('woman') ||
        searchable.contains('feminine') ||
        RegExp(
          r'\b(samantha|victoria|ava|allison|susan|karen|moira|tessa|veena|lekha|zira|hazel)\b',
        ).hasMatch(searchable)) {
      return NarrationVoiceGender.female;
    }
    if (RegExp(r'(^|[-_ .])male($|[-_ .])').hasMatch(searchable) ||
        searchable.contains('man voice') ||
        searchable.contains('masculine')) {
      return NarrationVoiceGender.male;
    }
    return null;
  }

  void _showFemaleVoiceFallback() {
    Get.snackbar(
      'settings_female_voice_unavailable'.tr,
      'settings_female_voice_unavailable_hint'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
      duration: const Duration(seconds: 3),
    );
  }

  /// Cleans only the temporary copy sent to the speech engine. Displayed
  /// prose and story data remain untouched.
  ///
  /// Quote marks around dialogue are removed, while apostrophes inside words
  /// (including English, Hindi, and Kannada words) are preserved. Repeated
  /// punctuation is reduced to one natural pause without changing ordinary
  /// sentence punctuation.
  static String sanitizeNarrationText(String source) {
    const quotationMarks = <String>{
      '"',
      '“',
      '”',
      '„',
      '‟',
      '«',
      '»',
      '‹',
      '›',
      "'",
      '‘',
      '’',
      '‚',
      '‛',
    };
    final wordCharacter = RegExp(r'[A-Za-z0-9\u0900-\u097F\u0C80-\u0CFF]');
    final characters = source.characters.toList(growable: false);
    final cleaned = StringBuffer();

    for (var i = 0; i < characters.length; i++) {
      final character = characters[i];
      if (!quotationMarks.contains(character)) {
        cleaned.write(character);
        continue;
      }

      final isSingleQuote =
          character == "'" ||
          character == '‘' ||
          character == '’' ||
          character == '‚' ||
          character == '‛';
      final previous = i > 0 ? characters[i - 1] : '';
      final next = i + 1 < characters.length ? characters[i + 1] : '';
      final isApostropheInsideWord =
          isSingleQuote &&
          wordCharacter.hasMatch(previous) &&
          wordCharacter.hasMatch(next);
      if (isApostropheInsideWord) cleaned.write(character);
    }

    return cleaned
        .toString()
        .replaceAll(RegExp(r'\.{2,}|…+'), '.')
        .replaceAll(RegExp(r',{2,}'), ',')
        .replaceAll(RegExp(r'\?{2,}'), '?')
        .replaceAll(RegExp(r'!{2,}'), '!')
        .replaceAll(RegExp(r'\.\s*\.+'), '.')
        .replaceAll(RegExp(r'\s+([,.!?])'), r'$1')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Web's plugin queues speech successfully but returns null; native
  /// implementations use 1 for success. Keep this rule explicit and tested
  /// so a valid web utterance never enters the failure timer again.
  static bool speakResultWasAccepted(dynamic result, {required bool isWeb}) =>
      isWeb ? result == null || result == 1 : result == 1;

  void _handleTtsError(dynamic error) {
    final request = _activeTtsRequest;
    _ttsLog(
      'error callback; request=$request current=$_narrationRequest '
      'started=$_utteranceStarted preferred=$_preferredVoiceActive '
      'fallback=$_fallbackAttempted error=$error',
    );
    if (request == null || request != _narrationRequest) return;

    if (!_utteranceStarted && _preferredVoiceActive && !_fallbackAttempted) {
      _fallbackAttempted = true;
      _ttsLog('preferred voice failed before start; retrying engine default');
      unawaited(_retryWithDefaultVoice(request));
      return;
    }

    final neverProducedAudio = !_utteranceStarted;
    _clearActiveUtterance();
    if (neverProducedAudio) _showVoiceUnavailable();
  }

  Future<void> _retryWithDefaultVoice(int request) async {
    final text = _activeTtsText;
    final locale = _activeTtsLocale;
    if (text == null || locale == null || request != _narrationRequest) return;
    try {
      var languageConfigured = false;
      try {
        final result = await _tts.setLanguage(locale);
        languageConfigured = result == 1 || result == true;
        _ttsLog(
          'fallback setLanguage locale=$locale returned=$result '
          'accepted=$languageConfigured',
        );
      } catch (error) {
        _ttsLog('fallback language configuration failed: $error');
      }
      if (!languageConfigured) {
        _ttsLog('fallback aborted; refusing a mismatched default voice');
        if (request == _narrationRequest) {
          _clearActiveUtterance();
          _showVoiceUnavailable();
        }
        return;
      }
      if (request != _narrationRequest) return;
      _preferredVoiceActive = false;
      _utteranceStarted = false;
      final result = await _tts.speak(text);
      _ttsLog(
        'default-voice speak returned $result (${result.runtimeType}); '
        'accepted=${speakResultWasAccepted(result, isWeb: kIsWeb)}',
      );
      if (!speakResultWasAccepted(result, isWeb: kIsWeb) &&
          request == _narrationRequest) {
        await _confirmSpeechDidNotStart(request);
      }
    } catch (error) {
      _ttsLog('default-voice speak threw: $error');
      if (request == _narrationRequest) {
        _clearActiveUtterance();
        _showVoiceUnavailable();
      }
    }
  }

  void _clearActiveUtterance() {
    _karaokeLeadTimer?.cancel();
    isNarrating.value = false;
    _activeTtsRequest = null;
    _activeTtsText = null;
    _activeTtsLocale = null;
    _utteranceStarted = false;
    _preferredVoiceActive = false;
    _fallbackAttempted = false;
    _activeDisplayedText = null;
    _activeSpokenText = null;
    _spokenWordMap = const [];
    _resetKaraokeTracking(isNonLatin: false);
    narrationHighlight.value = null;
  }

  Future<void> _confirmSpeechDidNotStart(int request) async {
    // A few engines return a non-success value while asynchronously queuing
    // an utterance that starts moments later. Give the start callback a fair
    // window before concluding that no audio can be produced.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (request != _narrationRequest ||
        _activeTtsRequest != request ||
        _utteranceStarted) {
      return;
    }
    _ttsLog('no start callback after rejected native speak result');
    _clearActiveUtterance();
    _showVoiceUnavailable();
  }

  void _showVoiceUnavailable() {
    _ttsLog('showing narration unavailable');
    isNarrating.value = false;
    Get.snackbar(
      'narration_unavailable_title'.tr,
      'narration_unavailable_message'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
      duration: const Duration(seconds: 2),
    );
  }

  void _ttsLog(String message) {
    if (kDebugMode) debugPrint('StoryTTS: $message');
  }
}

NarrationHighlight? _highlightForPage(int pageIndex) {
  if (!Get.isRegistered<ReaderController>()) return null;
  final highlight = Get.find<ReaderController>().narrationHighlight.value;
  return highlight?.pageIndex == pageIndex ? highlight : null;
}

/// A locale-matching TTS voice plus whether the requested gender could be
/// positively identified from platform-provided metadata or a voice-name hint.
class NarrationVoiceSelection {
  final Map<String, String> voice;
  final bool matchesGenderPreference;

  const NarrationVoiceSelection({
    required this.voice,
    required this.matchesGenderPreference,
  });

  @override
  String toString() =>
      'NarrationVoiceSelection(voice: $voice, matchesGenderPreference: '
      '$matchesGenderPreference)';
}

class NarrationHighlight {
  final int pageIndex;
  final int sentenceStart;
  final int sentenceEnd;
  final int? wordStart;
  final int? wordEnd;

  const NarrationHighlight({
    required this.pageIndex,
    required this.sentenceStart,
    required this.sentenceEnd,
    required this.wordStart,
    required this.wordEnd,
  });
}

class _SpokenWordMap {
  final int spokenStart;
  final int spokenEnd;
  final int spokenRuneStart;
  final int spokenRuneEnd;
  final int spokenGraphemeStart;
  final int spokenGraphemeEnd;
  final int displayStart;
  final int displayEnd;

  const _SpokenWordMap({
    required this.spokenStart,
    required this.spokenEnd,
    required this.spokenRuneStart,
    required this.spokenRuneEnd,
    required this.spokenGraphemeStart,
    required this.spokenGraphemeEnd,
    required this.displayStart,
    required this.displayEnd,
  });
}

class StoryReaderScreen extends StatelessWidget {
  final String storyId;
  late final ReaderController controller;

  final LanguageService languageService = Get.find<LanguageService>();

  StoryReaderScreen({super.key, Story? story, String? storyId})
    : storyId = story?.id ?? storyId ?? 'bahubali' {
    controller = Get.put(ReaderController(this.storyId));
  }

  void _goToQuiz() => Get.off(() => QuizIntroScreen(storyId: storyId));

  @override
  Widget build(BuildContext context) {
    Theme.of(
      context,
    ); // Refresh reader chrome without recreating its controller.
    return Obx(() {
      languageService.currentLocale.value;
      final story = storyForId(storyId);
      final pageCount = story.pages.length;
      controller.pageChapters = story.pages
          .map((p) => p.chapter)
          .toList(growable: false);
      controller.chapterCount = story.chapters.length;
      controller.onStoryFinished = _goToQuiz;

      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: glassAppBar(
          // Keep the reader's exit affordance visually consistent with its
          // book navigation controls instead of falling back to a bare icon.
          leading: const RoundGlassBackButton(size: 56),
          title: Text(
            story.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: LanguageToggleButton(),
            ),
          ],
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.cream, AppColors.parchmentDeep],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: _BookStack(
                              story: story,
                              controller: controller,
                              pageCount: pageCount,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Obx(
                      () => _PageIndicator(
                        story: story,
                        current: controller.currentPage.value,
                        total: pageCount,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
                // Rides above the book without blocking it: the page has
                // already turned into the next chapter by the time this
                // shows, and it dismisses itself.
                Positioned(
                  top: 8,
                  left: 18,
                  right: 18,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Obx(() {
                      final chapter = controller.chapterCompleteToast.value;
                      return ChapterCompleteToast(
                        chapterTitle: chapter == null
                            ? null
                            : story.chapters
                                  .firstWhere(
                                    (c) => c.number == chapter,
                                    orElse: () => StoryChapter(
                                      number: chapter,
                                      title: '',
                                    ),
                                  )
                                  .title,
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// The book: a couple of offset "pages" peeking out behind for depth, the
/// live [PageFlipView], and the prev/next controls layered above so their
/// taps win the hit-test against the drag detector.
class _BookStack extends StatefulWidget {
  final Story story;
  final ReaderController controller;
  final int pageCount;

  const _BookStack({
    required this.story,
    required this.controller,
    required this.pageCount,
  });

  @override
  State<_BookStack> createState() => _BookStackState();
}

class _BookStackState extends State<_BookStack> {
  /// How many scenes either side of the current one to keep decoded.
  static const _precacheRadius = 2;
  static const _narrationBubbleSize = 54.0;

  final Set<int> _precached = {};
  Worker? _pageWorker;
  Offset? _narrationBubblePosition;

  @override
  void initState() {
    super.initState();
    // Re-warm as the child moves through the book.
    _pageWorker = ever<int>(widget.controller.currentPage, (_) {
      if (mounted) _precacheWindow();
    });
  }

  @override
  void dispose() {
    _pageWorker?.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheWindow();
  }

  /// Warms the illustrations around the current scene so a page turn never
  /// waits on a decode. Deliberately a window rather than all 17 at once —
  /// full-size scene art decoded 17-deep would dominate the image cache.
  void _precacheWindow() {
    final pages = widget.story.pages;
    final current = widget.controller.currentPage.value;
    final from = (current - _precacheRadius).clamp(0, pages.length - 1);
    final to = (current + _precacheRadius).clamp(0, pages.length - 1);
    for (var i = from; i <= to; i++) {
      if (!_precached.add(i)) continue;
      if (pages[i].layoutType == StoryPageLayout.textOnly) continue;
      precacheImage(
        StoryImage.providerFor(pages[i].imagePath),
        context,
        onError: (_, _) {}, // missing art falls back to the placeholder
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final controller = widget.controller;
    final pageCount = widget.pageCount;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 12,
              left: 12,
              right: -6,
              bottom: -6,
              child: _pageEdgeLayer(0.45),
            ),
            Positioned(
              top: 6,
              left: 6,
              right: -3,
              bottom: -3,
              child: _pageEdgeLayer(0.7),
            ),
            Positioned.fill(
              child: PageFlipView(
                controller: controller.flipController,
                onPageChanged: controller.onPageChanged,
                onPastLastPage: controller.finishStory,
                initialPage: controller.initialPage,
                pages: story.pages
                    .asMap()
                    .entries
                    .map<Widget>(
                      (entry) => _BookPageContent(
                        page: entry.value,
                        pageIndex: entry.key,
                      ),
                    )
                    .toList(),
              ),
            ),
            Positioned(
              left: -6,
              bottom: 14,
              child: Obx(
                () => AnimatedOpacity(
                  opacity: controller.currentPage.value > 0 ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: controller.currentPage.value == 0,
                    child: ReaderArrowButton(
                      icon: Icons.chevron_left_rounded,
                      onTap: controller.flipController.flipPrevious,
                      isPrimary: false,
                      semanticLabel: 'previous'.tr,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -6,
              bottom: 14,
              child: Obx(() {
                final isLast = controller.currentPage.value == pageCount - 1;
                return ReaderArrowButton(
                  // Always goes through flipNext, including on the final scene,
                  // where it falls through to onPastLastPage and the quiz.
                  icon: isLast
                      ? Icons.auto_awesome_rounded
                      : Icons.chevron_right_rounded,
                  onTap: controller.flipController.flipNext,
                  isPrimary: true,
                  semanticLabel: isLast ? 'take_quiz'.tr : 'next'.tr,
                );
              }),
            ),
            Obx(() {
              final settings = Get.find<SettingsService>();
              if (!settings.audioNarrationEnabled.value) {
                return const SizedBox.shrink();
              }
              final page = story.pages[controller.currentPage.value];
              final position = _clampNarrationBubble(
                _narrationBubblePosition ?? _defaultNarrationBubble(page, size),
                size,
              );
              return Positioned(
                left: position.dx,
                top: position.dy,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (details) {
                    setState(() {
                      _narrationBubblePosition = _clampNarrationBubble(
                        position + details.delta,
                        size,
                      );
                    });
                  },
                  child: _NarrationButton(
                    isReading: controller.isNarrating.value,
                    onTap: controller.toggleNarration,
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Offset _defaultNarrationBubble(StoryPage page, Size size) {
    final x = size.width - _narrationBubbleSize - 12;
    return switch (page.layoutType) {
      StoryPageLayout.textOnly => Offset(x, 12),
      StoryPageLayout.illustrated => Offset(
        x - 10,
        (size.height * 4 / 11) - _narrationBubbleSize - 14,
      ),
      StoryPageLayout.legacy => Offset(
        x,
        (size.height * 11 / 20) - _narrationBubbleSize - 10,
      ),
    };
  }

  Offset _clampNarrationBubble(Offset position, Size size) => Offset(
    position.dx.clamp(8.0, size.width - _narrationBubbleSize - 8.0),
    position.dy.clamp(8.0, size.height - _narrationBubbleSize - 8.0),
  );

  Widget _pageEdgeLayer(double opacity) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.creamCard.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.shadow.withValues(
            alpha: AppColors.isDark ? 0.32 : 0.1,
          ),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
  );
}

/// One book page: illustration on top ~60%, then the scene title and body
/// text on a parchment-textured lower half, inside a decorative frame.
class _BookPageContent extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;

  const _BookPageContent({required this.page, required this.pageIndex});

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? 0.6 : 0.2,
            ),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      // Outer decorative frame: a warm rule inset from the page edge, the way
      // a storybook page is ruled.
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: AppColors.saffronDeep.withValues(alpha: 0.35),
              width: 1.4,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: switch (page.layoutType) {
              StoryPageLayout.illustrated => _IllustratedBookPage(
                page: page,
                pageIndex: pageIndex,
              ),
              StoryPageLayout.textOnly => _TextOnlyBookPage(
                page: page,
                pageIndex: pageIndex,
              ),
              StoryPageLayout.legacy => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 11,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [StoryImage(imagePath: page.imagePath)],
                    ),
                  ),
                  _ChapterDivider(),
                  // 11:9 rather than a strict 60/40 — at bedtime-story text size
                  // the longest scene needs the extra room to fit without
                  // scrolling.
                  Expanded(
                    flex: 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: ColoredBox(color: AppColors.parchment),
                        ),
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(painter: ParchmentPainter()),
                          ),
                        ),
                        Padding(
                          // Generous bottom inset so the body text never runs
                          // underneath the corner page arrows.
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 46),
                          // Obx, so changing Reader Text Size in Settings
                          // restyles the open page live. Reading textSize.value
                          // from a plain build() registers no subscription and
                          // the page never rebuilds.
                          child: Obx(() {
                            final settings = Get.find<SettingsService>();
                            final size = settings.textSize.value;
                            // Kannada glyphs are taller and its translations run
                            // longer, so ease both down a step to keep a scene
                            // on one screen.
                            final k = AppFonts.isKannada(locale) ? 0.86 : 1.0;
                            return _NarrationScrollView(
                              text: page.text,
                              pageIndex: pageIndex,
                              highlight: _highlightForPage(pageIndex),
                              child: Column(
                                children: [
                                  Text(
                                    page.title,
                                    textAlign: TextAlign.center,
                                    style: AppFonts.display(
                                      locale,
                                      base: TextStyle(
                                        fontSize: size.titleSize * k,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.maroon,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  GlossaryText(
                                    text: page.text,
                                    highlightSentenceStart: _highlightForPage(
                                      pageIndex,
                                    )?.sentenceStart,
                                    highlightSentenceEnd: _highlightForPage(
                                      pageIndex,
                                    )?.sentenceEnd,
                                    highlightWordStart: _highlightForPage(
                                      pageIndex,
                                    )?.wordStart,
                                    highlightWordEnd: _highlightForPage(
                                      pageIndex,
                                    )?.wordEnd,
                                    textAlign: TextAlign.center,
                                    style: AppFonts.body(
                                      locale,
                                      dyslexic:
                                          settings.dyslexiaFriendlyFont.value,
                                      base: TextStyle(
                                        fontSize: size.bodySize * k,
                                        height: settings
                                            .lineSpacing
                                            .value
                                            .heightMultiplier,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// Text-forward page with a deliberately smaller illustration. Wide readers
/// place the inset art beside the prose; narrow readers stack it above the
/// prose so neither the image nor the type becomes cramped.
class _IllustratedBookPage extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;

  const _IllustratedBookPage({required this.page, required this.pageIndex});

  @override
  Widget build(BuildContext context) {
    return _ParchmentPageBackground(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 520) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 4,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: AspectRatio(
                      aspectRatio: _illustrationAspectRatio(page.imagePath),
                      child: _InsetIllustration(imagePath: page.imagePath),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmetric(vertical: 28),
                  color: AppColors.saffronDeep.withValues(alpha: .28),
                ),
                Expanded(
                  flex: 6,
                  child: _ProseText(page: page, pageIndex: pageIndex),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: _illustrationAspectRatio(page.imagePath),
                child: _InsetIllustration(imagePath: page.imagePath),
              ),
              _ChapterDivider(),
              Expanded(
                flex: 7,
                child: _ProseText(page: page, pageIndex: pageIndex),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Image-free prose page. The existing lotus divider becomes the opening
/// motif and the text receives the complete reading surface.
class _TextOnlyBookPage extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;

  const _TextOnlyBookPage({required this.page, required this.pageIndex});

  @override
  Widget build(BuildContext context) {
    return _ParchmentPageBackground(
      child: Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(
          children: [
            _ChapterDivider(),
            const SizedBox(height: 8),
            Expanded(
              child: _ProseText(
                page: page,
                pageIndex: pageIndex,
                showTitle: false,
                centerWhenShort: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsetIllustration extends StatelessWidget {
  final String imagePath;

  const _InsetIllustration({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.saffronDeep.withValues(alpha: .34)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? .34 : .12,
            ),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: StoryImage(imagePath: imagePath, fit: BoxFit.contain),
      ),
    );
  }
}

double _illustrationAspectRatio(String imagePath) {
  // Page 9 is the sole delivered 4:3 illustration; the other eight are
  // 1600x900. Matching the slot to the source avoids both cropping and the
  // empty bands produced when contain is placed in an arbitrary flex height.
  if (imagePath.endsWith('/page_09.jpg')) {
    return 4 / 3;
  }
  return 16 / 9;
}

class _ParchmentPageBackground extends StatelessWidget {
  final Widget child;

  const _ParchmentPageBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: AppColors.parchment),
        const IgnorePointer(child: CustomPaint(painter: ParchmentPainter())),
        child,
      ],
    );
  }
}

class _ProseText extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;
  final bool showTitle;
  final bool centerWhenShort;

  const _ProseText({
    required this.page,
    required this.pageIndex,
    this.showTitle = true,
    this.centerWhenShort = false,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;
    // Bahubali and Shravanabelagola use localized page numbers as internal
    // data labels. The reader already presents progress below the book, so
    // those labels should not masquerade as scene headings. Real titles such
    // as Parshvanath's narrative headings remain visible.
    final displayTitle = showTitle && !_isGeneratedPageTitle(page.title);
    return Padding(
      // The bottom inset keeps prose clear of the page-turn arrows.
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 48),
      child: Obx(() {
        final settings = Get.find<SettingsService>();
        final size = settings.textSize.value;
        final k = AppFonts.isKannada(locale) ? .86 : 1.0;
        return _NarrationScrollView(
          text: page.text,
          pageIndex: pageIndex,
          highlight: _highlightForPage(pageIndex),
          centerWhenShort: centerWhenShort,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (displayTitle) ...[
                Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: AppFonts.display(
                    locale,
                    base: TextStyle(
                      fontSize: size.titleSize * k,
                      fontWeight: FontWeight.w800,
                      color: AppColors.maroon,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              GlossaryText(
                text: page.text,
                textAlign: TextAlign.start,
                highlightSentenceStart: _highlightForPage(
                  pageIndex,
                )?.sentenceStart,
                highlightSentenceEnd: _highlightForPage(pageIndex)?.sentenceEnd,
                highlightWordStart: _highlightForPage(pageIndex)?.wordStart,
                highlightWordEnd: _highlightForPage(pageIndex)?.wordEnd,
                style: AppFonts.body(
                  locale,
                  dyslexic: settings.dyslexiaFriendlyFont.value,
                  base: TextStyle(
                    fontSize: size.bodySize * k,
                    height: settings.lineSpacing.value.heightMultiplier,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

bool _isGeneratedPageTitle(String title) =>
    RegExp(r'^(?:Page|पृष्ठ|ಪುಟ)\s+\d+$').hasMatch(title.trim());

/// Follows the active sentence only when the reader has not recently scrolled.
/// The proportional motion is deliberately gentle so narration never fights
/// the user's own position on a long page.
class _NarrationScrollView extends StatefulWidget {
  final String text;
  final int pageIndex;
  final NarrationHighlight? highlight;
  final Widget child;
  final bool centerWhenShort;

  const _NarrationScrollView({
    required this.text,
    required this.pageIndex,
    required this.highlight,
    required this.child,
    this.centerWhenShort = false,
  });

  @override
  State<_NarrationScrollView> createState() => _NarrationScrollViewState();
}

class _NarrationScrollViewState extends State<_NarrationScrollView> {
  final ScrollController _scrollController = ScrollController();
  DateTime _lastUserScroll = DateTime.fromMillisecondsSinceEpoch(0);
  int? _lastSentenceStart;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _maybeFollowNarration() {
    final highlight = widget.highlight;
    if (highlight == null ||
        highlight.pageIndex != widget.pageIndex ||
        _lastSentenceStart == highlight.sentenceStart ||
        !_scrollController.hasClients ||
        DateTime.now().difference(_lastUserScroll).inMilliseconds < 800) {
      return;
    }
    _lastSentenceStart = highlight.sentenceStart;
    final ratio =
        highlight.sentenceStart / widget.text.length.clamp(1, 1 << 30);
    final target = (_scrollController.position.maxScrollExtent * ratio)
        .clamp(0.0, _scrollController.position.maxScrollExtent)
        .toDouble();
    if ((target - _scrollController.offset).abs() < 24) return;
    unawaited(
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeFollowNarration();
    });
    return NotificationListener<UserScrollNotification>(
      onNotification: (notification) {
        if (notification.direction != ScrollDirection.idle) {
          _lastUserScroll = DateTime.now();
        }
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          controller: _scrollController,
          child: ConstrainedBox(
            // Long prose continues to scroll normally. Short, text-only
            // scenes get the same intentional vertical balance as an
            // illustrated spread rather than sitting at the top of a tall
            // page card.
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: widget.centerWhenShort
                ? Center(child: widget.child)
                : widget.child,
          ),
        ),
      ),
    );
  }
}

/// Little ornamental rule between the illustration and the text.
class _ChapterDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 16,
      color: AppColors.parchment,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _rule(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LotusIcon(
              size: 11,
              color: AppColors.saffronDeep.withValues(alpha: 0.75),
            ),
          ),
          _rule(),
        ],
      ),
    );
  }

  Widget _rule() => Container(
    width: 46,
    height: 1.2,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.saffronDeep.withValues(alpha: 0.0),
          AppColors.saffronDeep.withValues(alpha: 0.55),
        ],
      ),
    ),
  );
}

/// Quiet dots + text, so it reads as status rather than a tappable control.
///
/// The dots cover the *current chapter* rather than all 17 scenes — a row of
/// seventeen is unreadable at this size, and a chapter is the unit a child is
/// actually working through. The line underneath gives the wider position.
class _PageIndicator extends StatelessWidget {
  final Story story;
  final int current; // 0-based
  final int total;

  const _PageIndicator({
    required this.story,
    required this.current,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final chapter = story.chapterAt(current);
    final indices = <int>[
      for (var i = 0; i < story.pages.length; i++)
        if (chapter == null || story.pages[i].chapter == chapter.number) i,
    ];

    final label = '${'page_label'.tr} ${current + 1} / $total';

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final i in indices)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 7,
                width: i == current ? 20 : 7,
                decoration: BoxDecoration(
                  color: i == current
                      ? AppColors.saffronDeep
                      : AppColors.maroon.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _NarrationButton extends StatefulWidget {
  final bool isReading;
  final VoidCallback onTap;

  const _NarrationButton({required this.isReading, required this.onTap});

  @override
  State<_NarrationButton> createState() => _NarrationButtonState();
}

class _NarrationButtonState extends State<_NarrationButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isReading) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _NarrationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isReading == oldWidget.isReading) return;
    if (widget.isReading) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Match the Comic Reader magnifier's proven dark/light contrast rather
    // than using creamCard, which is itself a dark surface in dark mode.
    final accent = isDark ? ComicInk.chromeAccent : AppColors.saffronDeep;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final glow = widget.isReading ? .18 + (_pulse.value * .22) : .08;
        return Transform.scale(
          scale: widget.isReading ? 1 + (_pulse.value * .055) : 1,
          child: Semantics(
            key: const ValueKey('story_narration_button'),
            button: true,
            toggled: widget.isReading,
            label: widget.isReading
                ? 'narration_stop'.tr
                : 'narration_start'.tr,
            child: Tooltip(
              message: widget.isReading
                  ? 'narration_stop'.tr
                  : 'narration_start'.tr,
              child: GlassSurface.overlay(
                borderRadius: BorderRadius.circular(27),
                fill: AppColors.glassFill,
                border: Border.all(
                  color: widget.isReading
                      ? accent.withValues(alpha: .62)
                      : AppColors.glassBorder,
                  width: widget.isReading ? 1.4 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: glow),
                    blurRadius: widget.isReading ? 20 : 10,
                    spreadRadius: widget.isReading ? 2 : 0,
                  ),
                ],
                child: SizedBox.square(
                  dimension: _BookStackState._narrationBubbleSize,
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: widget.onTap,
                      child: Icon(
                        widget.isReading
                            ? Icons.graphic_eq_rounded
                            : Icons.volume_up_rounded,
                        color: widget.isReading
                            ? accent
                            : (isDark ? ComicInk.chrome : AppColors.maroonDeep),
                        size: 27,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
