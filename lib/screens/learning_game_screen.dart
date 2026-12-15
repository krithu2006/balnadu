import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/learning_games.dart';
import '../data/sample_stories.dart';
import '../data/story_artwork_dimensions.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../widgets/glass.dart';
import '../widgets/quiz_journey.dart';
import '../widgets/quiz_profile_changed.dart';
import '../widgets/reading_access_gate.dart';
import '../widgets/spring_press_feedback.dart';

/// The approved review build offers these replayable boards after the reading
/// or quiz. They own no scores, rewards or persistent child data.
class LearningGamesEntry extends StatelessWidget {
  const LearningGamesEntry({super.key, required this.storyId});
  final String storyId;

  @override
  Widget build(BuildContext context) {
    final content = learningGamesForStory(storyId);
    if (content == null) return const SizedBox.shrink();
    final activity = content.memory.isNotEmpty
        ? LearningActivity.memory
        : LearningActivity.puzzle;
    return OutlinedButton.icon(
      key: const ValueKey('learning_games_entry'),
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      icon: const Icon(Icons.extension_outlined),
      label: Text(gameTitle(activity), textAlign: TextAlign.center),
      onPressed: () => Get.to(
        () => LearningGameScreen(storyId: storyId, activity: activity),
      ),
    );
  }
}

class LearningGameScreen extends StatefulWidget {
  const LearningGameScreen({
    super.key,
    required this.storyId,
    required this.activity,
    this.integrated = false,
    this.puzzleInitialOrder,
  });
  final String storyId;
  final LearningActivity activity;
  final bool integrated;

  /// Deterministic board for widget tests; normal routes leave this null.
  @visibleForTesting
  final List<int>? puzzleInitialOrder;

  @override
  State<LearningGameScreen> createState() => _LearningGameScreenState();
}

class _LearningGameScreenState extends State<LearningGameScreen> {
  final profiles = Get.find<ProfileService>();
  late final String owner;
  late final bool Function()? scope;
  bool completed = false;

  void _completionChanged(bool value) {
    if (completed != value) setState(() => completed = value);
  }

  @override
  void initState() {
    super.initState();
    owner = profiles.activeProfileId.value;
    scope = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    if (profiles.activeProfileId.value != owner || scope?.call() == false) {
      return const QuizProfileChanged();
    }
    if (quietHoursBlockReading || reachedDailyReadingLimit) {
      return Scaffold(body: Center(child: Text('iq_unavailable'.tr)));
    }
    final bank = learningGamesForStory(widget.storyId);
    final title = gameTitle(widget.activity);
    final board = switch ((widget.activity, bank)) {
      (LearningActivity.memory, final games?) when games.memory.isNotEmpty =>
        _MemoryBoard(images: games.memory, onCompletion: _completionChanged),
      (LearningActivity.puzzle, final games?) when games.puzzle != null =>
        _PuzzleBoard(
          path: games.puzzle!,
          onCompletion: _completionChanged,
          initialOrder: widget.puzzleInitialOrder,
        ),
      _ => Text('iq_unavailable'.tr),
    };
    return Scaffold(
      body: QuizJourneyBackdrop(
        stage: QuizStage.picture,
        child: QuizJourneyFrame(
          title: title,
          showLanguage: false,
          action: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 5, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(completed),
                icon: Icon(
                  !widget.integrated
                      ? Icons.arrow_back_rounded
                      : completed
                      ? Icons.arrow_forward_rounded
                      : Icons.skip_next_rounded,
                ),
                label: Text(
                  !widget.integrated
                      ? gameCopy((
                          'Back to Adventure World',
                          'ಸಾಹಸ ಲೋಕಕ್ಕೆ ಮರಳಿ',
                          'रोमांच की दुनिया में वापस जाएँ',
                        ))
                      : completed
                      ? gameCopy((
                          'Continue Quiz',
                          'ರಸಪ್ರಶ್ನೆ ಮುಂದುವರಿಸಿ',
                          'प्रश्नोत्तरी जारी रखें',
                        ))
                      : gameCopy((
                          'Skip and return to the quiz',
                          'ಬಿಟ್ಟು ರಸಪ್ರಶ್ನೆಗೆ ಮರಳಿ',
                          'छोड़कर प्रश्नोत्तरी पर लौटें',
                        )),
                ),
              ),
            ),
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (MediaQuery.sizeOf(context).height - 210).clamp(
                      460.0,
                      720.0,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (bank != null)
                        Text(
                          storyForId(widget.storyId).displayTitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      const SizedBox(height: 12),
                      if (widget.integrated) ...[
                        Text(
                          gameCopy((
                            'A little picture break',
                            'ಚಿತ್ರಗಳ ಸಣ್ಣ ವಿರಾಮ',
                            'चित्रों का छोटा विराम',
                          )),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                      ],
                      board,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  });
}

bool _reduced(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.accessibleNavigationOf(context);

List<int> _shuffle(List<int> original) {
  final result = [...original]..shuffle();
  if (List.generate(
    result.length,
    (i) => result[i] == original[i],
  ).every((same) => same)) {
    result.add(result.removeAt(0));
  }
  return result;
}

class _MemoryBoard extends StatefulWidget {
  const _MemoryBoard({required this.images, required this.onCompletion});
  final List<MemoryArtwork> images;
  final ValueChanged<bool> onCompletion;
  @override
  State<_MemoryBoard> createState() => _MemoryBoardState();
}

class _MemoryBoardState extends State<_MemoryBoard>
    with SingleTickerProviderStateMixin {
  late List<int> deck = _previewDeck;
  final solved = <int>{};
  final open = <int>[];
  bool preview = true;
  bool verbal = false;
  Timer? settle;
  late final AnimationController shuffleMotion;
  List<int>? shuffleTarget;
  int shuffleStep = 0;
  bool get complete => solved.length == widget.images.length;
  List<int> get _previewDeck => [
    for (var i = 0; i < widget.images.length; i++) ...[i, i],
  ];

  @override
  void initState() {
    super.initState();
    shuffleMotion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    )..addListener(_shuffleFrame);
  }

  void _shuffleFrame() {
    final step = (shuffleMotion.value * 5).floor().clamp(0, 5);
    if (step > shuffleStep && step <= 5 && deck.length > 3) {
      shuffleStep = step;
      final left = ((step - 1) * 2) % deck.length;
      final right = (left + 3) % deck.length;
      setState(() {
        final held = deck[left];
        deck[left] = deck[right];
        deck[right] = held;
      });
    }
    if (shuffleMotion.isCompleted && shuffleTarget != null) {
      setState(() => deck = shuffleTarget!);
      shuffleTarget = null;
    }
  }

  @override
  void dispose() {
    settle?.cancel();
    shuffleMotion.dispose();
    super.dispose();
  }

  void start() {
    final target = _shuffle(deck);
    if (_reduced(context)) {
      setState(() {
        deck = target;
        preview = false;
      });
      return;
    }
    setState(() {
      preview = false;
      shuffleTarget = target;
      shuffleStep = 0;
    });
    shuffleMotion.forward(from: 0);
  }

  void restart() {
    settle?.cancel();
    setState(() {
      deck = _previewDeck;
      preview = true;
      solved.clear();
      open.clear();
    });
    widget.onCompletion(false);
  }

  void turn(int slot) {
    if (preview ||
        solved.contains(deck[slot]) ||
        open.contains(slot) ||
        open.length == 2) {
      return;
    }
    setState(() {
      open.add(slot);
      if (open.length != 2) return;
      if (deck[open.first] == deck[open.last]) {
        solved.add(deck[slot]);
        open.clear();
      } else {
        settle = Timer(const Duration(milliseconds: 780), () {
          if (mounted) setState(open.clear);
        });
      }
    });
    if (complete) widget.onCompletion(true);
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final landscape =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    final columns = landscape && scale < 1.3 ? 3 : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          preview
              ? gameCopy((
                  'Look at the pictures. When you are ready, hide and shuffle them.',
                  'ಚಿತ್ರಗಳನ್ನು ನೋಡಿ. ಸಿದ್ಧವಾದಾಗ ಮರೆಮಾಡಿ ಬೆರೆಸಿ.',
                  'चित्र देखो। तैयार होने पर उन्हें ढककर मिला दो।',
                ))
              : gameCopy((
                  'Turn over two cards. Find the pictures that match.',
                  'ಎರಡು ಕಾರ್ಡ್‌ಗಳನ್ನು ತಿರುಗಿಸಿ. ಒಂದೇ ರೀತಿಯ ಚಿತ್ರಗಳನ್ನು ಹುಡುಕಿ.',
                  'दो कार्ड पलटो और एक जैसे चित्र ढूँढो।',
                )),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => setState(() => verbal = !verbal),
          icon: Icon(verbal ? Icons.visibility_off_outlined : Icons.short_text),
          label: Text(
            verbal
                ? gameCopy((
                    'Hide picture clues',
                    'ಚಿತ್ರದ ಸುಳಿವುಗಳನ್ನು ಮರೆಮಾಡಿ',
                    'चित्र के संकेत छिपाओ',
                  ))
                : gameCopy((
                    'Play with picture clues',
                    'ಚಿತ್ರದ ಸುಳಿವುಗಳೊಂದಿಗೆ ಆಡಿ',
                    'चित्र के संकेतों के साथ खेलो',
                  )),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 8.0;
            final width =
                (constraints.maxWidth - (columns - 1) * gap) / columns;
            final height = width * 1.08 + (verbal ? 24 * scale : 0);
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (slot, kind) in deck.indexed)
                  SizedBox(
                    width: width,
                    height: height,
                    child: _memoryCard(slot, kind, height),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        if (preview)
          FilledButton(
            key: const ValueKey('memory_shuffle'),
            onPressed: start,
            child: Text(
              gameCopy(('Hide and shuffle', 'ಮರೆಮಾಡಿ ಬೆರೆಸಿ', 'ढको और मिलाओ')),
            ),
          )
        else
          Semantics(
            liveRegion: true,
            child: Text(
              gameCopy((
                '${solved.length} of ${widget.images.length} pairs found',
                '${widget.images.length} ಜೋಡಿಗಳಲ್ಲಿ ${solved.length} ಸಿಕ್ಕಿವೆ',
                '${widget.images.length} में से ${solved.length} जोड़ियाँ मिलीं',
              )),
              textAlign: TextAlign.center,
            ),
          ),
        if (complete) _GameComplete(restart: restart),
      ],
    );
  }

  Widget _memoryCard(int slot, int kind, double height) {
    final matched = solved.contains(kind);
    final shown = preview || matched || open.contains(slot);
    final item = widget.images[kind];
    final name = gameCopy(item.description);
    final label = gameCopy((
      'Card ${slot + 1}',
      'ಕಾರ್ಡ್ ${slot + 1}',
      'कार्ड ${slot + 1}',
    ));
    return _GameTile(
      key: ValueKey('memory_card_$slot'),
      label: shown || verbal ? '$label. $name' : label,
      selected: shown && !preview,
      onTap: preview || matched || open.contains(slot) || open.length == 2
          ? null
          : () => turn(slot),
      child: AnimatedSwitcher(
        duration: _reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        transitionBuilder: (child, animation) => AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, face) => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .002)
              ..rotateY((1 - animation.value) * math.pi / 2),
            child: face,
          ),
        ),
        child: SizedBox.expand(
          key: ValueKey(shown),
          child: shown
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    QuizArtwork(
                      path: item.path,
                      maxHeight: height - 8,
                      radius: 8,
                    ),
                    if (matched)
                      const Align(
                        alignment: AlignmentDirectional.bottomEnd,
                        child: Icon(Icons.check_circle_rounded, size: 22),
                      ),
                  ],
                )
              : Center(
                  child: verbal
                      ? Text(name, textAlign: TextAlign.center)
                      : const QuizLotusMedallion(size: 35, animate: false),
                ),
        ),
      ),
    );
  }
}

class _PuzzleBoard extends StatefulWidget {
  const _PuzzleBoard({
    required this.path,
    required this.onCompletion,
    this.initialOrder,
  });
  final String path;
  final ValueChanged<bool> onCompletion;
  final List<int>? initialOrder;
  @override
  State<_PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<_PuzzleBoard> {
  static const correct = [0, 1, 2, 3];
  late List<int> order = widget.initialOrder == null
      ? _shuffle(correct)
      : List<int>.of(widget.initialOrder!);
  int? selected;
  bool reference = false;
  bool clues = false;
  bool get complete => correct.every((i) => order[i] == i);

  void swap(int from, int to) {
    if (complete || from == to) return;
    setState(() {
      final held = order[from];
      order[from] = order[to];
      order[to] = held;
      selected = null;
    });
    if (complete) widget.onCompletion(true);
  }

  void select(int slot) {
    final from = selected;
    if (from != null && from != slot) {
      swap(from, slot);
    } else {
      setState(() => selected = from == null ? slot : null);
    }
  }

  String location(int index) => gameCopy(
    const [
      ('top left', 'ಮೇಲಿನ ಎಡ', 'ऊपर बाएँ'),
      ('top right', 'ಮೇಲಿನ ಬಲ', 'ऊपर दाएँ'),
      ('bottom left', 'ಕೆಳಗಿನ ಎಡ', 'नीचे बाएँ'),
      ('bottom right', 'ಕೆಳಗಿನ ಬಲ', 'नीचे दाएँ'),
    ][index],
  );

  @override
  Widget build(BuildContext context) {
    final ratio = storyArtworkAspectRatio(widget.path)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          gameCopy((
            'Put the four pieces together. Tap two pieces to swap them, or hold and drag.',
            'ನಾಲ್ಕು ತುಂಡುಗಳನ್ನು ಜೋಡಿಸಿ. ಎರಡು ತುಂಡುಗಳನ್ನು ಒತ್ತಿ ಬದಲಿಸಿ, ಅಥವಾ ಹಿಡಿದು ಎಳೆಯಿರಿ.',
            'चार टुकड़े जोड़ो। दो टुकड़ों पर टैप करके जगह बदलो, या दबाकर खींचो।',
          )),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            TextButton(
              key: const ValueKey('puzzle_reference'),
              onPressed: () => setState(() => reference = !reference),
              child: Text(
                reference
                    ? gameCopy((
                        'Hide reference',
                        'ಮಾದರಿ ಚಿತ್ರ ಮರೆಮಾಡಿ',
                        'नमूना छिपाओ',
                      ))
                    : gameCopy((
                        'Show reference',
                        'ಮಾದರಿ ಚಿತ್ರ ನೋಡಿ',
                        'नमूना देखो',
                      )),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => clues = !clues),
              child: Text(
                clues
                    ? gameCopy((
                        'Hide piece clues',
                        'ತುಂಡಿನ ಸುಳಿವು ಮರೆಮಾಡಿ',
                        'टुकड़ों के संकेत छिपाओ',
                      ))
                    : gameCopy((
                        'Show piece clues',
                        'ತುಂಡಿನ ಸುಳಿವು ನೋಡಿ',
                        'टुकड़ों के संकेत देखो',
                      )),
              ),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 7.0;
            final width = (constraints.maxWidth - gap) / 2;
            final height = width / ratio;
            final reduced = _reduced(context);
            final cache = (width * 2 * MediaQuery.devicePixelRatioOf(context))
                .ceil()
                .clamp(1, 1200);
            if (complete) {
              return AnimatedSwitcher(
                duration: _reduced(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 420),
                child: ClipRRect(
                  key: const ValueKey('puzzle_completed_picture'),
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    widget.path,
                    width: constraints.maxWidth,
                    height: constraints.maxWidth / ratio,
                    fit: BoxFit.contain,
                    semanticLabel: gameCopy((
                      'The completed story picture',
                      'ಪೂರ್ಣಗೊಂಡ ಕಥೆಯ ಚಿತ್ರ',
                      'कहानी का पूरा चित्र',
                    )),
                  ),
                ),
              );
            }
            final pieces = Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (slot, piece) in order.indexed)
                  SizedBox(
                    width: width,
                    height: height,
                    child: DragTarget<int>(
                      onWillAcceptWithDetails: (move) =>
                          !complete && move.data != slot,
                      onAcceptWithDetails: (move) => swap(move.data, slot),
                      builder: (context, target, rejected) {
                        Widget tile({required bool interactive}) => _GameTile(
                          key: interactive
                              ? ValueKey('puzzle_slot_$slot')
                              : null,
                          label: gameCopy((
                            '${location(slot)} slot, ${location(piece)} piece',
                            '${location(slot)} ಸ್ಥಾನ, ${location(piece)} ತುಂಡು',
                            '${location(slot)} की जगह, ${location(piece)} का टुकड़ा',
                          )),
                          onTap: interactive && !complete
                              ? () => select(slot)
                              : null,
                          selected: selected == slot || target.isNotEmpty,
                          child: AnimatedSwitcher(
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 165),
                            child: KeyedSubtree(
                              key: ValueKey(piece),
                              child: _PuzzlePiece(
                                path: widget.path,
                                index: piece,
                                cacheWidth: cache,
                              ),
                            ),
                          ),
                        );
                        if (complete) return tile(interactive: true);
                        return LongPressDraggable<int>(
                          data: slot,
                          maxSimultaneousDrags: 1,
                          feedback: Material(
                            type: MaterialType.transparency,
                            child: SizedBox(
                              width: width,
                              height: height,
                              child: tile(interactive: false),
                            ),
                          ),
                          child: tile(interactive: true),
                        );
                      },
                    ),
                  ),
              ],
            );
            return Column(
              children: [
                if (reference) ...[
                  Image.asset(
                    key: const ValueKey('puzzle_reference_image'),
                    widget.path,
                    width: constraints.maxWidth,
                    height: 140,
                    cacheWidth: cache,
                    fit: BoxFit.contain,
                    semanticLabel: gameCopy((
                      'Reference picture',
                      'ಮಾದರಿ ಚಿತ್ರ',
                      'नमूना चित्र',
                    )),
                  ),
                  const SizedBox(height: 12),
                ],
                pieces,
              ],
            );
          },
        ),
        if (clues)
          for (final (slot, piece) in order.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                gameCopy((
                  '${location(slot)} slot · ${location(piece)} piece',
                  '${location(slot)} ಸ್ಥಾನ · ${location(piece)} ತುಂಡು',
                  '${location(slot)} की जगह · ${location(piece)} का टुकड़ा',
                )),
              ),
            ),
        if (complete)
          _GameComplete(
            restart: () {
              setState(() {
                order = _shuffle(correct);
                selected = null;
              });
              widget.onCompletion(false);
            },
          ),
      ],
    );
  }
}

class _PuzzlePiece extends StatelessWidget {
  const _PuzzlePiece({
    required this.path,
    required this.index,
    required this.cacheWidth,
  });
  final String path;
  final int index, cacheWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: bounds.maxWidth * 2,
        maxWidth: bounds.maxWidth * 2,
        minHeight: bounds.maxHeight * 2,
        maxHeight: bounds.maxHeight * 2,
        child: Transform.translate(
          offset: Offset(
            -(index % 2) * bounds.maxWidth,
            -(index ~/ 2) * bounds.maxHeight,
          ),
          child: Image.asset(path, cacheWidth: cacheWidth, fit: BoxFit.fill),
        ),
      ),
    ),
  );
}

class _GameTile extends StatelessWidget {
  const _GameTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      onTap: onTap,
      child: SpringPressFeedback.builder(
        enabled: onTap != null,
        builder: (context, states) => GlassSurface(
          borderRadius: radius,
          fill: colors.surface.withValues(alpha: .22),
          blurSigma: 9,
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              statesController: states,
              onTap: onTap,
              child: Padding(padding: const EdgeInsets.all(3), child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameComplete extends StatelessWidget {
  const _GameComplete({required this.restart});
  final VoidCallback restart;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 12),
      const QuizLotusMedallion(size: 50),
      Semantics(
        key: const ValueKey('learning_game_complete'),
        liveRegion: true,
        child: Text(
          gameCopy((
            'You put it together!',
            'ನೀನು ಜೋಡಿಸಿದೆ!',
            'तुमने जोड़ लिया!',
          )),
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
      ),
      TextButton(
        onPressed: restart,
        child: Text(gameCopy(('Play again', 'ಮತ್ತೆ ಆಡಿ', 'फिर खेलो'))),
      ),
    ],
  );
}
