import 'dart:async';

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'content.dart';
import 'game.dart';
import 'rules.dart';
import 'sound.dart';
import 'store.dart';

const _ink = Color(0xff18382e),
    _cream = Color(0xfffff6da),
    _gold = Color(0xffffcf69),
    _pine = Color(0xff14513e);
const _shade = [
  BoxShadow(color: Color(0x4515231a), offset: Offset(0, 4), blurRadius: 10),
];

/// One widget and one lease per mounted adventure. Settings and dialogue only
/// rebuild the overlay. Normal entrypoints do not import the review launcher.
class TrailRoute extends StatefulWidget {
  const TrailRoute({super.key, this.exit, this.meter, this.openGame});
  final VoidCallback? exit;
  final Meter? meter;
  final Future<HomeGame> Function()? openGame;
  @override
  State<TrailRoute> createState() => _TrailRouteState();
}

class _TrailRouteState extends State<TrailRoute> {
  HomeGame? game;
  late Future<HomeGame> loading;
  bool _leaving = false;
  @override
  void initState() {
    super.initState();
    loading = _create();
  }

  Future<HomeGame> _create() async {
    final custom = widget.openGame;
    if (custom != null) {
      game = await custom();
    } else {
      final book = await TrailBook.load();
      game = HomeGame(
        book,
        await TrailStore.open(book),
        ForestSound(),
        measure: widget.meter,
      );
    }
    if (!mounted) {
      await game!.shutdown();
    }
    return game!;
  }

  @override
  void dispose() {
    unawaited(game?.shutdown());
    super.dispose();
  }

  Future<void> _leave({bool retry = false}) async {
    if (_leaving) return;
    _leaving = true;
    final previous = game;
    await previous?.shutdown();
    if (!mounted) return;
    if (retry) {
      setState(() {
        game = null;
        loading = _create();
        _leaving = false;
      });
    } else {
      widget.exit?.call();
    }
  }

  Widget _error(HomeGame? g) {
    final localized = g != null && g.loadedScene;
    return ColoredBox(
      color: _ink,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localized
                    ? g.text('lost')
                    : 'Your trail is paused. We couldn’t open this step.',
                style: const TextStyle(color: _cream, fontSize: 20),
              ),
              FilledButton(
                onPressed: () => _leave(retry: true),
                child: Text(localized ? g.text('retry') : 'Try again'),
              ),
              if (widget.exit != null)
                TextButton(
                  onPressed: _leave,
                  child: const Text('BALNADU', style: TextStyle(color: _cream)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: _ink,
      body: FutureBuilder<HomeGame>(
        future: loading,
        builder: (context, snap) {
          if (snap.hasError) return _error(null);
          final g = snap.data;
          if (g == null || snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: _gold));
          }
          if (g.systemReduced != reduce) g.motionPreference(reduce);
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (pop, _) {
              if (!pop && g.loadedScene) g.menu(!g.stopped);
            },
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    g.menu(!g.stopped),
                const SingleActivator(LogicalKeyboardKey.space): () {
                  if (g.loadedScene) g.request(g.primary);
                },
                const SingleActivator(LogicalKeyboardKey.arrowLeft): g.cancel,
              },
              child: Focus(
                autofocus: true,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: GameWidget(
                        key: ObjectKey(g),
                        game: g,
                        autofocus: false,
                      ),
                    ),
                    ValueListenableBuilder(
                      valueListenable: g.ui,
                      builder: (context, _, child) {
                        if (g.failed) return _error(g);
                        if (!g.loadedScene) {
                          return const Center(
                            child: CircularProgressIndicator(color: _gold),
                          );
                        }
                        return _Overlay(
                          g,
                          exit: widget.exit == null ? null : _leave,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay(this.g, {this.exit});
  final HomeGame g;
  final VoidCallback? exit;
  String t(String id) => g.text(id);
  static final _themes = <Language, ThemeData>{};
  ThemeData _theme() =>
      _themes.putIfAbsent(g.state.options.language, _makeTheme);
  ThemeData _makeTheme() {
    final family = switch (g.state.options.language) {
      Language.en => 'Nunito',
      Language.kn => 'NotoSansKannada',
      Language.hi => 'NotoSansDevanagari',
    };
    return ThemeData(
      fontFamily: family,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _pine,
        primary: _pine,
        surface: _cream,
        onSurface: _ink,
      ),
    );
  }

  Widget _button(
    String label,
    IconData icon,
    VoidCallback press, {
    bool small = false,
    Color fill = _cream,
    bool circle = false,
  }) {
    return Semantics(
      button: true,
      label: label,
      onTap: press,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: _shade,
        ),
        child: Material(
          color: fill,
          shape: const StadiumBorder(
            side: BorderSide(color: Color(0x99ffffff), width: 1.5),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: press,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: 50,
                minHeight: small ? 49 : 56,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: circle ? 10 : 19,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!circle) ...[
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w900,
                            fontSize: small ? 16 : 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Icon(icon, size: 25, color: _ink),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _speech(String who, String line, {bool next = false}) {
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 415),
        padding: const EdgeInsets.fromLTRB(22, 15, 13, 18),
        decoration: BoxDecoration(
          color: _cream,
          borderRadius: BorderRadius.circular(27),
          boxShadow: _shade,
          border: Border.all(width: 2, color: Colors.white70),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.spa_rounded, size: 19, color: _pine),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t(who),
                    style: const TextStyle(
                      fontSize: 16,
                      color: _pine,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (next)
                  IconButton(
                    onPressed: g.repeat,
                    tooltip: t('repeat'),
                    icon: const Icon(Icons.replay_rounded, color: _pine),
                  ),
                if (next)
                  Text(
                    '${g.state.line + 1} / ${g.scene.lines.length}  ',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _pine,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                t(line),
                style: const TextStyle(
                  fontSize: 20,
                  height: 1.33,
                  color: _ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions() {
    if (g.locked && !g.stopped) return const SizedBox(height: 56);
    if (g.marker != null || g.player.moving) {
      return _button(t('stop'), Icons.pause_rounded, g.cancel);
    }
    final action = g.primary, second = g.secondary;
    final label = switch (action) {
      HomeAction.home => 'back',
      HomeAction.mother => 'talk',
      HomeAction.next =>
        g.state.line == g.scene.lines.length - 1 ? 'go' : 'next',
      _ => action.name,
    };
    final icon = switch (action) {
      HomeAction.home => Icons.home_rounded,
      HomeAction.mother => Icons.chat_bubble_rounded,
      HomeAction.visitor => Icons.search_rounded,
      HomeAction.collect => Icons.front_hand_rounded,
      HomeAction.share => Icons.shopping_basket_rounded,
      _ => Icons.arrow_forward_rounded,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (second != null) ...[
          _button(
            t(second == HomeAction.grove ? 'leave' : 'putBack'),
            second == HomeAction.grove
                ? Icons.east_rounded
                : Icons.undo_rounded,
            () => g.request(second),
            small: true,
          ),
          const SizedBox(height: 10),
        ],
        _button(t(label), icon, () => g.request(action), fill: _gold),
      ],
    );
  }

  Widget _settings() {
    final o = g.state.options;
    void change({
      bool? music,
      bool? sounds,
      bool? reduced,
      Language? language,
    }) {
      g.configure((
        language: language ?? o.language,
        music: music ?? o.music,
        sounds: sounds ?? o.sounds,
        reduced: reduced ?? o.reduced,
      ));
    }

    Widget option(
      String key,
      IconData icon,
      bool value,
      ValueChanged<bool>? fn,
    ) => Material(
      type: MaterialType.transparency,
      child: SwitchListTile(
        secondary: Icon(icon, color: _pine),
        title: Text(
          t(key),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        value: value,
        onChanged: fn,
      ),
    );
    return ColoredBox(
      color: const Color(0x94152e27),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: _cream,
                borderRadius: BorderRadius.circular(32),
              ),
              padding: const EdgeInsets.all(15),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    t('pause'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                  option(
                    'music',
                    Icons.music_note_rounded,
                    o.music,
                    (b) => change(music: b),
                  ),
                  option(
                    'sounds',
                    Icons.volume_up_rounded,
                    o.sounds,
                    (b) => change(sounds: b),
                  ),
                  option(
                    'reduced',
                    Icons.motion_photos_off_rounded,
                    o.reduced || g.systemReduced,
                    g.systemReduced ? null : (b) => change(reduced: b),
                  ),
                  const Divider(),
                  Text(
                    t('language'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Wrap(
                    spacing: 7,
                    children: [
                      for (final l in Language.values)
                        ChoiceChip(
                          showCheckmark: false,
                          selected: o.language == l,
                          label: Text(
                            ['English', 'ಕನ್ನಡ', 'हिन्दी'][l.index],
                            style: TextStyle(
                              fontFamily: [
                                'Nunito',
                                'NotoSansKannada',
                                'NotoSansDevanagari',
                              ][l.index],
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          onSelected: (_) => change(language: l),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _button(
                    t('resume'),
                    Icons.play_arrow_rounded,
                    () => g.menu(false),
                    fill: _gold,
                  ),
                  if (exit != null)
                    TextButton(onPressed: exit, child: Text(t('app'))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = g.state.talking ? g.scene.lines[g.state.line] : null;
    final isEdge = g.state.arrived;
    return Theme(
      data: _theme(),
      child: DefaultTextStyle(
        style: _theme().textTheme.bodyLarge!,
        child: g.stopped
            ? _settings()
            : Stack(
                fit: StackFit.expand,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTapUp: (d) => g.tap(d.localPosition),
                  ),
                  SafeArea(
                    minimum: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        return Stack(
                          children: [
                            Align(
                              alignment: Alignment.topCenter,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        13,
                                        8,
                                        17,
                                        8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _ink.withValues(alpha: .91),
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.eco_rounded,
                                            color: _gold,
                                          ),
                                          const SizedBox(width: 7),
                                          Flexible(
                                            child: Text(
                                              t(isEdge ? 'grove' : 'home'),
                                              style: const TextStyle(
                                                color: _cream,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 17,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _button(
                                    t('pause'),
                                    Icons.pause_rounded,
                                    () => g.menu(true),
                                    circle: true,
                                    small: true,
                                  ),
                                ],
                              ),
                            ),
                            if (line != null || isEdge || g.message != null)
                              Positioned(
                                top: 64,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: (box.maxHeight * .41 - 50)
                                          .clamp(90, 430),
                                    ),
                                    child: SingleChildScrollView(
                                      child: GestureDetector(
                                        onTap: line == null
                                            ? null
                                            : () => g.request(HomeAction.next),
                                        excludeFromSemantics: true,
                                        child: _speech(
                                          line?.speaker.name ?? 'minku',
                                          line?.text ??
                                              (isEdge ? 'arrive' : g.message!),
                                          next: line != null,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight: box.maxHeight * .29,
                                ),
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _actions(),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
