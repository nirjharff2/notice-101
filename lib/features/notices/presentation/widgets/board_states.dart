import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/core/theme/app_theme.dart';

class BoardSkeleton extends StatelessWidget {
  const BoardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    return Semantics(
      label: 'loading_semantics'.tr(),
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          children: List.generate(
            4,
            (index) => Padding(
              padding: EdgeInsets.only(bottom: tokens.md),
              child: Container(
                padding: EdgeInsets.all(tokens.lg),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SkeletonBar(
                      width: tokens.iconBox,
                      height: tokens.iconBox,
                      radius: tokens.controlRadius,
                    ),
                    SizedBox(width: tokens.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SkeletonBar(
                            width: tokens.xxxl * 1.4,
                            height: tokens.sm,
                          ),
                          SizedBox(height: tokens.md),
                          _SkeletonBar(
                            width: double.infinity,
                            height: tokens.md,
                          ),
                          SizedBox(height: tokens.sm),
                          FractionallySizedBox(
                            widthFactor: index.isEven ? 0.64 : 0.82,
                            child: _SkeletonBar(
                              width: double.infinity,
                              height: tokens.md,
                            ),
                          ),
                          SizedBox(height: tokens.md),
                          _SkeletonBar(width: tokens.xxxl, height: tokens.xs),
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
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.height, this.radius});

  final double width;
  final double height;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius ?? tokens.xs),
        gradient: LinearGradient(
          colors: [tokens.skeleton, tokens.skeletonHighlight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}

class BoardMessage extends StatelessWidget {
  const BoardMessage({
    required this.titleKey,
    required this.bodyKey,
    required this.icon,
    this.actionLabelKey,
    this.onAction,
    this.actionKey,
    this.isError = false,
    super.key,
  });

  final String titleKey;
  final String bodyKey;
  final IconData icon;
  final String? actionLabelKey;
  final VoidCallback? onAction;
  final Key? actionKey;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    final tint = isError ? tokens.error : tokens.accent;
    final backdrop = isError ? tokens.errorSoft : tokens.accentSoft;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.lg,
        vertical: tokens.xxl,
      ),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Container(
              padding: EdgeInsets.all(tokens.md),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: backdrop),
              ),
              child: Container(
                width: tokens.xxxl * 1.5,
                height: tokens.xxxl * 1.5,
                decoration: BoxDecoration(
                  color: backdrop,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: tint, size: tokens.xxl),
              ),
            ),
          ),
          SizedBox(height: tokens.xl),
          Text(
            titleKey.tr(),
            textAlign: TextAlign.center,
            style: text.titleLarge,
          ),
          SizedBox(height: tokens.sm),
          Text(
            bodyKey.tr(),
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: tokens.muted),
          ),
          if (onAction != null && actionLabelKey != null) ...[
            SizedBox(height: tokens.xl),
            FilledButton.icon(
              key: actionKey,
              onPressed: onAction,
              icon: Icon(
                isError ? Icons.refresh_rounded : Icons.arrow_forward_rounded,
                size: tokens.smallIcon,
              ),
              label: Text(actionLabelKey!.tr()),
            ),
          ],
        ],
      ),
    );
  }
}
