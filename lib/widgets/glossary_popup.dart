import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/glossary_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import 'decorations.dart';

/// Opens the child-friendly definition card for [termId] and records the
/// word as learned.
Future<void> showGlossaryPopup(String termId) async {
  final glossary = Get.find<GlossaryService>();
  final term = glossary.byId(termId);
  if (term == null) return;

  Get.find<ProgressService>().recordWordLearned(termId);

  await Get.bottomSheet(
    _GlossaryCard(
      term: term.term,
      pronunciation: term.pronunciation,
      definition: term.definition,
    ),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}

class _GlossaryCard extends StatefulWidget {
  final String term;
  final String pronunciation;
  final String definition;

  const _GlossaryCard({
    required this.term,
    required this.pronunciation,
    required this.definition,
  });

  @override
  State<_GlossaryCard> createState() => _GlossaryCardState();
}

class _GlossaryCardState extends State<_GlossaryCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    final scale = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    return SafeArea(
      child: FadeTransition(
        opacity: fade,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(scale),
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
              decoration: BoxDecoration(
                color: AppColors.creamCard,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppColors.saffron.withValues(alpha: 0.45),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadow.withValues(
                      alpha: AppColors.isDark ? 0.6 : 0.28,
                    ),
                    blurRadius: 26,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      LotusIcon(size: 22, color: AppColors.saffronDeep),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.term,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.saffron.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      widget.pronunciation,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.maroon,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.definition,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      height: 1.6,
                      color: AppColors.ink.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Get.back(),
                      child: Text('close'.tr),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
