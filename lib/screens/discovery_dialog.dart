import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/discovery_text.dart';
import '../data/story_discovery.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/optical_glass.dart';
import '../widgets/search_lens.dart';
import '../widgets/spring_press_feedback.dart';

Future<DiscoveryFilters?> discoveryDialog(
  BuildContext context, {
  required BuildContext origin,
  required DiscoveryIndex index,
  required Map<String, ReadingState> states,
  required String query,
  required DiscoveryFilters initial,
  required bool valuesOnly,
}) {
  final source = origin.findRenderObject()! as RenderBox;
  final point = source.localToGlobal(source.size.center(Offset.zero));
  final size = MediaQuery.sizeOf(context);
  final delta = point - size.center(Offset.zero);
  final reduced =
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  return showGeneralDialog<DiscoveryFilters>(
    context: context,
    barrierDismissible: true,
    barrierLabel: DiscoveryText.close.label,
    barrierColor: Colors.black.withValues(alpha: .29),
    transitionDuration: reduced
        ? Duration.zero
        : const Duration(milliseconds: 340),
    transitionBuilder: (_, animation, secondary, child) {
      if (reduced) return child;
      final t = animation.value;
      final ease = 1 - math.exp(-5 * t) * math.cos(t * 6.6) * (1 - t);
      return Opacity(
        opacity: (t * 2.5).clamp(0, 1),
        child: Transform.translate(
          offset: delta * (.32 * (1 - ease)),
          child: Transform.scale(scale: .68 + .32 * ease, child: child),
        ),
      );
    },
    pageBuilder: (context, a, b) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: math.min(680, MediaQuery.sizeOf(context).height * .94),
            ),
            child: _Picker(index, states, initial, query, valuesOnly),
          ),
        ),
      ),
    ),
  );
}

class _Picker extends StatefulWidget {
  const _Picker(
    this.index,
    this.states,
    this.initial,
    this.query,
    this.valuesOnly,
  );
  final DiscoveryIndex index;
  final Map<String, ReadingState> states;
  final DiscoveryFilters initial;
  final String query;
  final bool valuesOnly;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late DiscoveryFilters draft = widget.initial;
  bool closing = false;
  void commit(DiscoveryFilters? result) {
    if (closing || ModalRoute.of(context)?.isCurrent != true) return;
    closing = true;
    requestAcceptedLightHaptic();
    Navigator.of(context).pop(result);
  }

  void edit(DiscoveryFilters next) {
    requestAcceptedSelectionHaptic();
    setState(() => draft = next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final ink = AppColors.ink;
    final accent = AppColors.goldText;
    final values = widget.valuesOnly;
    final title = (values ? DiscoveryText.byValue : DiscoveryText.filter).label;
    int count(DiscoveryFilters f) =>
        widget.index.find(widget.query, f, widget.states).length;
    Widget heading(DiscoveryText text) => Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 3),
      child: Text(
        text.label,
        style: theme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
    );
    Widget choice(
      String id,
      String label,
      bool selected,
      DiscoveryFilters next,
    ) => Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: SpringPressFeedback.builder(
        builder: (context, states) => InkWell(
          statesController: states,
          key: ValueKey(id),
          enableFeedback: false,
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (!selected) edit(next);
          },
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: selected ? ink : accent.withValues(alpha: .075),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, size: 16, color: AppColors.cream),
                  const SizedBox(width: 3),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.labelLarge?.copyWith(
                      color: selected ? AppColors.cream : ink,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final options = searchValues.entries.where(
      (e) => widget.index.entries.any((i) => i.values.contains(e.key)),
    );
    final header = Row(
      children: [
        Icon(
          values ? Icons.volunteer_activism_outlined : Icons.tune_rounded,
          color: accent,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: theme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
        ),
        if (!values)
          SpringPressFeedback(
            child: TextButton(
              key: const ValueKey('draft_reset'),
              onPressed: () {
                if (draft.count > 0) edit(const DiscoveryFilters());
              },
              child: Text(DiscoveryText.reset.label),
            ),
          ),
        SpringPressFeedback(
          child: IconButton(
            tooltip: DiscoveryText.close.label,
            onPressed: () => commit(null),
            enableFeedback: false,
            icon: const Icon(Icons.close_rounded),
          ),
        ),
      ],
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: (values)
          ? <Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  DiscoveryText.choose.label,
                  style: theme.bodyMedium?.copyWith(color: AppColors.inkSoft),
                ),
              ),
              for (final e in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Semantics(
                    selected: draft.values.contains(e.key),
                    child: SearchLens(
                      key: ValueKey('value_${e.key}'),
                      radius: 16,
                      onTap: () => commit(DiscoveryFilters(values: {e.key})),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 9,
                          horizontal: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              draft.values.contains(e.key)
                                  ? Icons.check_circle_rounded
                                  : e.value.icon,
                              color: accent,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.value.label,
                                    style: theme.titleMedium?.copyWith(
                                      color: ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    e.value.explanation,
                                    style: theme.bodySmall?.copyWith(
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              count(
                                DiscoveryFilters(values: {e.key}),
                              ).toString(),
                              style: theme.labelLarge?.copyWith(color: accent),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: accent,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ]
          : [
              heading(DiscoveryText.status),
              LayoutBuilder(
                builder: (context, box) {
                  final two =
                      box.maxWidth >= 258 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 21;
                  return Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final status in ReadingStatus.values)
                        SizedBox(
                          width: two ? (box.maxWidth - 6) / 2 : box.maxWidth,
                          child: choice(
                            'status_${status.name}',
                            status.text.label,
                            draft.status == status,
                            draft.withStatus(status),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const Divider(),
              heading(DiscoveryText.principles),
              Wrap(
                spacing: 5,
                runSpacing: 0,
                children: [
                  for (final e in options)
                    SpringPressFeedback(
                      child: FilterChip(
                        key: ValueKey('discover_chip_${e.key}'),
                        labelPadding: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        label: Text(e.value.label),
                        selected: draft.values.contains(e.key),
                        backgroundColor: AppColors.creamCard.withValues(
                          alpha: .28,
                        ),
                        selectedColor: AppColors.gold.withValues(alpha: .24),
                        labelStyle: theme.labelLarge?.copyWith(color: ink),
                        checkmarkColor: ink,
                        side: BorderSide(color: accent.withValues(alpha: .36)),
                        onSelected: (_) => edit(draft.toggle(e.key)),
                      ),
                    ),
                ],
              ),
              const Divider(),
              heading(DiscoveryText.sort),
              LayoutBuilder(
                builder: (context, box) {
                  final wide =
                      box.maxWidth >= 250 &&
                      MediaQuery.textScalerOf(context).scale(16) < 21;
                  return Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final item in [
                        (
                          'sort_relevant',
                          DiscoveryText.relevant.label,
                          !draft.alpha,
                          draft.withSort(false),
                        ),
                        (
                          'sort_alpha',
                          'A–Z',
                          draft.alpha && !draft.descending,
                          draft.withSort(true),
                        ),
                        (
                          'sort_reverse',
                          'Z–A',
                          draft.descending,
                          draft.withSort(true, reverse: true),
                        ),
                      ])
                        SizedBox(
                          width: wide
                              ? (box.maxWidth - 9) *
                                    (item.$1 == 'sort_relevant' ? 0.46 : 0.27)
                              : box.maxWidth,
                          child: choice(item.$1, item.$2, item.$3, item.$4),
                        ),
                    ],
                  );
                },
              ),
            ],
    );
    final footer = Padding(
      padding: const EdgeInsets.only(top: 10),
      child: OverflowBar(
        spacing: 8,
        overflowSpacing: 6,
        alignment: MainAxisAlignment.center,
        children: [
          SpringPressFeedback(
            child: FilledButton(
              key: const ValueKey('show_results'),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: AppColors.cream,
              ),
              onPressed: () => commit(draft),
              child: Semantics(
                liveRegion: true,
                child: Text('${DiscoveryText.show.label} (${count(draft)})'),
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      namesRoute: true,
      scopesRoute: true,
      label: title,
      explicitChildNodes: true,
      child: OpticalGlass(
        key: const ValueKey('discovery_dialog'),
        lens: Lens.panel,
        radius: BorderRadius.circular(26),
        color: AppColors.cream,
        child: Material(
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: LayoutBuilder(
              builder: (context, box) {
                if (box.maxHeight < 340 ||
                    MediaQuery.textScalerOf(context).scale(16) > 23) {
                  return SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [header, body, if (!values) footer],
                    ),
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    Flexible(child: SingleChildScrollView(child: body)),
                    if (!values) footer,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
