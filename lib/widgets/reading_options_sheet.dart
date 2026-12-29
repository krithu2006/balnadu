import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// Reader option routes finish dismissing before another sheet is opened.
Future<T?> showReadingOptionsSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) async {
  ModalRoute<dynamic>? route;
  final result = await showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 560),
    barrierColor: Colors.black.withValues(alpha: AppColors.isDark ? .32 : .28),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 260),
      reverseDuration: Duration(milliseconds: 240),
    ),
    builder: (sheetContext) {
      route = ModalRoute.of(sheetContext);
      return builder(sheetContext);
    },
  );
  await route?.completed;
  return result;
}

class ReadingOptionsSheet extends StatelessWidget {
  const ReadingOptionsSheet({
    super.key,
    required this.child,
    required this.sheetKey,
    this.handleKey,
  });
  final Widget child;
  final Key sheetKey;
  final Key? handleKey;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: GlassSurface.overlay(
        lens: Lens.panel,
        key: sheetKey,
        borderRadius: BorderRadius.circular(28),
        fill: AppColors.creamCard.withValues(
          alpha: AppColors.isDark ? .20 : .24,
        ),
        border: Border.all(
          color: AppColors.glassSpecular.withValues(alpha: .18),
          width: .7,
        ),
        boxShadow: const [],
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .8,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      key: handleKey,
                      width: 34,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.inkSoft.withValues(alpha: .74),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
