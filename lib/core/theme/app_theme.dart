import 'package:material_ui/material_ui.dart';

/// The complete visual vocabulary. Widgets read their colour and spacing here.
@immutable
class NoticeTokens extends ThemeExtension<NoticeTokens> {
  const NoticeTokens({
    required this.canvas,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.border,
    required this.accent,
    required this.accentSoft,
    required this.hero,
    required this.heroInk,
    required this.heroMuted,
    required this.heroDecoration,
    required this.unreadBorder,
    required this.skeleton,
    required this.skeletonHighlight,
    required this.error,
    required this.errorSoft,
    required this.exam,
    required this.examSoft,
    required this.general,
    required this.generalSoft,
    required this.shadow,
  });

  final Color canvas;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color border;
  final Color accent;
  final Color accentSoft;
  final Color hero;
  final Color heroInk;
  final Color heroMuted;
  final Color heroDecoration;
  final Color unreadBorder;
  final Color skeleton;
  final Color skeletonHighlight;
  final Color error;
  final Color errorSoft;
  final Color exam;
  final Color examSoft;
  final Color general;
  final Color generalSoft;
  final Color shadow;

  double get xxs => 4;
  double get xs => 6;
  double get sm => 8;
  double get md => 12;
  double get lg => 16;
  double get xl => 24;
  double get xxl => 32;
  double get xxxl => 48;
  double get cardRadius => 22;
  double get heroRadius => 28;
  double get controlRadius => 14;
  double get pillRadius => 999;
  double get tapTarget => 48;
  double get iconBox => 44;
  double get smallIcon => 18;
  double get mediumIcon => 22;
  double get largeIcon => 28;
  double get maxContentWidth => 620;

  static NoticeTokens of(BuildContext context) =>
      Theme.of(context).extension<NoticeTokens>()!;

  @override
  NoticeTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? ink,
    Color? muted,
    Color? border,
    Color? accent,
    Color? accentSoft,
    Color? hero,
    Color? heroInk,
    Color? heroMuted,
    Color? heroDecoration,
    Color? unreadBorder,
    Color? skeleton,
    Color? skeletonHighlight,
    Color? error,
    Color? errorSoft,
    Color? exam,
    Color? examSoft,
    Color? general,
    Color? generalSoft,
    Color? shadow,
  }) => NoticeTokens(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    border: border ?? this.border,
    accent: accent ?? this.accent,
    accentSoft: accentSoft ?? this.accentSoft,
    hero: hero ?? this.hero,
    heroInk: heroInk ?? this.heroInk,
    heroMuted: heroMuted ?? this.heroMuted,
    heroDecoration: heroDecoration ?? this.heroDecoration,
    unreadBorder: unreadBorder ?? this.unreadBorder,
    skeleton: skeleton ?? this.skeleton,
    skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
    error: error ?? this.error,
    errorSoft: errorSoft ?? this.errorSoft,
    exam: exam ?? this.exam,
    examSoft: examSoft ?? this.examSoft,
    general: general ?? this.general,
    generalSoft: generalSoft ?? this.generalSoft,
    shadow: shadow ?? this.shadow,
  );

  @override
  NoticeTokens lerp(covariant NoticeTokens? other, double t) {
    if (other == null) return this;
    return NoticeTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
      heroInk: Color.lerp(heroInk, other.heroInk, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroDecoration: Color.lerp(heroDecoration, other.heroDecoration, t)!,
      unreadBorder: Color.lerp(unreadBorder, other.unreadBorder, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      skeletonHighlight: Color.lerp(
        skeletonHighlight,
        other.skeletonHighlight,
        t,
      )!,
      error: Color.lerp(error, other.error, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      exam: Color.lerp(exam, other.exam, t)!,
      examSoft: Color.lerp(examSoft, other.examSoft, t)!,
      general: Color.lerp(general, other.general, t)!,
      generalSoft: Color.lerp(generalSoft, other.generalSoft, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

abstract final class AppTheme {
  static final ThemeData light = _build(
    Brightness.light,
    const NoticeTokens(
      canvas: Color(0xFFF4F7F6),
      surface: Color(0xFFFFFFFF),
      ink: Color(0xFF0F2530),
      muted: Color(0xFF5C7078),
      border: Color(0xFFDFE8E7),
      accent: Color(0xFF087F99),
      accentSoft: Color(0xFFE6F6FA),
      hero: Color(0xFF123D46),
      heroInk: Color(0xFFF1FCFB),
      heroMuted: Color(0xFFBBD5D8),
      heroDecoration: Color(0xFF7ED7DD),
      unreadBorder: Color(0xFFB4DCE2),
      skeleton: Color(0xFFE0E9E8),
      skeletonHighlight: Color(0xFFEDF2F1),
      error: Color(0xFFBF343B),
      errorSoft: Color(0xFFFDEBEC),
      exam: Color(0xFF94641E),
      examSoft: Color(0xFFFFF3DD),
      general: Color(0xFF69609A),
      generalSoft: Color(0xFFF0EDF8),
      shadow: Color(0x080E343C),
    ),
  );

  static final ThemeData dark = _build(
    Brightness.dark,
    const NoticeTokens(
      canvas: Color(0xFF0A191E),
      surface: Color(0xFF13282E),
      ink: Color(0xFFEAF4F4),
      muted: Color(0xFFADBDC2),
      border: Color(0xFF294047),
      accent: Color(0xFF7AD6E8),
      accentSoft: Color(0xFF173F48),
      hero: Color(0xFF173E47),
      heroInk: Color(0xFFF1FCFB),
      heroMuted: Color(0xFFBBD5D8),
      heroDecoration: Color(0xFF7ED7DD),
      unreadBorder: Color(0xFF39616C),
      skeleton: Color(0xFF29434A),
      skeletonHighlight: Color(0xFF344F57),
      error: Color(0xFFFFA4A8),
      errorSoft: Color(0xFF47282E),
      exam: Color(0xFFF0CE87),
      examSoft: Color(0xFF3A3428),
      general: Color(0xFFC5B9F1),
      generalSoft: Color(0xFF332F4C),
      shadow: Color(0x24000000),
    ),
  );

  static ThemeData _build(Brightness brightness, NoticeTokens tokens) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0891B2),
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: brightness == Brightness.light
          ? tokens.surface
          : tokens.canvas,
      surface: tokens.surface,
      onSurface: tokens.ink,
      error: tokens.error,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.canvas,
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansBengali'],
      extensions: [tokens],
    );
    final text = base.textTheme.apply(
      bodyColor: tokens.ink,
      displayColor: tokens.ink,
    );
    return base.copyWith(
      textTheme: text.copyWith(
        headlineLarge: text.headlineLarge?.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          height: 1.22,
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontSize: 25,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          height: 1.3,
        ),
        titleLarge: text.titleLarge?.copyWith(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          height: 1.3,
        ),
        titleMedium: text.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          height: 1.45,
        ),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 15, height: 1.7),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 13, height: 1.6),
        bodySmall: text.bodySmall?.copyWith(
          fontSize: 11,
          height: 1.5,
          color: tokens.muted,
        ),
        labelLarge: text.labelLarge?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.5,
        ),
        labelMedium: text.labelMedium?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          height: 1.5,
        ),
        labelSmall: text.labelSmall?.copyWith(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.3,
          height: 1.5,
        ),
      ),
      dividerTheme: DividerThemeData(color: tokens.border, thickness: 1),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: tokens.muted,
          minimumSize: Size.square(tokens.tapTarget),
          padding: EdgeInsets.all(tokens.md),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: Size(tokens.tapTarget, tokens.tapTarget),
          padding: EdgeInsets.symmetric(
            horizontal: tokens.xl,
            vertical: tokens.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.controlRadius),
          ),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: Size(tokens.tapTarget, tokens.tapTarget),
          padding: EdgeInsets.symmetric(horizontal: tokens.md),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.hero,
        contentTextStyle: text.bodyMedium?.copyWith(color: tokens.heroInk),
        actionTextColor: tokens.heroDecoration,
        insetPadding: EdgeInsets.all(tokens.lg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        showDragHandle: true,
        dragHandleColor: tokens.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.heroRadius),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: tokens.accent),
    );
  }
}
