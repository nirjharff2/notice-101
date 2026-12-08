import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/core/theme/app_theme.dart';
import 'package:notice_101/features/notices/domain/notice.dart';

class NoticeCard extends StatelessWidget {
  const NoticeCard({
    required this.notice,
    required this.expanded,
    required this.saving,
    required this.onToggle,
    super.key,
  });

  final Notice notice;
  final bool expanded;
  final bool saving;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    final locale = context.locale.languageCode;
    final title = notice.title(locale);
    final category = 'category_${notice.category}'.tr();
    final time = _time(notice.publishedAt, locale);
    final (icon, tint, backdrop) = switch (notice.category) {
      'classes' => (
        Icons.auto_stories_outlined,
        tokens.accent,
        tokens.accentSoft,
      ),
      'exams' => (Icons.assignment_outlined, tokens.exam, tokens.examSoft),
      _ => (Icons.campaign_outlined, tokens.general, tokens.generalSoft),
    };
    final header = Padding(
      padding: EdgeInsets.all(tokens.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: tokens.iconBox,
            height: tokens.iconBox,
            decoration: BoxDecoration(
              color: backdrop,
              borderRadius: BorderRadius.circular(tokens.controlRadius),
            ),
            child: Icon(icon, size: tokens.mediumIcon, color: tint),
          ),
          SizedBox(width: tokens.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: tokens.sm,
                  runSpacing: tokens.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      category,
                      style: text.labelMedium?.copyWith(color: tokens.muted),
                    ),
                    if (!notice.isRead)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: tokens.xs,
                          vertical: tokens.xxs / 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.accentSoft,
                          borderRadius: BorderRadius.circular(tokens.xs),
                        ),
                        child: Text(
                          'new_label'.tr(),
                          style: text.labelSmall?.copyWith(
                            color: tokens.accent,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: tokens.xxs),
                Text(
                  title,
                  style: text.titleMedium?.copyWith(
                    color: notice.isRead ? tokens.muted : tokens.ink,
                    fontWeight: notice.isRead
                        ? FontWeight.w600
                        : FontWeight.w800,
                  ),
                ),
                SizedBox(height: tokens.xs),
                Text(time, style: text.bodySmall),
              ],
            ),
          ),
          SizedBox(width: tokens.xs),
          Padding(
            padding: EdgeInsets.only(top: tokens.xxs),
            child: AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: Duration(
                milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 180,
              ),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: tokens.smallIcon,
                color: tokens.muted,
              ),
            ),
          ),
        ],
      ),
    );

    return AnimatedSize(
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 220,
      ),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(
            color: notice.isRead ? tokens.border : tokens.unreadBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: tokens.shadow,
              blurRadius: tokens.xl,
              offset: Offset(0, tokens.xxs),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          child: Material(
            color: tokens.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  button: true,
                  enabled: onToggle != null,
                  label: 'notice_accessibility'.tr(
                    namedArgs: {
                      'title': title,
                      'category': category,
                      'time': time,
                      'status': notice.isRead
                          ? 'read_label'.tr()
                          : 'new_label'.tr(),
                    },
                  ),
                  hint: expanded
                      ? 'close_notice_hint'.tr()
                      : 'open_notice_hint'.tr(),
                  onTap: onToggle,
                  child: ExcludeSemantics(
                    child: InkWell(onTap: onToggle, child: header),
                  ),
                ),
                if (expanded)
                  Padding(
                    key: ValueKey('expanded-${notice.id}'),
                    padding: EdgeInsets.fromLTRB(
                      tokens.lg,
                      0,
                      tokens.lg,
                      tokens.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: tokens.lg),
                        SizedBox(height: tokens.xs),
                        Text(notice.body(locale), style: text.bodyLarge),
                        SizedBox(height: tokens.lg),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: tokens.xxs / 2),
                              child: saving
                                  ? SizedBox.square(
                                      dimension: tokens.md,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 1.5,
                                      ),
                                    )
                                  : Icon(
                                      notice.isRead
                                          ? Icons.check_circle_outline_rounded
                                          : Icons.info_outline_rounded,
                                      size: tokens.smallIcon,
                                      color: notice.isRead
                                          ? tokens.accent
                                          : tokens.error,
                                    ),
                            ),
                            SizedBox(width: tokens.sm),
                            Expanded(
                              child: Text(
                                (saving
                                        ? 'saving'
                                        : notice.isRead
                                        ? 'saved'
                                        : 'not_saved')
                                    .tr(),
                                style: text.bodySmall?.copyWith(
                                  color: notice.isRead
                                      ? tokens.muted
                                      : tokens.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: onToggle,
                            child: Text('close_notice'.tr()),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _time(String value, String locale) {
    final parts = value.split(':');
    final hour = int.tryParse(parts.first) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateFormat.jm(locale).format(DateTime(2000, 1, 1, hour, minute));
  }
}
