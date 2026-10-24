import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass.dart';
import 'lab_widgets.dart';

/// Standalone preview: no Firebase, profiles, persistence, or reader services.
class BalnaduMotionLab extends StatefulWidget {
  const BalnaduMotionLab({super.key});
  @override
  State<BalnaduMotionLab> createState() => _BalnaduMotionLabState();
}

class _BalnaduMotionLabState extends State<BalnaduMotionLab> {
  bool _dark = false, _reduced = false, _loading = false, _disabled = false;
  AppColorTheme _palette = AppColorTheme.signature;
  String _language = 'en';
  final _resets = List.filled(5, 0);
  String _feedback = 'Touch a control to explore.';
  List<String> get _copy => switch (_language) {
    'kn' => [
      'ಓದಿ',
      'ಕಥೆ ಓದಿ',
      'ಕಾಮಿಕ್ ಓದಿ',
      'ಕಥೆಗಳು',
      'ಕಾಮಿಕ್ಸ್',
      'ಮೆಚ್ಚಿನವು',
      'ಓದುವುದನ್ನು ಮುಂದುವರಿಸಿ',
    ],
    'hi' => [
      'पढ़ें',
      'कहानी पढ़ें',
      'कॉमिक पढ़ें',
      'कहानियाँ',
      'कॉमिक्स',
      'पसंदीदा',
      'पढ़ना जारी रखें',
    ],
    _ => [
      'Read',
      'Read Story',
      'Read Comic',
      'Stories',
      'Comics',
      'Favorites',
      'Continue Reading',
    ],
  };
  void _message(String value) =>
      setState(() => _feedback = '$value · Preview only');
  @override
  Widget build(BuildContext context) {
    final p = _palette.palette(_dark);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Balnadu Motion Lab',
      theme: AppTheme.forLocale(Locale(_language), p),
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations:
              _reduced || MediaQuery.disableAnimationsOf(context),
        ),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: GlassPageAtmosphere(
            palette: p,
            child: SafeArea(
              child: SingleChildScrollView(
                key: const ValueKey('lab-scroll'),
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        Text(
                          'BALNADU / DESIGN EXPLORATIONS',
                          style: TextStyle(
                            color: p.goldText,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            letterSpacing: 1.7,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Balnadu Motion Lab',
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.6,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'A little play. A quieter kind of magic.',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Five tactile experiments in the familiar Balnadu glass. Nothing here changes your reading journey.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),
                        LabGlass(
                          radius: 24,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Wrap(
                                  spacing: 20,
                                  runSpacing: 12,
                                  children: [
                                    DropdownButton<AppColorTheme>(
                                      value: _palette,
                                      onChanged: (v) =>
                                          setState(() => _palette = v!),
                                      items: AppColorTheme.values
                                          .map(
                                            (v) => DropdownMenuItem(
                                              value: v,
                                              child: Text(v.label),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                    DropdownButton<String>(
                                      value: _language,
                                      onChanged: (v) =>
                                          setState(() => _language = v!),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'en',
                                          child: Text('English'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'kn',
                                          child: Text('ಕನ್ನಡ'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'hi',
                                          child: Text('हिन्दी'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('Dark appearance'),
                                  value: _dark,
                                  onChanged: (v) => setState(() => _dark = v),
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('Reduce motion'),
                                  subtitle: const Text(
                                    'Device accessibility settings always take precedence.',
                                  ),
                                  value: _reduced,
                                  onChanged: (v) =>
                                      setState(() => _reduced = v),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _feedback,
                            key: const ValueKey('lab-feedback'),
                            style: TextStyle(color: p.inkSoft),
                          ),
                        ),
                        _section(
                          0,
                          'Bouncy glass pill',
                          '01',
                          'Hold to compress. Release to settle. Drag away to cancel.',
                          Column(
                            children: [
                              SpringGlassButton(
                                key: ValueKey('bounce-${_resets[0]}'),
                                label: _copy[0],
                                icon: Icons.auto_stories_outlined,
                                loading: _loading,
                                onPressed: _disabled
                                    ? null
                                    : () => _message('Read tapped'),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 10,
                                children: [
                                  FilterChip(
                                    label: const Text('Disabled'),
                                    selected: _disabled,
                                    onSelected: (v) =>
                                        setState(() => _disabled = v),
                                  ),
                                  FilterChip(
                                    label: const Text('Loading'),
                                    selected: _loading,
                                    onSelected: (v) =>
                                        setState(() => _loading = v),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        _section(
                          1,
                          'A story, ready to return to',
                          '02',
                          'One capsule unfolds into a reading companion. Tap outside or press Escape to close.',
                          ExpandingReadingPill(
                            key: ValueKey('resume-${_resets[1]}'),
                            compactLabel: _copy[6],
                            storyLabel: _copy[6],
                            comicLabel: _copy[2],
                            resume: true,
                            onAction: _message,
                          ),
                        ),
                        _section(
                          2,
                          'Magnetic selection',
                          '03',
                          'Tap a destination or slide the selection. Release to snap gently into place.',
                          MagneticSelector(
                            key: ValueKey('selector-${_resets[2]}'),
                            labels: _copy.sublist(3, 6),
                            onChanged: (i) => _message(_copy[i + 3]),
                          ),
                        ),
                        _section(
                          3,
                          'Light at your fingertips',
                          '04',
                          'A quiet rim highlight and 3% compression. The blur stays fixed at 6σ.',
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: LinearGradient(
                                colors: [
                                  p.surfaceVariant,
                                  p.creamCard,
                                  p.softGreenTint,
                                ],
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: SpringGlassButton(
                                key: ValueKey('lighting-${_resets[3]}'),
                                label: _copy[5],
                                icon: Icons.favorite_border_rounded,
                                interactiveLighting: true,
                                onPressed: () => _message('Glass tapped'),
                              ),
                            ),
                          ),
                        ),
                        _section(
                          4,
                          'Choose your reading journey',
                          '05',
                          'Read unfolds into story and comic actions. Both are safe sample actions.',
                          ExpandingReadingPill(
                            key: ValueKey('reading-${_resets[4]}'),
                            compactLabel: _copy[0],
                            storyLabel: _copy[1],
                            comicLabel: _copy[2],
                            onAction: _message,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'MADE FOR EXPLORATION · FLUTTER NATIVE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.5,
                            color: p.inkSoft,
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(
    int index,
    String title,
    String number,
    String note,
    Widget demo,
  ) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5, right: 12),
                child: Text(
                  number,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Reset demo ${index + 1}',
                onPressed: () => setState(() {
                  _resets[index]++;
                  if (index == 0) {
                    _loading = false;
                    _disabled = false;
                  }
                  _feedback = 'Demo ${index + 1} reset.';
                }),
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(note, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 18),
          RepaintBoundary(child: demo),
          const SizedBox(height: 12),
          Divider(color: Theme.of(context).colorScheme.outlineVariant),
        ],
      ),
    ),
  );
}
