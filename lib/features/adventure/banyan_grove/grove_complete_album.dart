import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grove_atmosphere.dart';
import 'grove_content.dart';
import 'grove_expansion.dart';
import 'grove_flow_viewport.dart';
import 'grove_regions.dart';
import 'grove_station_stage.dart';
import 'grove_widgets.dart';

/// Complete clothbound illustrated Discovery Album containing **all 24
/// Tirthankaras** in traditional canonical sequence (1..24), organized into
/// the six Lanchhana Forest regions from the single authoritative catalog.
///
/// Features:
/// - Overall progress strip & thin golden progress bar (`X / 23 discovered ·
///   #15 awaiting artwork review`).
/// - Interactive emerald-glass region index pills with live per-region progress
///   (`Banyan Grove 4/4`, `Lotus Wetlands 2/4`, ...).
/// - Distinct states: Discovered (full artwork, learning text, recall badge,
///   Visit station), Undiscovered (respectful botanical veil + Go to region),
///   and Artwork Pending (#15 Dharmanatha — never displays unreviewed art).
/// - Gentle 3D page-turn feel in portrait single-page and landscape spread.
class CompleteForestAlbumBook extends StatefulWidget {
  const CompleteForestAlbumBook({
    super.key,
    required this.entries,
    required this.languageCode,
    required this.exploredIds,
    required this.recalledIds,
    required this.regionCounts,
    required this.initialRegionId,
    this.initialEntryId,
    required this.wide,
    required this.reducedMotion,
    required this.headingBuilder,
    required this.onVisitEntry,
  });

  final List<ForestAlbumEntry> entries;
  final String languageCode;
  final Set<String> exploredIds;
  final Set<String> recalledIds;
  final Map<String, (int done, int total)> regionCounts;
  final String initialRegionId;
  final String? initialEntryId;
  final bool wide;
  final bool reducedMotion;
  final Widget Function(String text, {double size, Color color}) headingBuilder;
  final ValueChanged<ForestAlbumEntry> onVisitEntry;

  @override
  State<CompleteForestAlbumBook> createState() =>
      _CompleteForestAlbumBookState();
}

class _CompleteForestAlbumBookState extends State<CompleteForestAlbumBook> {
  late int _currentIndex = _initialIndex();
  late final PageController _pager = PageController(initialPage: _currentIndex);
  final Set<String> _quickCheckHidden = <String>{};
  double _pagePosition = 0;

  String _t(GroveCopy copy) => groveText(copy, widget.languageCode);

  int _initialIndex() {
    final index = widget.entries.indexWhere(
      (entry) => entry.id == widget.initialEntryId,
    );
    return index < 0 ? _firstIndexForRegion(widget.initialRegionId) : index;
  }

  int _firstIndexForRegion(String regionId) {
    final idx = widget.entries.indexWhere((e) => e.regionId == regionId);
    return idx < 0 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _pagePosition = _currentIndex.toDouble();
    _pager.addListener(_onScroll);
  }

  void _onScroll() {
    if (!mounted || !_pager.hasClients) return;
    final p = _pager.page;
    if (p != null && (p - _pagePosition).abs() > 0.001) {
      setState(() => _pagePosition = p);
    }
  }

  void _goTo(int index) {
    if (!_pager.hasClients || widget.entries.isEmpty) return;
    final target = index.clamp(0, widget.entries.length - 1).toInt();
    final reduce =
        widget.reducedMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    if (reduce) {
      _pager.jumpToPage(target);
    } else {
      _pager.animateToPage(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pager.removeListener(_onScroll);
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        widget.reducedMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final entries = widget.entries;
    final total = entries.length;
    final playableTotal = entries.where((e) => e.playable).length;
    final discoveredTotal = entries
        .where((e) => e.playable && widget.exploredIds.contains(e.id))
        .length;
    final activeEntry = entries[_currentIndex.clamp(0, total - 1)];
    final fraction = playableTotal == 0 ? 0.0 : discoveredTotal / playableTotal;

    return Column(
      children: [
        // 1. Overall progress summary + horizontal emerald-glass Region Index
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xaa112f20),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: groveGoldBright.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        _t((
                          '$discoveredTotal discovered · $playableTotal available · $total total',
                          '$discoveredTotal ನೋಡಲಾಗಿದೆ · $playableTotal ಲಭ್ಯ · ಒಟ್ಟು $total',
                          '$discoveredTotal खोजे गए · $playableTotal उपलब्ध · कुल $total',
                        )),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: groveGoldBright,
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 38,
                      height: 6,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: fraction.clamp(0.0, 1.0),
                          backgroundColor: grovePaper.withValues(alpha: 0.18),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            groveGoldBright,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height:
                    44 *
                    MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.35),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: groveRegionIds.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final rId = groveRegionIds[i];
                    final selected = activeEntry.regionId == rId;
                    final count = widget.regionCounts[rId];
                    final suffix = count == null
                        ? ''
                        : ' ${count.$1}/${count.$2}';
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: '${_t(groveRegionNames[i])}$suffix',
                      child: InkWell(
                        key: ValueKey('album-region-$rId'),
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _goTo(_firstIndexForRegion(rId)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xe0e8be6c)
                                : const Color(0x9a123222),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected
                                  ? groveGoldBright
                                  : groveGold.withValues(alpha: 0.42),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${_t(groveRegionNames[i])}$suffix',
                            style: TextStyle(
                              color: selected ? groveInk : grovePaper,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        // 2. Clothbound illustrated book pages (all 24 Tirthankaras!)
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              widget.wide ? 18 : 12,
              4,
              widget.wide ? 18 : 12,
              4,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.wide ? 820 : 480),
                child: _bookShell(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PageView.builder(
                        controller: _pager,
                        itemCount: total,
                        onPageChanged: (index) {
                          if (mounted) setState(() => _currentIndex = index);
                        },
                        itemBuilder: (_, index) {
                          final entry = entries[index];
                          final delta = (index - _pagePosition).clamp(
                            -1.0,
                            1.0,
                          );
                          final page = widget.wide
                              ? _landscapeSpread(entry)
                              : _portraitFolio(entry);
                          if (reduce) return page;
                          return Opacity(
                            opacity: (1.0 - delta.abs() * 0.28).clamp(
                              0.68,
                              1.0,
                            ),
                            child: Transform(
                              alignment: delta < 0
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0012)
                                ..rotateY(delta * 0.22),
                              child: page,
                            ),
                          );
                        },
                      ),
                      if (_currentIndex > 0)
                        Positioned(
                          left: 4,
                          top: 0,
                          bottom: 0,
                          child: Align(
                            alignment: Alignment(0, widget.wide ? 0 : -0.45),
                            child: _BookArrow(
                              key: const ValueKey('album-24-prev'),
                              icon: Icons.chevron_left_rounded,
                              label: _t((
                                'Previous page',
                                'ಹಿಂದಿನ ಪುಟ',
                                'पिछला पृष्ठ',
                              )),
                              onTap: () => _goTo(_currentIndex - 1),
                            ),
                          ),
                        ),
                      if (_currentIndex < total - 1)
                        Positioned(
                          right: 4,
                          top: 0,
                          bottom: 0,
                          child: Align(
                            alignment: Alignment(0, widget.wide ? 0 : -0.45),
                            child: _BookArrow(
                              key: const ValueKey('album-24-next'),
                              icon: Icons.chevron_right_rounded,
                              label: _t((
                                'Next page',
                                'ಮುಂದಿನ ಪುಟ',
                                'अगला पृष्ठ',
                              )),
                              onTap: () => _goTo(_currentIndex + 1),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // 3. Compact 1..24 horizontal index chips (48x40 accessible targets)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
          child: SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: total,
              separatorBuilder: (_, _) => const SizedBox(width: 5),
              itemBuilder: (_, i) {
                final entry = entries[i];
                final selected = i == _currentIndex;
                final disc =
                    entry.playable && widget.exploredIds.contains(entry.id);
                return Semantics(
                  button: true,
                  selected: selected,
                  label: '${entry.sequence}. ${_t(entry.name)}',
                  child: InkWell(
                    key: ValueKey('album-entry-${entry.sequence}'),
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _goTo(i),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? const Color(0xffe8be6c)
                            : disc
                            ? const Color(0xdc21553b)
                            : const Color(0x9a133122),
                        border: Border.all(
                          color: selected
                              ? groveGoldBright
                              : entry.artworkPending
                              ? grovePaper.withValues(alpha: 0.25)
                              : disc
                              ? groveGoldBright.withValues(alpha: 0.72)
                              : groveGold.withValues(alpha: 0.36),
                          width: selected ? 2.0 : 1.0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${entry.sequence}',
                        style: TextStyle(
                          color: selected ? groveInk : grovePaper,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _bookShell({required Widget child}) => Container(
    padding: const EdgeInsets.fromLTRB(5, 4, 5, 6),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff143423), Color(0xff1d4630), Color(0xff112b1d)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(
        color: groveGoldBright.withValues(alpha: 0.65),
        width: 1.8,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x8804100a),
          blurRadius: 24,
          offset: Offset(0, 12),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xfffaf3e2), Color(0xfff3e7cb)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: child,
      ),
    ),
  );

  Widget _portraitFolio(ForestAlbumEntry entry) {
    final regionIdx = groveRegionIds.indexOf(entry.regionId);
    final regionName = regionIdx >= 0
        ? _t(groveRegionNames[regionIdx])
        : entry.regionId;
    final discovered = entry.playable && widget.exploredIds.contains(entry.id);
    final recalled = entry.playable && widget.recalledIds.contains(entry.id);
    final statusText = entry.artworkPending
        ? _t((
            'Artwork under review',
            'ಚಿತ್ರ ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ',
            'चित्र समीक्षा में है',
          ))
        : recalled
        ? _t((
            'Both-way recalled',
            'ಎರಡೂ ದಿಕ್ಕಿನಲ್ಲಿ ನೆನಪು',
            'दोनों दिशाओं में याद',
          ))
        : discovered
        ? _t(('Discovered', 'ನೋಡಲಾಗಿದೆ', 'खोजा गया'))
        : _t(('Not explored yet', 'ಇನ್ನೂ ಅನ್ವೇಷಿಸಿಲ್ಲ', 'अभी खोजा नहीं गया'));

    return GroveFlowViewport(
      maxWidth: 460,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      gap: 10,
      body: (_, bounds) {
        final plateH = math.min(
          212.0,
          math.max(132.0, bounds.maxHeight * 0.37),
        );
        final hidden = entry.playable && _quickCheckHidden.contains(entry.id);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${entry.sequence} / ${widget.entries.length}  ·  $regionName',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: groveTeak.withValues(alpha: 0.80),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: plateH,
              width: double.infinity,
              child: _entryPlate(entry, entry.playable && !hidden),
            ),
            const SizedBox(height: 6),
            Text(
              '${_t(banyanOrdinal(entry.sequence))} ${_t(('Tirthankara', 'ತೀರ್ಥಂಕರರು', 'तीर्थंकर'))}',
              style: const TextStyle(
                color: Color(0xff9c631c),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 1),
            widget.headingBuilder(_t(entry.name), size: 21, color: groveInk),
            const SizedBox(height: 5),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                if (!hidden)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 4.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffe8d8b5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: groveGold.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Text(
                      '${_t(('Lanchhana', 'ಲಾಂಛನ', 'लांछन'))} — ${_t(entry.lanchhana)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: groveInk,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: discovered
                        ? const Color(0xffd7ebd8)
                        : const Color(0xffeae4d5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: discovered
                          ? const Color(0xff1e5633)
                          : const Color(0xff6b5d47),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              hidden
                  ? _t((
                      'Can you recall the Lanchhana for ${_t(entry.name)}? Tap Show emblem when ready.',
                      '${_t(entry.name)} ಅವರ ಲಾಂಛನವನ್ನು ನೆನಪಿಸಿಕೊಳ್ಳಬಲ್ಲಿರಾ? ಸಿದ್ಧವಾದಾಗ ತೋರಿಸಿ ಒತ್ತಿ.',
                      'क्या आपको ${_t(entry.name)} का लांछन याद है? तैयार होने पर दिखाएँ दबाएँ।',
                    ))
                  : _t(entry.sentence),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: groveInk,
                fontSize: 13.5,
                height: 1.32,
              ),
            ),
            if (entry.playable && !hidden && entry.record != null) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffe8eedf),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xff527a56).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.visibility_outlined,
                      size: 16,
                      color: Color(0xff235434),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        _t(entry.record!.featureHint),
                        style: const TextStyle(
                          color: Color(0xff234530),
                          fontSize: 12.8,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
      footer: entry.playable
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: GroveButton(
                    key: ValueKey('album-24-recall-${entry.id}'),
                    label: _quickCheckHidden.contains(entry.id)
                        ? _t(('Show emblem', 'ತೋರಿಸಿ', 'दिखाएँ'))
                        : _t(('Quick check', 'ಪರೀಕ್ಷೆ', 'जाँच')),
                    compact: true,
                    leading: _quickCheckHidden.contains(entry.id)
                        ? Icons.visibility_rounded
                        : Icons.help_outline_rounded,
                    onPressed: () => setState(() {
                      if (_quickCheckHidden.contains(entry.id)) {
                        _quickCheckHidden.remove(entry.id);
                      } else {
                        _quickCheckHidden.add(entry.id);
                      }
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: GroveButton(
                    key: ValueKey('album-24-visit-${entry.id}'),
                    label: discovered
                        ? _t(('Visit station', 'ತಾಣ ನೋಡಿ', 'पड़ाव देखें'))
                        : _t(('Explore', 'ಅನ್ವೇಷಿಸಿ', 'खोजें')),
                    compact: true,
                    leading: Icons.explore_outlined,
                    onPressed: () => widget.onVisitEntry(entry),
                  ),
                ),
              ],
            )
          : null,
    );
  }

  Widget _landscapeSpread(ForestAlbumEntry entry) {
    final regionIdx = groveRegionIds.indexOf(entry.regionId);
    final regionName = regionIdx >= 0
        ? _t(groveRegionNames[regionIdx])
        : entry.regionId;
    final discovered = entry.playable && widget.exploredIds.contains(entry.id);
    final hidden = entry.playable && _quickCheckHidden.contains(entry.id);
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
            child: Column(
              children: [
                Text(
                  '${entry.sequence} / ${widget.entries.length}  ·  $regionName',
                  style: TextStyle(
                    color: groveTeak.withValues(alpha: 0.78),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(child: _entryPlate(entry, entry.playable && !hidden)),
              ],
            ),
          ),
        ),
        Container(width: 1, color: groveGold.withValues(alpha: 0.4)),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_t(banyanOrdinal(entry.sequence))} ${_t(('Tirthankara', 'ತೀರ್ಥಂಕರರು', 'तीर्थंकर'))}',
                  style: const TextStyle(
                    color: Color(0xff9c631c),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                widget.headingBuilder(
                  _t(entry.name),
                  size: 22,
                  color: groveInk,
                ),
                const SizedBox(height: 8),
                if (!hidden)
                  Text(
                    '${_t(('Lanchhana', 'ಲಾಂಛನ', 'लांछन'))} — ${_t(entry.lanchhana)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: groveInk,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  hidden
                      ? _t((
                          'Can you recall the Lanchhana for ${_t(entry.name)}? Tap Show emblem when ready.',
                          '${_t(entry.name)} ಅವರ ಲಾಂಛನವನ್ನು ನೆನಪಿಸಿಕೊಳ್ಳಬಲ್ಲಿರಾ? ಸಿದ್ಧವಾದಾಗ ತೋರಿಸಿ ಒತ್ತಿ.',
                          'क्या आपको ${_t(entry.name)} का लांछन याद है? तैयार होने पर दिखाएँ दबाएँ।',
                        ))
                      : _t(entry.sentence),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: groveInk,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                if (entry.playable) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      GroveButton(
                        compact: true,
                        leading: hidden
                            ? Icons.visibility_rounded
                            : Icons.help_outline_rounded,
                        label: hidden
                            ? _t(('Show emblem', 'ತೋರಿಸಿ', 'दिखाएँ'))
                            : _t(('Quick check', 'ಪರೀಕ್ಷೆ', 'जाँच')),
                        onPressed: () => setState(() {
                          if (_quickCheckHidden.contains(entry.id)) {
                            _quickCheckHidden.remove(entry.id);
                          } else {
                            _quickCheckHidden.add(entry.id);
                          }
                        }),
                      ),
                      GroveButton(
                        compact: true,
                        leading: Icons.explore_outlined,
                        label: discovered
                            ? _t(('Visit station', 'ತಾಣ ನೋಡಿ', 'पड़ाव देखें'))
                            : _t((
                                'Explore in $regionName',
                                '$regionName ನೋಡಿ',
                                '$regionName में खोजें',
                              )),
                        onPressed: () => widget.onVisitEntry(entry),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _entryPlate(ForestAlbumEntry entry, bool discovered) {
    final rec = entry.record;
    if (entry.artworkPending || rec == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xffeae0c9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: groveGold.withValues(alpha: 0.45)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.hourglass_empty_rounded,
                size: 38,
                color: groveTeak,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  _t((
                    '${entry.sequence}. ${_t(entry.lanchhana)}\nAwaiting religious review',
                    '${entry.sequence}. ${_t(entry.lanchhana)}\nಧಾರ್ಮಿಕ ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ',
                    '${entry.sequence}. ${_t(entry.lanchhana)}\nधार्मिक समीक्षा प्रतीक्षित',
                  )),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: groveTeak,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            groveStationBgAsset(rec),
            cacheWidth: 520,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xffdce7d1)),
          ),
          if (discovered)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Image.asset(
                rec.assetPath,
                cacheWidth: 460,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.park_outlined, size: 42, color: groveTeak),
              ),
            )
          else
            ColoredBox(
              color: const Color(0xb81a3d29),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.spa_outlined,
                      size: 40,
                      color: groveGoldBright.withValues(alpha: 0.85),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _t((
                        'Tap Show emblem to check',
                        'ನೋಡಲು ತೋರಿಸಿ ಒತ್ತಿ',
                        'देखने के लिए दिखाएँ दबाएँ',
                      )),
                      style: const TextStyle(
                        color: grovePaper,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BookArrow extends StatelessWidget {
  const _BookArrow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x99123121),
          border: Border.all(color: groveGoldBright.withValues(alpha: 0.55)),
        ),
        child: Icon(icon, color: grovePaper, size: 26),
      ),
    ),
  );
}
