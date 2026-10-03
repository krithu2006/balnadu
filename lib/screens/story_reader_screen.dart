import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../data/sample_quiz.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/adaptive_title.dart';
import '../widgets/decorations.dart';
import '../widgets/glossary_text.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/vertical_flow_view.dart';
import '../widgets/scene_decor.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

class ReaderController extends GetxController {
  final String storyId;

  ReaderController(this.storyId);

  // Snapshot on opening: changing Settings never swaps an active gesture.
  late final ReaderStyle readerStyle;
  final VerticalFlowController verticalController = VerticalFlowController();
  final PageFlipViewController flipController = PageFlipViewController();
  final RxInt currentPage = 0.obs;

  /// How many scenes the story has. Set by the screen from the active
  /// locale's page list, which is the same length in every language.
  ///
  /// Prose stories are deliberately chapterless: they read straight through,
  /// with no chapter indicator and no completion toast. The Comic Reader
  /// keeps its own chapter structure — see [ComicController].
  int pageCount = 0;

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

  /// The story has been read through — drop the resume point so the Home
  /// card offers a fresh read again, then move on to the final quiz.
  void finishStory() {
    _progress.clearReaderPosition(storyId);
    onStoryFinished?.call();
  }

  @override
  void onInit() {
    super.onInit();
    readerStyle = Get.isRegistered<SettingsService>()
        ? Get.find<SettingsService>().readerStyle.value
        : ReaderStyle.pageFlip;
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
    currentPage.value = index;
    narrationHighlight.value = null;
    _progress.saveReaderPosition(storyId, index);
    unawaited(_restartNarrationForPage());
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

  void _goToQuiz() {
    if (quizForStory(storyId).isEmpty) {
      // Completion may open a badge overlay; still leave the reader route.
      Get.back(closeOverlays: true);
      return;
    }
    Get.off(() => QuizIntroScreen(storyId: storyId));
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(
      context,
    ); // Refresh reader chrome without recreating its controller.
    return Obx(() {
      languageService.currentLocale.value;
      final story = storyForId(storyId);
      final pageCount = story.pages.length;
      controller.pageCount = pageCount;
      controller.onStoryFinished = _goToQuiz;

      final mood = story.pages[controller.currentPage.value].mood;
      final scene = SceneTheme.of(mood);

      return Scaffold(
        backgroundColor: AppColors.cream,
        // No AppBar. The back affordance, the title and the language toggle
        // float independently over the atmosphere, each on its own pane of
        // glass, so the reader opens on a storybook page rather than on a
        // rectangular bar of chrome.
        body: _ReaderAtmosphere(
          mood: mood,
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: Padding(
                        // Top inset clears the floating chrome above.
                        padding: const EdgeInsets.fromLTRB(18, 76, 18, 8),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 820),
                            child: _BookStack(
                              story: story,
                              controller: controller,
                              pageCount: pageCount,
                              scene: scene,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
                // Floating chrome. Laid out in a Stack rather than a Row so
                // the title centres on the *screen* and stays centred no
                // matter how wide the language pill grows in Kannada.
                Positioned(
                  top: 8,
                  left: 14,
                  right: 14,
                  child: SizedBox(
                    height: 52,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        _FloatingTitle(title: storyReaderDisplayTitle(story)),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: RoundGlassBackButton(size: 44),
                        ),
                        const Align(
                          alignment: Alignment.centerRight,
                          child: LanguageToggleButton(),
                        ),
                      ],
                    ),
                  ),
                ),
                // The narration bubble rides over the page like an assistant
                // bubble, well clear of both the chrome and the page arrows.
                Obx(
                  () => Get.find<SettingsService>().audioNarrationEnabled.value
                      ? _NarrationBubble(
                          isReading: controller.isNarrating.value,
                          onTap: controller.toggleNarration,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Reader chrome uses the same localized title as every story listing.
String storyReaderDisplayTitle(Story story) => story.title;

/// One glass reading surface and a separate navigation rail. Controls stay
/// outside the swipe target and never cover prose or illustrations.
class _BookStack extends StatefulWidget {
  final Story story;
  final ReaderController controller;
  final int pageCount;
  final SceneTheme scene;

  const _BookStack({
    required this.story,
    required this.controller,
    required this.pageCount,
    required this.scene,
  });

  @override
  State<_BookStack> createState() => _BookStackState();
}

class _BookStackState extends State<_BookStack> {
  /// How many scenes either side of the current one to keep decoded.
  static const _precacheRadius = 2;

  final Set<int> _precached = {};
  Worker? _pageWorker;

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

  /// Warms only nearby illustrations to keep page turns smooth without
  /// decoding an entire story into the image cache.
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
    final scene = widget.scene;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const navBand = 84.0;
    return Stack(
      children: [
        Positioned.fill(
          bottom: navBand,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              // A whisper of the scene's accent around the card's rim, so
              // the page itself shifts colour with the story and not just
              // the background behind it.
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow.withValues(alpha: isDark ? .12 : .06),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: GlassSurface(
              blurSigma: 0,
              borderRadius: BorderRadius.circular(30),
              fill: Color.alphaBlend(
                scene.accent.withValues(alpha: isDark ? .10 : .07),
                AppColors.creamCard.withValues(alpha: .88),
              ),
              border: Border.all(
                color: scene.accent.withValues(alpha: isDark ? .22 : .18),
                width: 1.4,
              ),
              boxShadow: const [],
              child: controller.readerStyle == ReaderStyle.verticalFlow
                  ? VerticalFlowView(
                      controller: controller.verticalController,
                      currentPage: controller.currentPage.value,
                      itemCount: pageCount,
                      pageLabel: (index) => 'comic_page_progress'.trParams({
                        'n': '${index + 1}',
                        'total': '$pageCount',
                      }),
                      onPageChanged: controller.onPageChanged,
                      onPastLastPage: controller.finishStory,
                      itemBuilder: (_, index) => _BookPageSurface(
                        page: story.pages[index],
                        pageIndex: index,
                      ),
                    )
                  : PageFlipView(
                      paperColor: AppColors.creamCard,
                      controller: controller.flipController,
                      onPageChanged: controller.onPageChanged,
                      onPastLastPage: controller.finishStory,
                      initialPage: controller.initialPage,
                      pages: story.pages
                          .asMap()
                          .entries
                          .map<Widget>(
                            (entry) => _BookPageSurface(
                              page: entry.value,
                              pageIndex: entry.key,
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
        ),
        // Page navigation is the primary control on this screen: big, warm
        // and gradient-filled, deliberately unlike the small neutral glass
        // back button floating at the top-left.
        Positioned(
          left: 0,
          right: 0,
          bottom: 6,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Obx(
                () => IgnorePointer(
                  ignoring: controller.currentPage.value == 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: controller.currentPage.value == 0 ? .25 : 1,
                    child: ReaderArrowButton(
                      icon: Icons.chevron_left_rounded,
                      isPrimary: false,
                      semanticLabel: 'previous'.tr,
                      onTap: controller.readerStyle == ReaderStyle.verticalFlow
                          ? controller.verticalController.previous
                          : controller.flipController.flipPrevious,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Obx(
                  () => _PageIndicator(
                    current: controller.currentPage.value,
                    total: pageCount,
                    accent: scene.accent,
                  ),
                ),
              ),
              Obx(
                () => ReaderArrowButton(
                  icon: controller.currentPage.value == pageCount - 1
                      ? Icons.auto_awesome_rounded
                      : Icons.chevron_right_rounded,
                  isPrimary: true,
                  semanticLabel: controller.currentPage.value == pageCount - 1
                      ? (quizForStory(controller.storyId).isEmpty
                            ? 'finish'.tr
                            : 'take_quiz'.tr)
                      : 'next'.tr,
                  onTap: controller.readerStyle == ReaderStyle.verticalFlow
                      ? controller.verticalController.next
                      : controller.flipController.flipNext,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReaderAtmosphere extends StatelessWidget {
  final SceneMood mood;
  final Widget child;
  const _ReaderAtmosphere({required this.mood, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Same resolver the reading card uses, so the wash behind the page and
    // the page itself are always the same colour story.
    final accent = SceneTheme.of(mood).accent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(.8, -.8),
          radius: 1.45,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: dark ? .20 : .10),
              AppColors.cream,
            ),
            AppColors.cream,
            Color.alphaBlend(
              SceneTheme.calmTeal.withValues(alpha: dark ? .16 : .06),
              AppColors.cream,
            ),
          ],
          stops: const [0, .58, 1],
        ),
      ),
      child: child,
    );
  }
}

/// One reading surface shared by all stories and layouts.
/// Each page owns its opaque paper and decoration so the whole sheet curls.
/// Reader chrome remains outside the captured surface.
class _BookPageSurface extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;
  const _BookPageSurface({required this.page, required this.pageIndex});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scene = SceneTheme.of(page.mood);
    return ColoredBox(
      color: Color.alphaBlend(
        scene.accent.withValues(alpha: isDark ? .10 : .07),
        AppColors.creamCard,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: StoryCardDecorPainter(
                accent: scene.accent,
                isDark: isDark,
              ),
            ),
          ),
          _BookPageContent(page: page, pageIndex: pageIndex),
        ],
      ),
    );
  }
}

class _BookPageContent extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;
  const _BookPageContent({required this.page, required this.pageIndex});

  @override
  Widget build(BuildContext context) {
    final illustrated =
        page.layoutType != StoryPageLayout.textOnly &&
        page.imagePath.isNotEmpty;
    if (!illustrated) {
      return _ProseText(
        page: page,
        pageIndex: pageIndex,
        centerWhenShort: true,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final art = _ReaderIllustration(imagePath: page.imagePath);
        final prose = _ProseText(page: page, pageIndex: pageIndex);
        // Story artwork is authored as landscape. Bound its height as well
        // as its width so every device retains a landscape image above a
        // scrollable prose area, including short landscape viewports.
        final imageWidth = math.min(
          (constraints.maxWidth - 20).clamp(0.0, double.infinity),
          (constraints.maxHeight * .54 * 16 / 9).clamp(0.0, double.infinity),
        );
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
              child: Center(
                child: SizedBox(
                  width: imageWidth,
                  height: imageWidth * 9 / 16,
                  child: art,
                ),
              ),
            ),
            Expanded(child: prose),
          ],
        );
      },
    );
  }
}

class _ReaderIllustration extends StatelessWidget {
  final String imagePath;
  const _ReaderIllustration({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      key: const ValueKey('story_illustration_frame'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.gold.withValues(alpha: .96),
            AppColors.saffronDeep.withValues(alpha: .92),
            AppColors.goldDeep.withValues(alpha: .98),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: isDark ? .12 : .06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: AppColors.creamCard.withValues(alpha: .72),
              width: .8,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              // Two older illustrations are closer to 4:3. Contain keeps
              // their full composition inside the shared landscape frame.
              child: StoryImage(imagePath: imagePath, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

/// The reading face for story prose.
///
/// Young readers get rounded Baloo 2 rather than the app's Nunito body — it
/// is the display face already used for headings, and at prose size it reads
/// as a storybook rather than a document. Two deliberate exceptions:
///
///  * Hindi and Kannada keep [AppFonts.body], whose Devanagari and Kannada
///    coverage is the known-good one; and
///  * the dyslexia-friendly setting still wins outright, since Atkinson
///    Hyperlegible is chosen for legibility, not for charm.
TextStyle _proseStyle(
  Locale? locale, {
  required bool dyslexic,
  required double fontSize,
  required double height,
}) {
  final base = TextStyle(
    fontSize: fontSize,
    height: height,
    // Baloo runs light at prose weight; w500 gives it the ink of a printed
    // children's book without tipping into bold.
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
  );
  final isEnglish = locale == null || locale.languageCode == 'en';
  if (isEnglish && !dyslexic) return AppFonts.display(locale, base: base);
  return AppFonts.body(locale, dyslexic: dyslexic, base: base);
}

class _ProseText extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;
  final bool centerWhenShort;

  const _ProseText({
    required this.page,
    required this.pageIndex,
    this.centerWhenShort = false,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;
    return Padding(
      // Navigation sits outside the card, leaving balanced reading margins.
      // Tighter than it looks: prose is now set two points larger in Baloo,
      // which is a wide face, so the old 28/24 margins pushed even a short
      // opening page into scrolling on a 390pt phone. The decorative washes
      // give the page its air now, so the text can have the room back.
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Obx(() {
        final settings = Get.find<SettingsService>();
        final size = settings.textSize.value;
        final k = AppFonts.isKannada(locale) ? .86 : 1.0;
        final scene = SceneTheme.of(page.mood);
        return _NarrationScrollView(
          text: page.text,
          pageIndex: pageIndex,
          highlight: _highlightForPage(pageIndex),
          centerWhenShort: centerWhenShort,
          child: Align(
            alignment: centerWhenShort ? Alignment.center : Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SceneMotif(kind: scene.motif, accent: scene.accent),
                  const SizedBox(height: 12),
                  GlossaryText(
                    text: page.text,
                    textAlign: TextAlign.start,
                    highlightSentenceStart: _highlightForPage(
                      pageIndex,
                    )?.sentenceStart,
                    highlightSentenceEnd: _highlightForPage(
                      pageIndex,
                    )?.sentenceEnd,
                    highlightWordStart: _highlightForPage(pageIndex)?.wordStart,
                    highlightWordEnd: _highlightForPage(pageIndex)?.wordEnd,
                    style: _proseStyle(
                      locale,
                      dyslexic: settings.dyslexiaFriendlyFont.value,
                      fontSize: size.storyBodySize * k,
                      height: settings.lineSpacing.value.heightMultiplier + .15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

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
            constraints: BoxConstraints(
              minHeight: widget.centerWhenShort ? constraints.maxHeight : 0,
            ),
            child: widget.centerWhenShort
                ? Center(child: widget.child)
                : widget.child,
          ),
        ),
      ),
    );
  }
}

/// The page dots, sized and coloured for a child rather than for a settings
/// screen: fat dots, a scene-tinted active dot that bounces as it lands, and
/// the "Page 3 / 16" label tucked into a small glass pill so the whole
/// cluster reads as one object between the two arrows.
class _PageIndicator extends StatelessWidget {
  final int current; // 0-based
  final int total;
  final Color accent;

  const _PageIndicator({
    required this.current,
    required this.total,
    required this.accent,
  });

  /// How many dots fit without crowding a small phone. Each dot is wide
  /// enough now that six is the comfortable maximum.
  static const _window = 6;

  @override
  Widget build(BuildContext context) {
    // A moving window over the whole story. This used to window over the
    // current *chapter*, but prose stories read straight through with no
    // chapters at all, which made the filter a no-op that still had to be
    // reasoned about.
    final windowStart = (current - 3).clamp(
      0,
      (total - _window).clamp(0, total),
    );
    final visible = [
      for (var i = windowStart; i < total && i < windowStart + _window; i++) i,
    ];
    final label = '${'page_label'.tr} ${current + 1} / $total';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final i in visible)
              _PageDot(key: ValueKey(i), active: i == current, accent: accent),
          ],
        ),
        const SizedBox(height: 8),
        GlassSurface(
          borderRadius: BorderRadius.circular(12),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          sheen: false,
          boxShadow: const [],
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.inkSoft,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }
}

/// One pagination dot. The active dot grows a white core and plays a short
/// elastic bounce as the page lands on it; inactive dots carry the scene
/// accent at low alpha rather than a flat grey.
class _PageDot extends StatefulWidget {
  final bool active;
  final Color accent;

  const _PageDot({super.key, required this.active, required this.accent});

  @override
  State<_PageDot> createState() => _PageDotState();
}

class _PageDotState extends State<_PageDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant _PageDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only the dot being *arrived at* bounces — leaving one is silent.
    if (widget.active && !oldWidget.active) _bounce.forward(from: 0);
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    return ScaleTransition(
      scale: Tween<double>(
        begin: .6,
        end: 1,
      ).animate(CurvedAnimation(parent: _bounce, curve: Curves.elasticOut)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(horizontal: 3.5),
        height: active ? 14 : 9,
        width: active ? 14 : 9,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: active
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.gold, widget.accent],
                )
              : null,
          color: active ? null : widget.accent.withValues(alpha: .26),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: widget.accent.withValues(alpha: .45),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: active
            ? Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.creamCard.withValues(alpha: .92),
                ),
              )
            : null,
      ),
    );
  }
}

/// The floating narration bubble.
///
/// Positioned like an Android assistant bubble — hugging the right edge, a
/// little below centre — rather than docked in a bar, so it reads as
/// something resting *on* the story that a child can reach with a thumb. It
/// keeps the app's frosted glass and gold accent, and drives the same
/// `toggleNarration` the old app-bar icon did.
class _NarrationBubble extends StatefulWidget {
  final bool isReading;
  final VoidCallback onTap;

  const _NarrationBubble({required this.isReading, required this.onTap});

  @override
  State<_NarrationBubble> createState() => _NarrationBubbleState();
}

class _NarrationBubbleState extends State<_NarrationBubble>
    with SingleTickerProviderStateMixin {
  static const _size = 62.0;
  Offset? _position;
  bool _movedDuringGesture = false;

  /// One controller drives both states: a slow idle breath so the bubble is
  /// noticeable at rest, and a faster pulse while speech is running.
  /// Runs only while speech is actually playing. The bubble deliberately
  /// does *not* idle-animate: a permanently repeating controller never lets
  /// the screen reach a settled frame, and the gold rim plus the drop shadow
  /// already make it read as floating while it sits there quietly.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isReading) _pulse.repeat();
  }

  @override
  void didUpdateWidget(covariant _NarrationBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isReading == oldWidget.isReading) return;
    if (widget.isReading) {
      _pulse.repeat();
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

  void _ensurePosition(BuildContext context) {
    if (_position != null) return;
    final bounds = MediaQuery.sizeOf(context);
    _position = Offset(
      bounds.width - _size - 10,
      (bounds.height * .64 - (_size / 2)).clamp(
        MediaQuery.paddingOf(context).top + 8,
        bounds.height - _size - MediaQuery.paddingOf(context).bottom - 8,
      ),
    );
  }

  void _dragUpdate(BuildContext context, DragUpdateDetails details) {
    _ensurePosition(context);
    final bounds = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final current = _position! + details.delta;
    final next = Offset(
      current.dx.clamp(8.0, bounds.width - _size - 8.0),
      current.dy.clamp(
        safe.top + 8.0,
        bounds.height - _size - safe.bottom - 8.0,
      ),
    );
    if ((next - _position!).distance > 1) _movedDuringGesture = true;
    setState(() => _position = next);
  }

  @override
  Widget build(BuildContext context) {
    _ensurePosition(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Match the Comic Reader magnifier's proven dark/light contrast rather
    // than using creamCard, which is itself a dark surface in dark mode.
    final accent = isDark ? ComicInk.chromeAccent : AppColors.saffronDeep;
    const size = _size;
    return Positioned(
      left: _position!.dx,
      top: _position!.dy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => _movedDuringGesture = false,
        onPanUpdate: (details) => _dragUpdate(context, details),
        onPanEnd: (_) {},
        onTap: () {
          if (!_movedDuringGesture) widget.onTap();
          _movedDuringGesture = false;
        },
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final reading = widget.isReading;
            final beat = .5 + (.5 * math.sin(_pulse.value * math.pi * 2));
            final glow = isDark
                ? (reading ? .015 + (beat * .025) : .005)
                : (reading ? .20 + (beat * .26) : .12);
            return Transform.scale(
              scale: reading ? 1 + (beat * .045) : 1,
              child: Semantics(
                key: const ValueKey('story_narration_button'),
                button: true,
                toggled: reading,
                label: reading ? 'narration_stop'.tr : 'narration_start'.tr,
                child: Tooltip(
                  message: reading ? 'narration_stop'.tr : 'narration_start'.tr,
                  child: GlassSurface.overlay(
                    borderRadius: BorderRadius.circular(size / 2),
                    padding: EdgeInsets.zero,
                    fill: AppColors.glassFillStrong,
                    border: Border.all(
                      color: reading
                          ? accent.withValues(alpha: .72)
                          : AppColors.gold.withValues(alpha: .55),
                      width: reading ? 1.8 : 1.4,
                    ),
                    boxShadow: [
                      // The bubble has to read as floating above the card, so it
                      // carries a real drop shadow as well as the accent glow.
                      BoxShadow(
                        color: AppColors.shadow.withValues(
                          alpha: isDark ? .16 : .20,
                        ),
                        blurRadius: isDark ? 10 : 18,
                        offset: Offset(0, isDark ? 4 : 8),
                      ),
                      BoxShadow(
                        color: accent.withValues(alpha: glow),
                        blurRadius: isDark ? 7 : (reading ? 26 : 16),
                        spreadRadius: isDark ? 0 : (reading ? 3 : 1),
                      ),
                    ],
                    child: SizedBox.square(
                      dimension: size,
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: Center(
                          child: reading
                              ? _NarrationWaveform(
                                  progress: _pulse.value,
                                  color: accent,
                                )
                              : Icon(
                                  key: const ValueKey(
                                    'story_narration_speaker',
                                  ),
                                  Icons.volume_up_rounded,
                                  color: isDark
                                      ? ComicInk.chrome
                                      : AppColors.maroonDeep,
                                  size: 32,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A tiny, painter-driven equalizer for active narration. It replaces the
/// static icon without adding image assets or several independently ticking
/// animations to the reader.
class _NarrationWaveform extends StatelessWidget {
  final double progress;
  final Color color;

  const _NarrationWaveform({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) => CustomPaint(
    key: const ValueKey('story_narration_waveform'),
    size: const Size(32, 32),
    painter: _NarrationWaveformPainter(progress: progress, color: color),
  );
}

class _NarrationWaveformPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _NarrationWaveformPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 4;
    const width = 4.2;
    const gap = 3.1;
    final totalWidth = (bars * width) + ((bars - 1) * gap);
    final start = (size.width - totalWidth) / 2;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    for (var index = 0; index < bars; index++) {
      final phase = (progress * math.pi * 2) + (index * 1.24);
      final height = 9 + (math.sin(phase).abs() * 13);
      final x = start + (index * (width + gap)) + (width / 2);
      final centre = size.height / 2;
      canvas.drawLine(
        Offset(x, centre - (height / 2)),
        Offset(x, centre + (height / 2)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NarrationWaveformPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// The story title, floating on its own pane of glass between the back
/// button and the language toggle.
///
/// Long titles are the whole reason this is a widget: "Shravanabelagola" used
/// to wrap to two cramped lines inside a fixed app-bar slot. Here the type
/// steps down as the title gets longer so it stays on one comfortable line,
/// and the pill grows only to the width it actually needs.
class _FloatingTitle extends StatelessWidget {
  final String title;

  const _FloatingTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    // Shared with the Home cards, which had the same long-title problem.
    final fontSize = adaptiveTitleFontSize(
      title,
      base: 22,
      medium: 19,
      small: 17,
    );

    return GlassSurface.chrome(
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      fill: AppColors.glassFillStrong,
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppFonts.display(
          Get.locale,
          base: TextStyle(
            fontSize: fontSize,
            height: 1.22,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}
