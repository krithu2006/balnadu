import '../widgets/heritage_surface.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/balnadu_motion.dart';
import 'package:flutter/scheduler.dart';

import '../app_info.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/glass.dart';
import '../widgets/responsive_layout.dart';

/// The platform license registry in Balnadu's existing floating page chrome.
/// License text, package bindings and paragraph indentation remain registry
/// data; only the list and detail presentation belong to the application.
class BalnaduLicensesPage extends StatefulWidget {
  const BalnaduLicensesPage({super.key});

  @override
  State<BalnaduLicensesPage> createState() => _BalnaduLicensesPageState();
}

class _BalnaduLicensesPageState extends State<BalnaduLicensesPage> {
  late Future<Map<String, List<LicenseEntry>>> _licenses = _loadLicenses();

  Future<Map<String, List<LicenseEntry>>> _loadLicenses() {
    final packages = <String, List<LicenseEntry>>{};
    final result = Completer<Map<String, List<LicenseEntry>>>();
    // Keep loading failures visible and retryable as registry collectors run.
    LicenseRegistry.licenses.listen(
      (entry) {
        for (final package in entry.packages) {
          (packages[package] ??= []).add(entry);
        }
      },
      onError: (Object error, StackTrace stack) =>
          result.completeError(error, stack),
      onDone: () {
        if (!result.isCompleted) result.complete(packages);
      },
      cancelOnError: true,
    );
    return result.future;
  }

  @override
  Widget build(BuildContext context) => _LicenseScaffold(
    title: MaterialLocalizations.of(context).licensesPageTitle,
    titleKey: const ValueKey('licenses_header_title'),
    backKey: const ValueKey('licenses_back_button'),
    child: FutureBuilder<Map<String, List<LicenseEntry>>>(
      future: _licenses,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: IconButton(
              tooltip: MaterialLocalizations.of(
                context,
              ).refreshIndicatorSemanticLabel,
              onPressed: () => setState(() {
                _licenses = _loadLicenses();
              }),
              icon: const Icon(Icons.refresh_rounded),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        final packages = data.keys.toList();
        // Match the platform list: the first registered application package
        // stays first; remaining packages sort without case sensitivity.
        final first = packages.firstOrNull;
        packages.sort((a, b) {
          if (a == b) return 0;
          if (a == first) return -1;
          if (b == first) return 1;
          return a.toLowerCase().compareTo(b.toLowerCase());
        });
        return FloatingPageScrollView.builder(
          underlapOnScroll: true,
          key: const PageStorageKey('licenses_list'),
          padding: EdgeInsets.fromLTRB(
            20,
            FloatingPageOverlay.bodyTopPadding,
            20,
            28,
          ),
          itemCount: packages.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 24),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/logo/app_logo_adaptive.png',
                      height: 64,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Balnadu',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(appVersion),
                  ],
                ),
              );
            }
            final package = packages[index - 1];
            final entries = data[package]!;
            return SpringPressFeedback(
              response: SpringPressFeedback.reader,
              compressionScale: BalnaduMotion.inlineScale,
              child: ListTile(
                key: ValueKey('license_package_$package'),
                contentPadding: EdgeInsets.zero,
                title: Text(package),
                subtitle: Text(
                  MaterialLocalizations.of(
                    context,
                  ).licensesPackageDetailText(entries.length),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => _PackageLicensesPage(
                      package: package,
                      entries: entries,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class _PackageLicensesPage extends StatefulWidget {
  const _PackageLicensesPage({required this.package, required this.entries});

  final String package;
  final List<LicenseEntry> entries;

  @override
  State<_PackageLicensesPage> createState() => _PackageLicensesPageState();
}

class _PackageLicensesPageState extends State<_PackageLicensesPage> {
  late Future<List<List<LicenseParagraph>>> _paragraphs = _loadParagraphs();

  Future<List<List<LicenseParagraph>>> _loadParagraphs() async {
    final result = <List<LicenseParagraph>>[];
    for (final entry in widget.entries) {
      // License parsing can be substantial. Preserve Flutter's scheduled
      // parsing rather than blocking page transitions with it.
      result.add(
        await SchedulerBinding.instance.scheduleTask(
          entry.paragraphs.toList,
          Priority.animation,
          debugLabel: 'License',
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) => _LicenseScaffold(
    title: widget.package,
    fitTitle: true,
    titleKey: const ValueKey('license_detail_header_title'),
    backKey: const ValueKey('license_detail_back_button'),
    child: FutureBuilder<List<List<LicenseParagraph>>>(
      future: _paragraphs,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: IconButton(
              tooltip: MaterialLocalizations.of(
                context,
              ).refreshIndicatorSemanticLabel,
              onPressed: () => setState(() {
                _paragraphs = _loadParagraphs();
              }),
              icon: const Icon(Icons.refresh_rounded),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return SelectionArea(
          child: FloatingPageScrollView(
            underlapOnScroll: true,
            key: const PageStorageKey('license_detail_scroll'),
            padding: EdgeInsets.fromLTRB(
              24,
              FloatingPageOverlay.bodyTopPadding,
              24,
              32,
            ),
            children: [
              Text(
                MaterialLocalizations.of(
                  context,
                ).licensesPackageDetailText(widget.entries.length),
              ),
              for (final paragraphs in snapshot.data!) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Divider(),
                ),
                for (final paragraph in paragraphs)
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      top: paragraph.indent == LicenseParagraph.centeredIndent
                          ? 16
                          : 8,
                      start: paragraph.indent < 0 ? 0 : 16.0 * paragraph.indent,
                    ),
                    child: Text(
                      paragraph.text,
                      textAlign:
                          paragraph.indent == LicenseParagraph.centeredIndent
                          ? TextAlign.center
                          : TextAlign.start,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight:
                            paragraph.indent == LicenseParagraph.centeredIndent
                            ? FontWeight.bold
                            : null,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _LicenseScaffold extends StatelessWidget {
  const _LicenseScaffold({
    required this.title,
    required this.titleKey,
    required this.backKey,
    required this.child,
    this.fitTitle = false,
  });

  final String title;
  final Key titleKey;
  final Key backKey;
  final Widget child;
  final bool fitTitle;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GlassPageAtmosphere(
      ornament: const HeritageSurface(strength: .42),
      child: SafeArea(
        child: ResponsiveContent(
          maxWidth: 760,
          child: FloatingPageOverlay(
            protectScrollUnder: false,
            collapseOnScroll: true,
            header: FloatingPageHeader(
              title: title,
              fitTitle: fitTitle,
              titleKey: titleKey,
              backKey: backKey,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}
