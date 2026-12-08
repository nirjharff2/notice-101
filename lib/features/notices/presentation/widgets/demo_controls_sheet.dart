import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/core/theme/app_theme.dart';
import 'package:notice_101/features/notices/domain/debug_options.dart';

class DemoControlsSheet extends StatefulWidget {
  const DemoControlsSheet({
    required this.options,
    required this.onRefresh,
    super.key,
  });

  final DebugOptions options;
  final Future<void> Function() onRefresh;

  @override
  State<DemoControlsSheet> createState() => _DemoControlsSheetState();
}

class _DemoControlsSheetState extends State<DemoControlsSheet> {
  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(tokens.xl, 0, tokens.xl, tokens.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('demo_title'.tr(), style: text.titleLarge),
            SizedBox(height: tokens.sm),
            Text(
              'demo_subtitle'.tr(),
              style: text.bodyMedium?.copyWith(color: tokens.muted),
            ),
            SizedBox(height: tokens.lg),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _toggle(
                      key: 'debug-fail-load',
                      title: 'demo_load_failure',
                      hint: 'demo_load_failure_hint',
                      value: widget.options.failNextLoad,
                      onChanged: (value) => widget.options.failNextLoad = value,
                    ),
                    _toggle(
                      key: 'debug-fail-save',
                      title: 'demo_save_failure',
                      hint: 'demo_save_failure_hint',
                      value: widget.options.failNextSave,
                      onChanged: (value) => widget.options.failNextSave = value,
                    ),
                    _toggle(
                      key: 'debug-empty',
                      title: 'demo_empty',
                      hint: 'demo_empty_hint',
                      value: widget.options.emptyResponse,
                      onChanged: (value) =>
                          widget.options.emptyResponse = value,
                    ),
                    _toggle(
                      key: 'debug-offline',
                      title: 'demo_offline',
                      hint: 'demo_offline_hint',
                      value: widget.options.simulateOffline,
                      onChanged: (value) =>
                          widget.options.simulateOffline = value,
                    ),
                    SizedBox(height: tokens.md),
                    Container(
                      padding: EdgeInsets.all(tokens.md),
                      decoration: BoxDecoration(
                        color: tokens.accentSoft,
                        borderRadius: BorderRadius.circular(
                          tokens.controlRadius,
                        ),
                      ),
                      child: Text(
                        'demo_note'.tr(),
                        style: text.bodySmall?.copyWith(color: tokens.accent),
                      ),
                    ),
                    SizedBox(height: tokens.lg),
                  ],
                ),
              ),
            ),
            FilledButton.icon(
              key: const ValueKey('debug-apply-refresh'),
              onPressed: () {
                Navigator.of(context).pop();
                unawaited(widget.onRefresh());
              },
              icon: Icon(Icons.refresh_rounded, size: tokens.smallIcon),
              label: Text('demo_refresh'.tr()),
            ),
            SizedBox(height: tokens.xs),
            TextButton(
              key: const ValueKey('debug-done'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text('demo_close'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggle({
    required String key,
    required String title,
    required String hint,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => SwitchListTile.adaptive(
    key: ValueKey(key),
    contentPadding: EdgeInsets.zero,
    title: Text(title.tr(), style: Theme.of(context).textTheme.labelLarge),
    subtitle: Text(hint.tr(), style: Theme.of(context).textTheme.bodySmall),
    value: value,
    onChanged: (next) => setState(() => onChanged(next)),
  );
}
