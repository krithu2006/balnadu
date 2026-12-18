part of 'screen.dart';

extension _ForestGameViews on _ForestState {
  Widget _hunt(ForestRound round) {
    final target = round.target;
    final options = round.choices;
    final accessible =
        MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.textScalerOf(context).scale(16) > 20;
    final list = _list || accessible;
    void choose(Lanchhana item) {
      if (round.answer != null) return;
      _change(() {
        round.reveal(item.id);
        _discover(target);
      }, feedback: item == target);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pad(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${round.cursor + 1} / ${round.records.length}',
                style: const TextStyle(color: _leaf),
              ),
              Text(name(target), style: _display(27)),
              Text(
                tr((
                  'Find this Tirthankara’s emblem.',
                  'ಈ ತೀರ್ಥಂಕರರ ಲಾಂಛನವನ್ನು ಹುಡುಕಿ.',
                  'इन तीर्थंकर का लांछन खोजें।',
                )),
              ),
            ],
          ),
        ),
        if (list)
          for (final option in options)
            _pad(
              OutlinedButton(
                key: ValueKey('forest_hunt_${option.id}'),
                onPressed: round.answer == null ? () => choose(option) : null,
                child: Row(
                  children: [
                    _Symbol(option, size: 52),
                    const SizedBox(width: 12),
                    Expanded(child: Text(emblem(option))),
                    if (round.answer != null && option == target)
                      const Icon(Icons.check_circle),
                  ],
                ),
              ),
            )
        else
          _ForestScene(
            art: 'clearing',
            aspectRatio: 1.5,
            child: LayoutBuilder(
              builder: (context, bounds) {
                const positions = [
                  Offset(.286, .345),
                  Offset(.613, .345),
                  Offset(.211, .570),
                  Offset(.721, .570),
                  Offset(.15, .82),
                  Offset(.86, .82),
                ];
                final size = (bounds.maxWidth * .145).clamp(48.0, 100.0);
                return Stack(
                  children: [
                    for (final (i, item) in options.indexed)
                      Positioned(
                        left: positions[i].dx * bounds.maxWidth - size / 2,
                        top: positions[i].dy * bounds.maxHeight - size / 2,
                        width: size,
                        height: size,
                        child: _symbolButton(
                          'forest_hunt_${item.id}',
                          item,
                          round.answer == null ? () => choose(item) : null,
                          selected: round.answer == item.id,
                          confirmed: round.answer != null && item == target,
                          confirmation: tr((
                            'Matching emblem',
                            'ಸರಿಯಾದ ಲಾಂಛನ',
                            'सही लांछन',
                          )),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        if (!accessible)
          _pad(
            TextButton.icon(
              key: const ValueKey('forest_hunt_view'),
              onPressed: () => _change(() => _list = !_list),
              icon: Icon(list ? Icons.landscape_outlined : Icons.list_rounded),
              label: Text(
                list
                    ? tr(('Show clearing', 'ತೆರವಾದ ಜಾಗ ತೋರಿಸಿ', 'वन दिखाएँ'))
                    : tr((
                        'Show symbol list',
                        'ಲಾಂಛನಗಳ ಪಟ್ಟಿ ತೋರಿಸಿ',
                        'लांछनों की सूची दिखाएँ',
                      )),
              ),
            ),
          ),
        _hint(round, tr(target.observation)),
        if (round.answer != null) ...[
          _message(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  round.answer == target.id
                      ? tr((
                          'You found the emblem.',
                          'ಲಾಂಛನ ಸಿಕ್ಕಿತು.',
                          'आपने लांछन ढूँढ लिया।',
                        ))
                      : tr((
                          'Here is the matching emblem.',
                          'ಸರಿಯಾದ ಲಾಂಛನ ಇಲ್ಲಿದೆ.',
                          'सही लांछन यहाँ है।',
                        )),
                  style: _display(19),
                ),
                const SizedBox(height: 5),
                _note(target),
              ],
            ),
          ),
          _pad(
            _action(
              'forest_next',
              tr(('Next discovery', 'ಮುಂದಿನ ಹುಡುಕಾಟ', 'अगली खोज')),
              () => _change(() {
                round.nextDiscovery();
                _completed(round);
              }),
            ),
          ),
        ],
      ],
    );
  }

  Widget _symbolButton(
    String id,
    Lanchhana item,
    VoidCallback? onTap, {
    bool selected = false,
    bool confirmed = false,
    bool showName = false,
    String? confirmation,
  }) {
    return Semantics(
      label: emblem(item),
      selected: selected,
      value: confirmed
          ? confirmation ?? tr(('Matched', 'ಜೋಡಿಯಾಗಿದೆ', 'जोड़ी मिल गई'))
          : null,
      child: Material(
        color: confirmed ? const Color(0xffdbe7c8) : _paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected || confirmed ? _ink : _bronze,
            width: selected || confirmed ? 3 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey(id),
          onTap: onTap,
          focusColor: _sand,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: showName
                      ? Row(
                          children: [
                            _Symbol(item, size: 42),
                            const SizedBox(width: 4),
                            Expanded(
                              child: ExcludeSemantics(
                                child: Text(emblem(item)),
                              ),
                            ),
                          ],
                        )
                      : _Symbol(item),
                ),
              ),
              if (confirmed)
                const Positioned(
                  right: 3,
                  top: 3,
                  child: Icon(Icons.check_circle, size: 19, color: _leaf),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pairs(ForestRound round) {
    final accessible =
        MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.textScalerOf(context).scale(16) > 20;
    final showNames = _pairNames || accessible;
    final selected = round.records
        .where((r) => r.id == round.selected)
        .firstOrNull;
    final answer = round.symbols.where((r) => r.id == round.answer).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ForestScene(
          art: 'trail',
          aspectRatio: 3.6,
          child: SizedBox.shrink(),
        ),
        _pad(
          Text(
            tr((
              'Tap a name, then its emblem.',
              'ಹೆಸರನ್ನು ಒತ್ತಿ, ನಂತರ ಅದರ ಲಾಂಛನವನ್ನು ಒತ್ತಿ.',
              'पहले नाम चुनें, फिर उसका लांछन।',
            )),
          ),
        ),
        if (!accessible)
          _pad(
            TextButton.icon(
              key: const ValueKey('forest_pair_labels'),
              onPressed: () => _change(() => _pairNames = !_pairNames),
              icon: const Icon(Icons.text_fields),
              label: Text(
                showNames
                    ? tr((
                        'Use illustrations',
                        'ಚಿತ್ರಗಳನ್ನು ಬಳಸಿ',
                        'चित्र दिखाएँ',
                      ))
                    : tr((
                        'Show emblem names',
                        'ಲಾಂಛನಗಳ ಹೆಸರು ತೋರಿಸಿ',
                        'लांछनों के नाम दिखाएँ',
                      )),
              ),
            ),
          ),
        _pad(
          Text(
            '${round.matched.length} / ${round.records.length}',
            style: _display(19),
          ),
        ),
        if (selected != null && answer != null)
          _message(
            answer == selected
                ? _note(selected)
                : Text(
                    tr((
                      'That emblem belongs to another Tirthankara. Try again or use the hint.',
                      'ಅದು ಇನ್ನೊಬ್ಬ ತೀರ್ಥಂಕರರ ಲಾಂಛನ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ ಅಥವಾ ಸುಳಿವು ನೋಡಿ.',
                      'यह लांछन किसी और तीर्थंकर का है। फिर कोशिश करें या संकेत देखें।',
                    )),
                  ),
          ),
        _pad(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in round.records)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          selected: selected == item,
                          child: OutlinedButton(
                            key: ValueKey('forest_pair_name_${item.id}'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 76),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              backgroundColor: selected == item ? _sand : null,
                            ),
                            onPressed: round.matched.contains(item.id)
                                ? null
                                : () => _change(() {
                                    round.selectName(item.id);
                                  }),
                            child: Text(
                              round.matched.contains(item.id)
                                  ? '✓ ${name(item)}'
                                  : name(item),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in round.symbols)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SizedBox(
                          height: showNames
                              ? MediaQuery.textScalerOf(
                                  context,
                                ).scale(74).clamp(90.0, 240.0)
                              : 76,
                          child: _symbolButton(
                            'forest_pair_emblem_${item.id}',
                            item,
                            selected == null ||
                                    round.matched.contains(selected.id) ||
                                    round.matched.contains(item.id)
                                ? null
                                : () {
                                    _change(() {
                                      if (round.match(item.id)) {
                                        _discover(item);
                                        _completed(round);
                                      }
                                    }, feedback: selected == item);
                                  },
                            confirmed: round.matched.contains(item.id),
                            selected: answer == item && selected != item,
                            showName: showNames,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _hint(
          round,
          selected == null
              ? tr((
                  'Choose a name to get a clue.',
                  'ಸುಳಿವಿಗಾಗಿ ಒಂದು ಹೆಸರನ್ನು ಆರಿಸಿ.',
                  'संकेत के लिए कोई नाम चुनें।',
                ))
              : tr(selected.observation),
        ),
      ],
    );
  }
}

extension _ForestTrailAndAlbum on _ForestState {
  Widget _trail(ForestRound round) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pad(
          Text(
            tr((
              'Put the names in traditional order, earliest first.',
              'ಮೊದಲಿಗರಿಂದ ಆರಂಭಿಸಿ ಹೆಸರುಗಳನ್ನು ಸಾಂಪ್ರದಾಯಿಕ ಕ್ರಮದಲ್ಲಿ ಜೋಡಿಸಿ.',
              'सबसे पहले वाले से शुरू करके नामों को पारंपरिक क्रम में रखें।',
            )),
          ),
        ),
        _pad(
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: RepaintBoundary(
                    child: Image(
                      image: AssetImage('${_root}trail.webp'),
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: ReorderableListView.builder(
                    key: const ValueKey('forest_reorder'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: round.order.length,
                    onReorderItem: (from, to) =>
                        _change(() => round.move(from, to)),
                    itemBuilder: (context, i) {
                      final item = round.order[i];
                      return Padding(
                        key: ValueKey('forest_trail_${item.id}'),
                        padding: EdgeInsets.only(
                          bottom: 6,
                          left: i.isEven ? 0 : 12,
                          right: i.isEven ? 12 : 0,
                        ),
                        child: Material(
                          color: round.checked && item == round.records[i]
                              ? const Color(0xffdbe7c8)
                              : _sand,
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            children: [
                              ReorderableDragStartListener(
                                index: i,
                                enabled: !MediaQuery.accessibleNavigationOf(
                                  context,
                                ),
                                child: const SizedBox(
                                  width: 48,
                                  height: 52,
                                  child: Icon(
                                    Icons.drag_indicator,
                                    color: _leaf,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  round.checked && item == round.records[i]
                                      ? '✓ ${name(item)}'
                                      : name(item),
                                  style: const TextStyle(color: _ink),
                                ),
                              ),
                              IconButton(
                                key: ValueKey('forest_up_${item.id}'),
                                tooltip:
                                    '${tr(('Move up', 'ಮೇಲಕ್ಕೆ ಸರಿಸಿ', 'ऊपर ले जाएँ'))} · ${name(item)}',
                                onPressed: i == 0
                                    ? null
                                    : () => _change(() => round.move(i, i - 1)),
                                icon: const Icon(Icons.keyboard_arrow_up),
                              ),
                              IconButton(
                                key: ValueKey('forest_down_${item.id}'),
                                tooltip:
                                    '${tr(('Move down', 'ಕೆಳಕ್ಕೆ ಸರಿಸಿ', 'नीचे ले जाएँ'))} · ${name(item)}',
                                onPressed: i == round.order.length - 1
                                    ? null
                                    : () => _change(() => round.move(i, i + 1)),
                                icon: const Icon(Icons.keyboard_arrow_down),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        _hint(
          round,
          '${tr(('The first name is', 'ಮೊದಲ ಹೆಸರು', 'पहला नाम है'))} ${name(round.records.first)} (${round.records.first.order}).',
        ),
        if (round.checked) ...[
          _message(
            Text(
              tr((
                'The marked names are in place. Try moving the others.',
                'ಗುರುತಿಸಿದ ಹೆಸರುಗಳು ಸರಿಯಾದ ಜಾಗದಲ್ಲಿವೆ. ಉಳಿದವುಗಳನ್ನು ಸರಿಸಿ ನೋಡಿ.',
                'चिह्नित नाम सही जगह पर हैं। बाकी नामों को खिसकाकर देखें।',
              )),
            ),
          ),
          _pad(
            ExpansionTile(
              title: Text(
                tr(('Review the sequence', 'ಕ್ರಮ ನೋಡಿ', 'क्रम देखें')),
              ),
              children: _sequence(round),
            ),
          ),
        ],
        _pad(
          _action(
            'forest_check',
            tr(('Check order', 'ಕ್ರಮ ಪರಿಶೀಲಿಸಿ', 'क्रम जाँचें')),
            () => _change(() {
              round.checked = true;
              if (round.complete) {
                round.records.forEach(_discover);
                _completed(round);
              }
            }, feedback: round.correctOrder),
          ),
        ),
      ],
    );
  }

  List<Widget> _sequence(ForestRound round) => [
    for (final item in round.records)
      ListTile(
        leading: _Symbol(item, size: 40),
        title: Text('${item.order}. ${name(item)}'),
        subtitle: Text('${emblem(item)}\n${tr(item.observation)}'),
      ),
  ];

  Widget _finish(ForestRound round) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _ForestScene(
        art: 'trail',
        aspectRatio: 2,
        child: SizedBox.shrink(),
      ),
      if (round.activity == ForestActivity.pairs && round.selected != null)
        _message(
          _note(round.records.firstWhere((item) => item.id == round.selected)),
        ),
      _pad(
        Text(
          tr(('Discovery complete', 'ಹುಡುಕಾಟ ಪೂರ್ಣವಾಯಿತು', 'खोज पूरी हुई')),
          style: _display(29),
        ),
      ),
      _pad(
        Text(
          tr((
            'You can revisit these emblems in the Discovery Album.',
            'ಈ ಲಾಂಛನಗಳನ್ನು ಲಾಂಛನಗಳ ಪುಸ್ತಕದಲ್ಲಿ ಮತ್ತೆ ನೋಡಬಹುದು.',
            'इन लांछनों को आप पुस्तक में फिर देख सकते हैं।',
          )),
        ),
      ),
      _pad(
        ExpansionTile(
          key: const ValueKey('forest_review'),
          title: Text(
            tr((
              'Review your discoveries',
              'ನಿಮ್ಮ ಹುಡುಕಾಟಗಳನ್ನು ನೋಡಿ',
              'अपनी खोजें देखें',
            )),
          ),
          children: _sequence(round),
        ),
      ),
      _pad(
        _action(
          'forest_replay',
          tr(('Play again', 'ಮತ್ತೆ ಆಡಿ', 'फिर खेलें')),
          () => _open(round.activity, fresh: true),
        ),
      ),
      _pad(
        OutlinedButton(
          onPressed: _back,
          child: Text(
            tr(('Back to the forest', 'ವನಕ್ಕೆ ಮರಳಿ', 'वन में लौटें')),
          ),
        ),
      ),
    ],
  );

  Widget _album(ForestProgress progress) {
    final entry = _albumEntry;
    if (entry != null) {
      return _pad(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${entry.order} / 24', style: const TextStyle(color: _leaf)),
            Text(name(entry), style: _display(27)),
            const SizedBox(height: 12),
            Center(child: _Symbol(entry, size: 210, label: emblem(entry))),
            const SizedBox(height: 12),
            Text(emblem(entry), style: _display(23)),
            const SizedBox(height: 8),
            Text(tr(entry.observation)),
            const SizedBox(height: 15),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (entry.order > 1)
                  OutlinedButton(
                    onPressed: () => _showEntry(forestCatalog[entry.order - 2]),
                    child: Text(tr(('Previous', 'ಹಿಂದಿನದು', 'पिछला'))),
                  ),
                if (entry.order < 24)
                  _action(
                    'forest_album_next',
                    tr(('Next entry', 'ಮುಂದಿನ ಪುಟ', 'अगला पन्ना')),
                    () => _showEntry(forestCatalog[entry.order]),
                  ),
              ],
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ForestScene(
          art: 'trail',
          aspectRatio: 3,
          child: SizedBox.shrink(),
        ),
        _pad(
          Text(
            tr((
              '24 Tirthankaras and their emblems',
              '೨೪ ತೀರ್ಥಂಕರರು ಮತ್ತು ಅವರ ಲಾಂಛನಗಳು',
              '२४ तीर्थंकर और उनके लांछन',
            )),
            style: _display(23),
          ),
        ),
        _pad(
          Text(
            tr(('Digambara edition', 'ದಿಗಂಬರ ಪರಂಪರೆ', 'दिगंबर परंपरा')),
            style: const TextStyle(color: _leaf),
          ),
        ),
        for (final item in forestCatalog)
          ListTile(
            key: ValueKey('forest_album_${item.id}'),
            leading: _Symbol(item, size: 44),
            title: Text('${item.order}. ${name(item)}'),
            subtitle: Text(emblem(item)),
            trailing: progress.explored.contains(item.id)
                ? Tooltip(
                    message: tr(('Explored', 'ನೋಡಲಾಗಿದೆ', 'देखा गया')),
                    child: const Icon(Icons.check_rounded, color: _leaf),
                  )
                : const Icon(Icons.chevron_right),
            onTap: () => _showEntry(item),
          ),
      ],
    );
  }

  void _showEntry(Lanchhana item) => _change(() {
    _albumEntry = item;
    _discover(item);
  });
}
