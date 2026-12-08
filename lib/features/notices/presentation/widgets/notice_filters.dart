import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/core/theme/app_theme.dart';

class NoticeFilters extends StatelessWidget {
  const NoticeFilters({
    required this.unreadOnly,
    required this.unreadCount,
    required this.category,
    required this.onUnreadChanged,
    required this.onCategoryChanged,
    super.key,
  });

  final bool unreadOnly;
  final int unreadCount;
  final String? category;
  final ValueChanged<bool> onUnreadChanged;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    final count = NumberFormat.decimalPattern(context.locale.languageCode)
        .format(unreadCount);
    return Semantics(
      container: true,
      label: 'filter_semantics'.tr(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.all(tokens.xxs),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border.all(color: tokens.border),
              borderRadius: BorderRadius.circular(
                tokens.controlRadius + tokens.xxs,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _Segment(
                    key: const ValueKey('filter-all'),
                    selected: !unreadOnly,
                    onPressed: () => onUnreadChanged(false),
                    label: 'all'.tr(),
                    icon: Icons.view_agenda_outlined,
                  ),
                ),
                SizedBox(width: tokens.xxs),
                Expanded(
                  child: _Segment(
                    key: const ValueKey('filter-unread'),
                    selected: unreadOnly,
                    onPressed: () => onUnreadChanged(true),
                    label: 'unread'.tr(),
                    trailing: count,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: tokens.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final value in <String?>[
                  null,
                  'classes',
                  'exams',
                  'general',
                ])
                  Padding(
                    padding: EdgeInsets.only(right: tokens.sm),
                    child: Semantics(
                      selected: category == value,
                      child: TextButton(
                        key: ValueKey('category-${value ?? 'all'}'),
                        onPressed: () => onCategoryChanged(value),
                        style: TextButton.styleFrom(
                          foregroundColor: category == value
                              ? tokens.ink
                              : tokens.muted,
                          backgroundColor: category == value
                              ? tokens.border.withValues(alpha: 0.55)
                              : null,
                          padding: EdgeInsets.symmetric(horizontal: tokens.md),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              tokens.controlRadius,
                            ),
                          ),
                          textStyle: text.labelMedium,
                        ),
                        child: Text(
                          (value == null ? 'categories_all' : 'category_$value')
                              .tr(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.selected,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailing,
    super.key,
  });

  final bool selected;
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.onPrimary : tokens.muted;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? tokens.accent : tokens.surface,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: tokens.tapTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.sm,
                vertical: tokens.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: tokens.smallIcon, color: foreground),
                    SizedBox(width: tokens.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: foreground),
                    ),
                  ),
                  if (trailing != null) ...[
                    SizedBox(width: tokens.sm),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.xs,
                        vertical: tokens.xxs / 2,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? foreground.withValues(alpha: 0.15)
                            : tokens.accentSoft,
                        borderRadius: BorderRadius.circular(tokens.xs),
                      ),
                      child: Text(
                        trailing!,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: selected ? foreground : tokens.accent,
                            ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
