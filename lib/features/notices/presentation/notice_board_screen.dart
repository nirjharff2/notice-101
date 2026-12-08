import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/app/dependencies.dart';
import 'package:notice_101/app/settings_controller.dart';
import 'package:notice_101/core/theme/app_theme.dart';
import 'package:notice_101/features/notices/presentation/notice_board_state.dart';
import 'package:notice_101/features/notices/presentation/notices_controller.dart';
import 'package:notice_101/features/notices/presentation/widgets/board_states.dart';
import 'package:notice_101/features/notices/presentation/widgets/demo_controls_sheet.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_card.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_filters.dart';
import 'package:notice_101/features/notices/presentation/widgets/welcome_banner.dart';

class NoticeBoardScreen extends ConsumerWidget {
  const NoticeBoardScreen({super.key});

  static const _enableDemoTools = bool.fromEnvironment(
    'ENABLE_DEMO_TOOLS',
    defaultValue: kDebugMode,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    final state = ref.watch(noticesControllerProvider);
    final controller = ref.read(noticesControllerProvider.notifier);

    ref.listen<NoticeBoardState>(noticesControllerProvider, (previous, next) {
      final failure = next.failure;
      if (failure == null ||
          previous?.failureRevision == next.failureRevision) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            key: const ValueKey('save-failure-snackbar'),
            duration: const Duration(seconds: 8),
            content: Text(failure.messageKey.tr()),
            action: SnackBarAction(
              label: 'retry'.tr(),
              onPressed: () => unawaited(controller.retrySave(failure)),
            ),
          ),
        );
    });

    return Scaffold(
      key: const ValueKey('notice-board'),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: tokens.maxContentWidth),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pagePadding = constraints.maxWidth < 360
                    ? tokens.lg
                    : tokens.xl;
                return RefreshIndicator(
                  onRefresh: controller.refresh,
                  color: tokens.accent,
                  backgroundColor: tokens.surface,
                  child: CustomScrollView(
                    key: const ValueKey('notice-scroll'),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          pagePadding,
                          tokens.sm,
                          pagePadding,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _toolbar(context, ref),
                              SizedBox(height: tokens.lg),
                              const WelcomeBanner(),
                              SizedBox(height: tokens.xxl),
                              _sectionHeading(
                                context,
                                state,
                                controller.markAllRead,
                              ),
                              SizedBox(height: tokens.lg),
                              NoticeFilters(
                                unreadOnly: state.unreadOnly,
                                unreadCount: state.unreadCount,
                                category: state.category,
                                onUnreadChanged: controller.setUnreadOnly,
                                onCategoryChanged: controller.setCategory,
                              ),
                              SizedBox(height: tokens.md),
                              if (state.refreshing)
                                Padding(
                                  padding: EdgeInsets.only(bottom: tokens.md),
                                  child: Semantics(
                                    label: 'refreshing'.tr(),
                                    child: LinearProgressIndicator(
                                      minHeight: tokens.xxs / 2,
                                      borderRadius: BorderRadius.circular(
                                        tokens.xs,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: pagePadding),
                        sliver: _body(context, state, controller),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            tokens.xl,
                            tokens.xl,
                            tokens.xl,
                            tokens.xxl,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.south_rounded,
                                size: tokens.md,
                                color: tokens.muted,
                              ),
                              SizedBox(width: tokens.xs),
                              Flexible(
                                child: Text(
                                  'refresh_hint'.tr(),
                                  textAlign: TextAlign.center,
                                  style: text.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolbar(BuildContext context, WidgetRef ref) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final english = context.locale.languageCode == 'en';
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'brand_name'.tr()),
                  TextSpan(
                    text: ' ${'brand_code'.tr()}',
                    style: TextStyle(color: tokens.accent),
                  ),
                ],
              ),
              style: text.titleLarge,
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('theme-toggle'),
          tooltip: (dark ? 'theme_light' : 'theme_dark').tr(),
          onPressed: () => unawaited(
            ref
                .read(themeModeControllerProvider.notifier)
                .setMode(dark ? ThemeMode.light : ThemeMode.dark),
          ),
          icon: Icon(
            dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: tokens.mediumIcon,
          ),
        ),
        IconButton(
          key: const ValueKey('language-toggle'),
          tooltip: (english ? 'language_toggle' : 'language_english').tr(),
          onPressed: () =>
              unawaited(context.setLocale(Locale(english ? 'bn' : 'en'))),
          icon: Icon(Icons.translate_rounded, size: tokens.mediumIcon),
        ),
        if (_enableDemoTools)
          IconButton(
            key: const ValueKey('demo-tools'),
            tooltip: 'demo_tools'.tr(),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => DemoControlsSheet(
                options: ref.read(debugOptionsProvider),
                onRefresh: ref.read(noticesControllerProvider.notifier).refresh,
              ),
            ),
            icon: Icon(Icons.tune_rounded, size: tokens.mediumIcon),
          ),
      ],
    );
  }

  Widget _sectionHeading(
    BuildContext context,
    NoticeBoardState state,
    Future<void> Function() onMarkAll,
  ) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    final count = NumberFormat.decimalPattern(context.locale.languageCode)
        .format(state.unreadCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: tokens.md,
          runSpacing: tokens.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text('board_title'.tr(), style: text.headlineSmall),
            ),
            if (state.status == NoticeLoadStatus.ready)
              Semantics(
                label: 'unread_badge_semantics'.tr(namedArgs: {'count': count}),
                liveRegion: true,
                child: ExcludeSemantics(
                  child: Container(
                    key: const ValueKey('unread-count'),
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.sm,
                      vertical: tokens.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: BorderRadius.circular(tokens.sm),
                    ),
                    child: Text(
                      'unread_count'.tr(namedArgs: {'count': count}),
                      style: text.labelMedium?.copyWith(color: tokens.accent),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: tokens.xxs),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: tokens.sm,
          children: [
            Text('board_subtitle'.tr(), style: text.bodySmall),
            Tooltip(
              message: 'mark_all_read_hint'.tr(),
              child: TextButton.icon(
                key: const ValueKey('mark-all-read'),
                onPressed:
                    state.status != NoticeLoadStatus.ready ||
                        state.unreadCount == 0 ||
                        state.isBusy
                    ? null
                    : () => unawaited(onMarkAll()),
                icon: Icon(Icons.done_all_rounded, size: tokens.smallIcon),
                label: Text('mark_all_read'.tr()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _body(
    BuildContext context,
    NoticeBoardState state,
    NoticesController controller,
  ) {
    final tokens = NoticeTokens.of(context);
    if (state.status == NoticeLoadStatus.loading) {
      return const SliverToBoxAdapter(
        child: BoardSkeleton(key: ValueKey('loading-state')),
      );
    }
    if (state.status == NoticeLoadStatus.error) {
      return SliverToBoxAdapter(
        child: BoardMessage(
          key: const ValueKey('error-state'),
          titleKey: 'load_error_title',
          bodyKey: 'load_error_message',
          icon: Icons.wifi_off_rounded,
          isError: true,
          actionLabelKey: 'retry',
          actionKey: const ValueKey('retry-load'),
          onAction: () => unawaited(controller.retryLoad()),
        ),
      );
    }
    if (state.visibleNotices.isEmpty) {
      final hasNotices = state.notices.isNotEmpty;
      final caughtUp = hasNotices && state.unreadOnly && state.unreadCount == 0;
      final categoryEmpty = hasNotices && !caughtUp;
      return SliverToBoxAdapter(
        child: BoardMessage(
          key: ValueKey(caughtUp ? 'caught-up-state' : 'empty-state'),
          titleKey: caughtUp
              ? 'caught_up_title'
              : categoryEmpty
              ? 'category_empty_title'
              : 'empty_title',
          bodyKey: caughtUp
              ? 'caught_up_message'
              : categoryEmpty
              ? 'category_empty_message'
              : 'empty_message',
          icon: caughtUp
              ? Icons.done_all_rounded
              : Icons.mark_email_read_outlined,
          actionLabelKey: hasNotices ? 'show_all' : null,
          onAction: hasNotices
              ? () {
                  controller.setUnreadOnly(false);
                  controller.setCategory(null);
                }
              : null,
        ),
      );
    }
    return SliverList.builder(
      itemCount: state.visibleNotices.length,
      itemBuilder: (context, index) {
        final notice = state.visibleNotices[index];
        return Padding(
          padding: EdgeInsets.only(bottom: tokens.md),
          child: NoticeCard(
            key: ValueKey('notice-${notice.id}'),
            notice: notice,
            expanded: state.expandedId == notice.id,
            saving: state.pendingIds.contains(notice.id) || state.bulkPending,
            onToggle:
                state.refreshing ||
                    state.bulkPending ||
                    state.pendingIds.contains(notice.id)
                ? null
                : () => unawaited(controller.toggleNotice(notice.id)),
          ),
        );
      },
    );
  }
}
