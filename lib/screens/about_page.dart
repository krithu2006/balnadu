import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/spring_press_feedback.dart';
import 'licenses_page.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final policy = Uri.tryParse(
      const String.fromEnvironment('BALNADU_PRIVACY_POLICY_URL'),
    );
    final hasPublishedPolicy =
        policy?.scheme == 'https' &&
        policy!.host.isNotEmpty &&
        policy.userInfo.isEmpty;
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: GlassPageAtmosphere(
        lotusBorder: true,
        lotusPlacement: LotusPlacement.about,
        child: SafeArea(
          child: ResponsiveContent(
            maxWidth: 760,
            child: FloatingPageOverlay(
              header: const _AboutHeader(),
              collapseOnScroll: true,
              protectScrollUnder: false,
              child: ClipRect(
                clipper: _AboutContentClip(
                  10 + FloatingPageOverlay.collapsedHeaderHeight(context),
                ),
                child: FloatingPageScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    FloatingPageOverlay.bodyTopPadding,
                    20,
                    36,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _AboutIdentityCard(),
                      const SizedBox(height: 24),
                      _AboutSection(
                        title: 'about_members_section'.tr,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        child: const Column(
                          children: [
                            _ContributorRow(
                              initials: 'K',
                              name: 'Kritharth Jain',
                              imageAsset:
                                  'assets/images/contributors/kritharth_jain.jpg',
                              portraitAlignment: Alignment.topCenter,
                              profileUrl:
                                  'https://www.linkedin.com/in/kritharthjain?utm_source=share_via&utm_content=profile&utm_medium=member_android',
                              roleKey: 'about_kritharth_role',
                              detailKey: 'about_kritharth_detail',
                              accentKind: _ContributorAccent.secondary,
                            ),
                            _AboutDivider(),
                            _ContributorRow(
                              initials: 'P',
                              name: 'Pranith D Jain',
                              imageAsset:
                                  'assets/images/contributors/pranith_d_jain.jpg',
                              portraitAlignment: Alignment(0, -.04),
                              profileUrl:
                                  'https://www.linkedin.com/in/pranith-d-jain-33742132b?utm_source=share_via&utm_content=profile&utm_medium=member_android',
                              roleKey: 'about_pranith_role',
                              detailKey: 'about_pranith_detail',
                              accentKind: _ContributorAccent.tertiary,
                            ),
                            _AboutDivider(),
                            _ContributorRow(
                              initials: 'AJ',
                              name: 'Akarsha B. Jain',
                              imageAsset:
                                  'assets/images/contributors/akarsha_b_jain.jpg',
                              portraitAlignment: Alignment.center,
                              profileUrl:
                                  'https://www.linkedin.com/in/dr-akarsha-b-2aa756126?utm_source=share_via&utm_content=profile&utm_medium=member_ios',
                              roleKey: 'about_akarsha_role',
                              detailKey: 'about_akarsha_detail',
                              accentKind: _ContributorAccent.primary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _AboutSection(
                        title: 'about_help_section'.tr,
                        child: Column(
                          children: [
                            _AboutRow(
                              key: const ValueKey('about_faq'),
                              icon: Icons.help_outline_rounded,
                              title: 'about_faq'.tr,
                              subtitle: 'about_faq_hint'.tr,
                              onTap: () {
                                requestAcceptedLightHaptic();
                                _showFaq(context);
                              },
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              key: const ValueKey('about_contact'),
                              icon: Icons.mail_outline_rounded,
                              title: 'about_contact'.tr,
                              subtitle: 'about_contact_hint'.tr,
                              onTap: () {
                                requestAcceptedLightHaptic();
                                unawaited(
                                  _openSupportEmail(
                                    subject: 'about_contact_subject'.tr,
                                  ),
                                );
                              },
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              key: const ValueKey('about_report'),
                              icon: Icons.bug_report_outlined,
                              title: 'about_report'.tr,
                              subtitle: 'about_report_hint'.tr,
                              onTap: () {
                                requestAcceptedLightHaptic();
                                unawaited(
                                  _openSupportEmail(
                                    subject: 'about_report_subject'.tr,
                                  ),
                                );
                              },
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              key: const ValueKey('about_share'),
                              icon: Icons.share_outlined,
                              title: 'about_share'.tr,
                              subtitle: 'about_share_hint'.tr,
                              onTap: () {
                                if (!_sharingBalnadu) {
                                  requestAcceptedLightHaptic();
                                }
                                unawaited(_shareBalnadu(context));
                              },
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              icon: Icons.star_outline_rounded,
                              title: 'about_rate'.tr,
                              subtitle: 'about_rate_hint'.tr,
                              // TODO: Wire this when Balnadu has a real store listing
                              // or the project adopts an in-app review integration.
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _AboutSection(
                        title: 'about_balnadu_section'.tr,
                        child: Column(
                          children: [
                            _AboutRow(
                              icon: Icons.volunteer_activism_outlined,
                              title: 'about_mission'.tr,
                              subtitle: 'about_mission_hint'.tr,
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              icon: Icons.auto_stories_outlined,
                              title: 'about_stories'.tr,
                              subtitle: 'about_stories_hint'.tr,
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              icon: Icons.language_rounded,
                              title: 'about_languages'.tr,
                              subtitle: 'English • Hindi • Kannada',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _AboutSection(
                        title: 'about_legal_section'.tr,
                        child: Column(
                          children: [
                            _AboutRow(
                              icon: Icons.privacy_tip_outlined,
                              title: 'about_privacy'.tr,
                              onTap: hasPublishedPolicy
                                  ? () => unawaited(
                                      _openExternalUrl(
                                        context,
                                        policy.toString(),
                                      ),
                                    )
                                  : null,
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              key: const ValueKey('about_licenses'),
                              icon: Icons.code_rounded,
                              title: 'about_licenses'.tr,
                              subtitle: 'about_licenses_hint'.tr,
                              onTap: () {
                                requestAcceptedLightHaptic();
                                Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => const BalnaduLicensesPage(),
                                  ),
                                );
                              },
                            ),
                            const _AboutDivider(),
                            _AboutRow(
                              icon: Icons.info_outline_rounded,
                              title: 'settings_version'.tr,
                              trailingText: appVersion,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// About-only clear material; shared card defaults remain unchanged.
class _AboutGlass extends StatelessWidget {
  const _AboutGlass({
    required this.child,
    required this.borderRadius,
    this.padding,
  });
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      blurSigma: 18,
      fill: AppColors.creamCard.withValues(alpha: dark ? .08 : .10),
      border: Border.all(
        color: AppColors.ink.withValues(alpha: dark ? .09 : .07),
      ),
      sheen: false,
      boxShadow: const [],
      borderRadius: borderRadius,
      padding: padding,
      child: child,
    );
  }
}

class _AboutIdentityCard extends StatelessWidget {
  const _AboutIdentityCard();

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.palette;
    final surface = AppColors.creamCard;
    final accent = palette.primaryAccent;

    return SizedBox(
      key: const ValueKey('about_identity_card'),
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) => _AboutGlass(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: Image.asset(
                    'assets/images/about/about_header_bg.png',
                    key: const ValueKey('about_header_background'),
                    fit: BoxFit.cover,
                    alignment: Alignment.topRight,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        surface.withValues(alpha: AppColors.isDark ? .45 : .60),
                        surface.withValues(alpha: AppColors.isDark ? .78 : .48),
                        surface.withValues(alpha: AppColors.isDark ? .68 : .20),
                        surface.withValues(alpha: .04),
                      ],
                      stops: const [0, .40, .70, 1],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        surface.withValues(alpha: 0),
                        surface.withValues(alpha: AppColors.isDark ? .78 : .80),
                      ],
                      stops: const [.40, .88],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AboutBrandIcon(
                          // Allow for the PNG's transparent edge while keeping
                          // the complete mark at about 96–108dp on phones.
                          size: (104 + (constraints.maxWidth - 280) * .2).clamp(
                            104.0,
                            128.0,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'app_title'.tr,
                                style: AppFonts.display(
                                  Get.locale,
                                  base: TextStyle(
                                    color: accent,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                'about_identity_subtitle'.tr,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: AppColors.inkSoft,
                                      height: 1.15,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, color: accent.withValues(alpha: .14)),
                    const SizedBox(height: 9),
                    Text(
                      'about_identity_description'.tr,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The transparent brand artwork sits directly on the identity card surface.
class AboutBrandIcon extends StatelessWidget {
  final double size;

  const AboutBrandIcon({super.key, this.size = 112});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          'assets/logo/app_logo_adaptive.png',
          key: const ValueKey('about_brand_image'),
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

class _AboutContentClip extends CustomClipper<Rect> {
  const _AboutContentClip(this.top);
  final double top;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, top.clamp(0.0, size.height), size.width, size.height);

  @override
  bool shouldReclip(_AboutContentClip oldClipper) => oldClipper.top != top;
}

class _AboutHeader extends StatelessWidget {
  const _AboutHeader();

  @override
  Widget build(BuildContext context) {
    return FloatingPageHeader(
      title: 'about_title'.tr,
      fitTitle: true,
      protectLensContent: true,
      translucentOnScroll: true,
      titleStyle: _titleStyle(),
      backKey: const ValueKey('about_back_button'),
      titleKey: const ValueKey('about_page_title'),
    );
  }

  TextStyle _titleStyle() {
    final base = TextStyle(
      color: AppColors.ink,
      fontSize: 22,
      height: 1.2,
      fontWeight: FontWeight.w600,
    );
    return Get.locale == null || Get.locale?.languageCode == 'en'
        ? AppFonts.serif(base)
        : AppFonts.body(Get.locale, base: base);
  }
}

class _AboutSection extends StatelessWidget {
  final String title;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _AboutSection({
    required this.title,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: .2,
              color: AppColors.saffronText,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _AboutGlass(
          borderRadius: BorderRadius.circular(20),
          padding: padding,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ],
    );
  }
}

enum _ContributorAccent { primary, secondary, tertiary }

const double _contributorAvatarDiameter = 56;
const double _contributorPortraitScale = 1.04;
const EdgeInsets _contributorRowPadding = EdgeInsets.symmetric(vertical: 12);

class _ContributorRow extends StatelessWidget {
  final String profileUrl;
  final String initials;
  final String name;
  final String imageAsset;
  final Alignment portraitAlignment;
  final String roleKey;
  final String detailKey;
  final _ContributorAccent accentKind;

  const _ContributorRow({
    required this.profileUrl,
    required this.initials,
    required this.name,
    required this.imageAsset,
    required this.portraitAlignment,
    required this.roleKey,
    required this.detailKey,
    required this.accentKind,
  });

  @override
  Widget build(BuildContext context) {
    final accent = switch (accentKind) {
      _ContributorAccent.primary => AppColors.goldText,
      _ContributorAccent.secondary => AppColors.softGreenDeep,
      _ContributorAccent.tertiary => AppColors.violet,
    };
    final contents = Padding(
      padding: _contributorRowPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            key: ValueKey('about_contributor_avatar_$initials'),
            width: _contributorAvatarDiameter,
            height: _contributorAvatarDiameter,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: AppColors.isDark ? .12 : .08),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: AppColors.isDark ? .04 : .16),
                  blurRadius: AppColors.isDark ? 7 : 12,
                ),
              ],
            ),
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: accent, width: 1.4),
            ),
            child: ClipOval(
              child: Transform.scale(
                key: ValueKey('about_contributor_portrait_transform_$initials'),
                scale: _contributorPortraitScale,
                alignment: portraitAlignment,
                child: Image.asset(
                  imageAsset,
                  key: ValueKey('about_contributor_portrait_$initials'),
                  width: _contributorAvatarDiameter,
                  height: _contributorAvatarDiameter,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: accent.withValues(
                      alpha: AppColors.isDark ? .12 : .08,
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: AppFonts.display(
                          Get.locale,
                          base: TextStyle(
                            color: accent,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      color: AppColors.ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  roleKey.tr,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detailKey.tr,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.inkFaint,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
        ],
      ),
    );
    void openProfile() {
      requestAcceptedLightHaptic();
      unawaited(_openExternalUrl(context, profileUrl));
    }

    return Semantics(
      label: '$name, ${roleKey.tr}, ${detailKey.tr}',
      hint: 'about_external_profile'.tr,
      button: true,
      excludeSemantics: true,
      onTap: openProfile,
      child: SpringPressFeedback.builder(
        key: ValueKey('about_contributor_$initials'),
        builder: (context, states) => Material(
          color: Colors.transparent,
          child: InkWell(
            statesController: states,
            borderRadius: BorderRadius.circular(14),
            onTap: openProfile,
            child: contents,
          ),
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final VoidCallback? onTap;

  const _AboutRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final contents = Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Icon(icon, color: AppColors.saffronDeep, size: 25),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                    height: 1.18,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.inkSoft,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailingText != null) ...[
            const SizedBox(width: 10),
            Text(
              trailingText!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (onTap != null) ...[
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
          ],
        ],
      ),
    );
    if (onTap == null) return contents;
    return SpringPressFeedback.builder(
      builder: (context, states) => Material(
        color: Colors.transparent,
        child: InkWell(
          statesController: states,
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: contents,
        ),
      ),
    );
  }
}

class _AboutDivider extends StatelessWidget {
  const _AboutDivider();

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    color: AppColors.ink.withValues(alpha: AppColors.isDark ? .08 : .07),
  );
}

void _showFaq(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 760),
    builder: (context) => SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          bottom: 12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: GlassSurface.chrome(
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          fill: AppColors.creamCard.withValues(alpha: .94),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.inkSoft.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'about_faq'.tr,
                    style: AppFonts.display(
                      Get.locale,
                      base: TextStyle(
                        color: AppColors.ink,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        for (var i = 1; i <= 12; i++) ...[
                          if (i > 1) const _AboutDivider(),
                          _FaqItem(
                            questionKey: 'settings_faq_q$i',
                            answerKey: 'settings_faq_a$i',
                          ),
                        ],
                      ],
                    ),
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

class _FaqItem extends StatefulWidget {
  final String questionKey;
  final String answerKey;

  const _FaqItem({required this.questionKey, required this.answerKey});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SpringPressFeedback.builder(
          key: ValueKey('about_faq_header_${widget.questionKey}'),
          builder: (context, states) => Material(
            color: Colors.transparent,
            child: InkWell(
              statesController: states,
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() => _open = !_open);
                requestAcceptedSelectionHaptic();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.questionKey.tr,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? .5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: AppColors.saffronDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(bottom: 12, right: 28),
            child: Text(
              widget.answerKey.tr,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.inkSoft,
                height: 1.4,
              ),
            ),
          ),
          crossFadeState: _open
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 180),
        ),
      ],
    );
  }
}

Future<void> _openSupportEmail({required String subject}) async {
  final uri = Uri(
    scheme: 'mailto',
    path: 'balnadu.studio@gmail.com',
    query: 'subject=${Uri.encodeComponent(subject)}',
  );
  try {
    if (!await launchUrl(uri)) throw Exception('no mail handler');
  } catch (_) {
    _showActionError('settings_feedback_failed'.tr);
  }
}

Future<void> _openExternalUrl(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    // The same concise failure is used for missing handlers and plugin errors.
  }
  if (context.mounted) _showAboutError(context, 'about_link_failed');
}

bool _sharingBalnadu = false;

Future<void> _shareBalnadu(BuildContext context) async {
  if (_sharingBalnadu) return;
  _sharingBalnadu = true;
  try {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    List<XFile>? files;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final result = await const MethodChannel(
        'balnadu/installed_apk',
      ).invokeMapMethod<String, dynamic>('prepareShare');
      if (result?['status'] == 'split') {
        if (context.mounted) _showAboutError(context, 'about_share_split');
        return;
      }
      final path = result?['path'];
      if (result?['status'] != 'ready' || path is! String || path.isEmpty) {
        throw StateError('APK unavailable');
      }
      files = [
        XFile(path, mimeType: 'application/vnd.android.package-archive'),
      ];
    }
    await SharePlus.instance.share(
      ShareParams(
        text: 'about_share_message'.tr,
        files: files,
        fileNameOverrides: files == null ? null : ['Balnadu.apk'],
        sharePositionOrigin: origin,
      ),
    );
  } catch (_) {
    if (context.mounted) _showAboutError(context, 'about_share_prepare_failed');
  } finally {
    _sharingBalnadu = false;
  }
}

void _showAboutError(BuildContext context, String key) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(key.tr, style: TextStyle(color: AppColors.ink)),
      backgroundColor: AppColors.creamCard,
    ),
  );
}

void _showActionError(String title) {
  Get.snackbar(
    title,
    'settings_action_failed_message'.tr,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: AppColors.maroonSurface,
    colorText: Colors.white,
    margin: const EdgeInsets.all(14),
    borderRadius: 18,
  );
}
