import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/badges.dart';
import '../data/sample_stories.dart';
import '../models/avatar_family.dart';
import '../models/in_app_notice.dart';
import '../models/story.dart';
import '../services/in_app_notifications.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/glass.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/heritage_surface.dart';
import 'my_avatar_screen.dart';
import 'profile_tab.dart';
import 'story_detail_screen.dart';

class NoticePresentation {
  const NoticePresentation(this.notice, this.catalogue);
  final InAppNotice notice;
  final List<Story> catalogue;

  Story? get story =>
      catalogue.firstWhereOrNull((item) => item.id == notice.subject);
  IconData get icon => switch (notice.kind) {
    NoticeKind.badge => Icons.workspace_premium_outlined,
    NoticeKind.story => Icons.auto_stories_outlined,
    NoticeKind.comic => Icons.collections_bookmark_outlined,
    NoticeKind.quizStory || NoticeKind.quizComic => Icons.quiz_outlined,
    NoticeKind.avatar => Icons.face_retouching_natural_outlined,
    NoticeKind.newStory => Icons.menu_book_rounded,
  };

  String get title => 'inbox_${notice.kind.name}_title'.tr;
  String get body {
    final subject = switch (notice.kind) {
      NoticeKind.badge =>
        allBadges
            .firstWhereOrNull((badge) => badge.id == notice.subject)
            ?.titleKey
            .tr,
      NoticeKind.avatar =>
        AvatarStage.values
            .firstWhereOrNull((stage) => stage.name == notice.subject)
            ?.labelKey
            .tr,
      _ => story?.displayTitle,
    };
    return subject == null
        ? 'inbox_unavailable'.tr
        : 'inbox_${notice.kind.name}_body'.trParams({'name': subject});
  }

  bool get canOpen => switch (notice.kind) {
    NoticeKind.badge =>
      allBadges.any((badge) => badge.id == notice.subject) &&
          Get.isRegistered<ProgressService>() &&
          Get.find<ProgressService>().earnedBadgeIds.contains(notice.subject),
    NoticeKind.avatar => AvatarStage.values.any(
      (stage) => stage.name == notice.subject,
    ),
    NoticeKind.comic => (story?.comicPageCount ?? 0) > 0,
    _ => story != null,
  };
}

Future<void> openNotificationCentre(BuildContext context) async {
  final service = InAppNotifications.maybe;
  final owner = service?.contextStamp;
  if (service == null ||
      owner == null ||
      !service.navigationAllowed ||
      !context.mounted ||
      ModalRoute.isCurrentOf(context) != true) {
    return;
  }
  await Navigator.of(context).push<void>(
    _inboxRoute(
      context,
      (_) => _ScopedInboxRoute(
        service: service,
        owner: owner,
        child: NotificationCentreScreen(service: service, owner: owner),
      ),
    ),
  );
}

/// Shared by the row and banner. The caller owns the in-flight input guard.
Future<void> openNoticeDestination(
  BuildContext context,
  InAppNotifications service,
  NoticeContext owner,
  InAppNotice notice,
) async {
  bool current() =>
      context.mounted &&
      ModalRoute.isCurrentOf(context) == true &&
      service.navigationAllowed &&
      service.contextStamp == owner;
  if (!current()) return;
  final display = NoticePresentation(notice, allStories());
  if (!display.canOpen ||
      !await service.markRead(
        owner.scope,
        notice.id,
        acceptAlreadyRead: true,
      ) ||
      !context.mounted ||
      !current() ||
      !display.canOpen) {
    return;
  }
  requestAcceptedLightHaptic();
  Widget protect(Widget page) =>
      _ScopedInboxRoute(service: service, owner: owner, child: page);
  if (notice.kind == NoticeKind.badge) {
    await showInboxBadge(
      context,
      allBadges.firstWhere((badge) => badge.id == notice.subject),
      protect,
    );
  } else {
    await Navigator.of(context).push<void>(
      _inboxRoute(
        context,
        (_) => protect(
          notice.kind == NoticeKind.avatar
              ? const MyAvatarScreen()
              : BahubaliDetailScreen(storyOverride: display.story!),
        ),
      ),
    );
  }
}

Route<void> _inboxRoute(BuildContext context, WidgetBuilder builder) {
  final reduced =
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  return reduced
      ? PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (context, _, _) => builder(context),
        )
      : MaterialPageRoute<void>(builder: builder);
}

class _ScopedInboxRoute extends StatefulWidget {
  const _ScopedInboxRoute({
    required this.service,
    required this.owner,
    required this.child,
  });
  final InAppNotifications service;
  final NoticeContext owner;
  final Widget child;

  @override
  State<_ScopedInboxRoute> createState() => _ScopedInboxRouteState();
}

class _ScopedInboxRouteState extends State<_ScopedInboxRoute> {
  bool _closing = false;

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!_closing &&
        widget.service.contextStamp == widget.owner &&
        widget.service.navigationAllowed) {
      return widget.child;
    }
    if (!_closing) {
      _closing = true;
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route?.isActive == true) route!.navigator?.removeRoute(route);
      });
    }
    return const SizedBox.shrink();
  });
}

class NotificationCentreScreen extends StatefulWidget {
  const NotificationCentreScreen({
    super.key,
    required this.service,
    required this.owner,
  });
  final InAppNotifications service;
  final NoticeContext owner;

  @override
  State<NotificationCentreScreen> createState() =>
      _NotificationCentreScreenState();
}

class _NotificationCentreScreenState extends State<NotificationCentreScreen> {
  bool _busy = false;

  Future<void> _accepted(Future<bool> Function() change) async {
    if (_busy || widget.service.contextStamp != widget.owner) return;
    _busy = true;
    try {
      final changed = await change();
      if (changed &&
          mounted &&
          widget.service.contextStamp == widget.owner &&
          widget.service.navigationAllowed) {
        requestAcceptedSelectionHaptic();
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _open(InAppNotice notice) async {
    if (_busy) return;
    _busy = true;
    try {
      await openNoticeDestination(
        context,
        widget.service,
        widget.owner,
        notice,
      );
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    if (Get.isRegistered<LanguageService>()) {
      Get.find<LanguageService>().currentLocale.value;
    }
    final inbox = widget.service;
    final items = inbox.entries;
    final count = inbox.unreadCount;
    final omitted = inbox.omittedUnread;
    final catalogue = allStories();
    final dates = MaterialLocalizations.of(context);
    final theme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: GlassPageAtmosphere(
        ornament: const HeritageSurface(strength: .65),
        child: SafeArea(
          child: FloatingPageOverlay(
            header: FloatingPageHeader(
              title: 'inbox_title'.tr,
              fitTitle: true,
              backKey: const ValueKey('inbox_back'),
            ),
            protectScrollUnder: false,
            collapseOnScroll: true,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: FloatingPageScrollView.builder(
                  underlapOnScroll: true,
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    FloatingPageOverlay.bodyTopPadding + 8,
                    16,
                    20,
                  ),
                  itemCount: items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      if (items.isEmpty && omitted == 0) {
                        return GlassSurface(
                          lens: Lens.card,
                          fill: AppColors.glassFillStrong,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.notifications_none_rounded,
                                size: 42,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'inbox_empty_title'.tr,
                                style: theme.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'inbox_empty_body'.tr,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'inbox_unread_count'.trParams({
                                  'count': '$count',
                                }),
                                style: theme.titleMedium,
                              ),
                              SpringPressFeedback.builder(
                                enabled: count != 0,
                                builder: (context, states) => TextButton(
                                  key: const ValueKey('inbox_mark_all'),
                                  statesController: states,
                                  onPressed: count == 0
                                      ? null
                                      : () => _accepted(
                                          () => inbox.markAllRead(
                                            widget.owner.scope,
                                          ),
                                        ),
                                  child: Text('inbox_mark_all'.tr),
                                ),
                              ),
                            ],
                          ),
                          if (omitted > 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'inbox_omitted'.trParams({'count': '$omitted'}),
                              ),
                            ),
                        ],
                      );
                    }
                    final item = items[index - 1];
                    final date = item.createdAt.toLocal();
                    final showDate =
                        index == 1 ||
                        !DateUtils.isSameDay(
                          date,
                          items[index - 2].createdAt.toLocal(),
                        );
                    final now = DateTime.now();
                    final label = DateUtils.isSameDay(date, now)
                        ? 'inbox_today'.tr
                        : dates.formatMediumDate(date);
                    return Column(
                      key: ValueKey(item.id),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showDate)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(5, 10, 5, 8),
                            child: Semantics(
                              header: true,
                              child: Text(label, style: theme.labelLarge),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _NoticeRow(
                            display: NoticePresentation(item, catalogue),
                            onOpen: () => _open(item),
                            onRead: () => _accepted(
                              () => inbox.markRead(widget.owner.scope, item.id),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  });
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({
    required this.display,
    required this.onOpen,
    required this.onRead,
  });
  final NoticePresentation display;
  final VoidCallback onOpen, onRead;

  @override
  Widget build(BuildContext context) {
    final item = display.notice;
    final theme = Theme.of(context).textTheme;
    final canOpen = display.canOpen;
    final radius = BorderRadius.circular(22);
    return GlassSurface(
      lens: Lens.card,
      borderRadius: radius,
      fill: item.unread
          ? Color.alphaBlend(
              AppColors.gold.withValues(alpha: .10),
              AppColors.glassFillStrong,
            )
          : AppColors.glassFillStrong,
      boxShadow: const [],
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            Expanded(
              child: SpringPressFeedback.builder(
                enabled: canOpen,
                builder: (context, states) => InkWell(
                  key: ValueKey('inbox_open_${item.id}'),
                  statesController: states,
                  borderRadius: radius,
                  onTap: canOpen ? onOpen : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 3, right: 11),
                          child: Icon(
                            display.icon,
                            size: 23,
                            color: AppColors.saffronText,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(display.title, style: theme.titleMedium),
                              const SizedBox(height: 4),
                              Text(display.body, style: theme.bodyMedium),
                              Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Text(
                                  (item.unread ? 'inbox_unread' : 'inbox_read')
                                      .tr,
                                  style: theme.labelMedium?.copyWith(
                                    color: AppColors.saffronText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (canOpen)
                          const Icon(Icons.chevron_right_rounded, size: 19),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (item.unread)
              IconButton(
                key: ValueKey('inbox_read_${item.id}'),
                tooltip: 'inbox_mark_read'.tr,
                onPressed: onRead,
                icon: const Icon(Icons.done_rounded),
              ),
          ],
        ),
      ),
    );
  }
}
