// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// カテゴリ別のパステル配色ペア（背景・アクセント・高コントラスト前景）。
@immutable
class ReasonColorPair {
  const ReasonColorPair({
    required this.background,
    required this.accent,
    required this.onBackground,
  });

  final Color background;
  final Color accent;
  final Color onBackground;

  static ReasonColorPair lerp(
    ReasonColorPair a,
    ReasonColorPair b,
    double t,
  ) {
    return ReasonColorPair(
      background: Color.lerp(a.background, b.background, t)!,
      accent: Color.lerp(a.accent, b.accent, t)!,
      onBackground: Color.lerp(a.onBackground, b.onBackground, t)!,
    );
  }
}

/// 状態表記用の配色ペア（背景・高コントラスト前景）。
@immutable
class StatusBadgeColors {
  const StatusBadgeColors({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;

  static StatusBadgeColors lerp(
    StatusBadgeColors a,
    StatusBadgeColors b,
    double t,
  ) {
    return StatusBadgeColors(
      background: Color.lerp(a.background, b.background, t)!,
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
    );
  }
}

/// クイック記録 CTA 用の専用配色トークン。
///
/// `ColorScheme.primary` / `secondary` とは分離し、ダイアログやスライダーへ
/// 意図せず淡い背景色が波及するのを防ぎつつ、枠線 3:1 以上・文字 AAA を確保する。
@immutable
class QuickActionColors {
  const QuickActionColors({
    required this.background,
    required this.foreground,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color border;

  static QuickActionColors lerp(
    QuickActionColors a,
    QuickActionColors b,
    double t,
  ) {
    return QuickActionColors(
      background: Color.lerp(a.background, b.background, t)!,
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      border: Color.lerp(a.border, b.border, t)!,
    );
  }
}

/// BabiLink 固有の意味的カラー拡張。ライト／低輝度ダーク両方で
/// WCAG AA（4.5:1 以上）および操作境界コントラスト（3:1 以上）を確保する。
@immutable
class BabiLinkPalette extends ThemeExtension<BabiLinkPalette> {
  const BabiLinkPalette({
    required this.hungry,
    required this.diaper,
    required this.health,
    required this.sleepyOrComfort,
    required this.inRange,
    required this.low,
    required this.high,
    required this.unknown,
    required this.quickDiaper,
    required this.quickFeeding,
    required this.readOnlyCardBorder,
    required this.interactiveCardBorder,
    required this.warningBannerBackground,
    required this.warningBannerForeground,
    required this.warningBannerBorder,
    required this.sampleChipBackground,
    required this.sampleChipForeground,
    required this.gaugeTrack,
    required this.gaugeTargetRange,
    required this.gaugeBoundaryMarker,
    required this.barBackground,
  });

  final ReasonColorPair hungry;
  final ReasonColorPair diaper;
  final ReasonColorPair health;
  final ReasonColorPair sleepyOrComfort;

  final StatusBadgeColors inRange;
  final StatusBadgeColors low;
  final StatusBadgeColors high;
  final StatusBadgeColors unknown;

  final QuickActionColors quickDiaper;
  final QuickActionColors quickFeeding;

  final Color readOnlyCardBorder;
  final Color interactiveCardBorder;

  final Color warningBannerBackground;
  final Color warningBannerForeground;
  final Color warningBannerBorder;
  final Color sampleChipBackground;
  final Color sampleChipForeground;

  final Color gaugeTrack;
  final Color gaugeTargetRange;
  final Color gaugeBoundaryMarker;
  final Color barBackground;

  static const light = BabiLinkPalette(
    hungry: ReasonColorPair(
      background: Color(0xFFFBF0E2),
      accent: Color(0xFF9C4E12),
      onBackground: Color(0xFF59320F),
    ),
    diaper: ReasonColorPair(
      background: Color(0xFFE6F2F8),
      accent: Color(0xFF1E688E),
      onBackground: Color(0xFF123B52),
    ),
    health: ReasonColorPair(
      background: Color(0xFFFCEBEE),
      accent: Color(0xFFA32F47),
      onBackground: Color(0xFF611C2A),
    ),
    sleepyOrComfort: ReasonColorPair(
      background: Color(0xFFEAE1D3),
      accent: Color(0xFF6B5B4B),
      onBackground: Color(0xFF3E352B),
    ),
    inRange: StatusBadgeColors(
      background: Color(0xFFE2F2E8),
      foreground: Color(0xFF1E5B3A),
    ),
    low: StatusBadgeColors(
      background: Color(0xFFE3EFF8),
      foreground: Color(0xFF1B4E73),
    ),
    high: StatusBadgeColors(
      background: Color(0xFFFDE7DF),
      foreground: Color(0xFF8B2F1B),
    ),
    unknown: StatusBadgeColors(
      background: Color(0xFFECEAE6),
      foreground: Color(0xFF59524C),
    ),
    quickDiaper: QuickActionColors(
      background: Color(0xFFD8EDF7),
      foreground: Color(0xFF103A4F),
      border: Color(0xFF5091B0),
    ),
    quickFeeding: QuickActionColors(
      background: Color(0xFFFBE5D0),
      foreground: Color(0xFF572C0E),
      border: Color(0xFFC2753E),
    ),
    readOnlyCardBorder: Color(0xFFE5DFD6),
    interactiveCardBorder: Color(0xFFD2C9BC),
    warningBannerBackground: Color(0xC7FFFFFF),
    warningBannerForeground: Color(0xFF5C3600),
    warningBannerBorder: Color(0x2E221E1B),
    sampleChipBackground: Color(0xFFE8E2D8),
    sampleChipForeground: Color(0xFF4B443E),
    gaugeTrack: Color(0xFFEBE5DC),
    gaugeTargetRange: Color(0xFFC3E2CF),
    gaugeBoundaryMarker: Color(0xFF443E39),
    barBackground: Color(0xFFEBE5DC),
  );

  static const dark = BabiLinkPalette(
    hungry: ReasonColorPair(
      background: Color(0xFF302418),
      accent: Color(0xFFF0AD6E),
      onBackground: Color(0xFFF7DCC0),
    ),
    diaper: ReasonColorPair(
      background: Color(0xFF162934),
      accent: Color(0xFF7CC7EA),
      onBackground: Color(0xFFC8E7F6),
    ),
    health: ReasonColorPair(
      background: Color(0xFF341D22),
      accent: Color(0xFFF295A8),
      onBackground: Color(0xFFF8CDD6),
    ),
    sleepyOrComfort: ReasonColorPair(
      background: Color(0xFF292520),
      accent: Color(0xFFC9B9A6),
      onBackground: Color(0xFFEAE1D5),
    ),
    inRange: StatusBadgeColors(
      background: Color(0xFF1D3025),
      foreground: Color(0xFF9DD4B2),
    ),
    low: StatusBadgeColors(
      background: Color(0xFF1C2C38),
      foreground: Color(0xFF99C9E6),
    ),
    high: StatusBadgeColors(
      background: Color(0xFF3B241E),
      foreground: Color(0xFFF4B09E),
    ),
    unknown: StatusBadgeColors(
      background: Color(0xFF2B2C31),
      foreground: Color(0xFFB9B3AA),
    ),
    quickDiaper: QuickActionColors(
      background: Color(0xFF1E3947),
      foreground: Color(0xFFD6F0FA),
      border: Color(0xFF6BB0D1),
    ),
    quickFeeding: QuickActionColors(
      background: Color(0xFF3E291C),
      foreground: Color(0xFFFCE2CC),
      border: Color(0xFFD48E5B),
    ),
    readOnlyCardBorder: Color(0xFF2B303A),
    interactiveCardBorder: Color(0xFF3D4350),
    warningBannerBackground: Color(0x73111316),
    warningBannerForeground: Color(0xFFF5D59A),
    warningBannerBorder: Color(0x33EFECE7),
    sampleChipBackground: Color(0xFF262930),
    sampleChipForeground: Color(0xFFCCC6BC),
    gaugeTrack: Color(0xFF2A2E36),
    gaugeTargetRange: Color(0xFF2A503B),
    gaugeBoundaryMarker: Color(0xFFD8D3CC),
    barBackground: Color(0xFF2A2E36),
  );

  @override
  BabiLinkPalette copyWith({
    ReasonColorPair? hungry,
    ReasonColorPair? diaper,
    ReasonColorPair? health,
    ReasonColorPair? sleepyOrComfort,
    StatusBadgeColors? inRange,
    StatusBadgeColors? low,
    StatusBadgeColors? high,
    StatusBadgeColors? unknown,
    QuickActionColors? quickDiaper,
    QuickActionColors? quickFeeding,
    Color? readOnlyCardBorder,
    Color? interactiveCardBorder,
    Color? warningBannerBackground,
    Color? warningBannerForeground,
    Color? warningBannerBorder,
    Color? sampleChipBackground,
    Color? sampleChipForeground,
    Color? gaugeTrack,
    Color? gaugeTargetRange,
    Color? gaugeBoundaryMarker,
    Color? barBackground,
  }) {
    return BabiLinkPalette(
      hungry: hungry ?? this.hungry,
      diaper: diaper ?? this.diaper,
      health: health ?? this.health,
      sleepyOrComfort: sleepyOrComfort ?? this.sleepyOrComfort,
      inRange: inRange ?? this.inRange,
      low: low ?? this.low,
      high: high ?? this.high,
      unknown: unknown ?? this.unknown,
      quickDiaper: quickDiaper ?? this.quickDiaper,
      quickFeeding: quickFeeding ?? this.quickFeeding,
      readOnlyCardBorder: readOnlyCardBorder ?? this.readOnlyCardBorder,
      interactiveCardBorder:
          interactiveCardBorder ?? this.interactiveCardBorder,
      warningBannerBackground:
          warningBannerBackground ?? this.warningBannerBackground,
      warningBannerForeground:
          warningBannerForeground ?? this.warningBannerForeground,
      warningBannerBorder: warningBannerBorder ?? this.warningBannerBorder,
      sampleChipBackground: sampleChipBackground ?? this.sampleChipBackground,
      sampleChipForeground: sampleChipForeground ?? this.sampleChipForeground,
      gaugeTrack: gaugeTrack ?? this.gaugeTrack,
      gaugeTargetRange: gaugeTargetRange ?? this.gaugeTargetRange,
      gaugeBoundaryMarker: gaugeBoundaryMarker ?? this.gaugeBoundaryMarker,
      barBackground: barBackground ?? this.barBackground,
    );
  }

  @override
  BabiLinkPalette lerp(ThemeExtension<BabiLinkPalette>? other, double t) {
    if (other is! BabiLinkPalette) {
      return this;
    }
    return BabiLinkPalette(
      hungry: ReasonColorPair.lerp(hungry, other.hungry, t),
      diaper: ReasonColorPair.lerp(diaper, other.diaper, t),
      health: ReasonColorPair.lerp(health, other.health, t),
      sleepyOrComfort:
          ReasonColorPair.lerp(sleepyOrComfort, other.sleepyOrComfort, t),
      inRange: StatusBadgeColors.lerp(inRange, other.inRange, t),
      low: StatusBadgeColors.lerp(low, other.low, t),
      high: StatusBadgeColors.lerp(high, other.high, t),
      unknown: StatusBadgeColors.lerp(unknown, other.unknown, t),
      quickDiaper: QuickActionColors.lerp(quickDiaper, other.quickDiaper, t),
      quickFeeding: QuickActionColors.lerp(quickFeeding, other.quickFeeding, t),
      readOnlyCardBorder:
          Color.lerp(readOnlyCardBorder, other.readOnlyCardBorder, t)!,
      interactiveCardBorder:
          Color.lerp(interactiveCardBorder, other.interactiveCardBorder, t)!,
      warningBannerBackground: Color.lerp(
        warningBannerBackground,
        other.warningBannerBackground,
        t,
      )!,
      warningBannerForeground: Color.lerp(
        warningBannerForeground,
        other.warningBannerForeground,
        t,
      )!,
      warningBannerBorder:
          Color.lerp(warningBannerBorder, other.warningBannerBorder, t)!,
      sampleChipBackground: Color.lerp(
        sampleChipBackground,
        other.sampleChipBackground,
        t,
      )!,
      sampleChipForeground: Color.lerp(
        sampleChipForeground,
        other.sampleChipForeground,
        t,
      )!,
      gaugeTrack: Color.lerp(gaugeTrack, other.gaugeTrack, t)!,
      gaugeTargetRange:
          Color.lerp(gaugeTargetRange, other.gaugeTargetRange, t)!,
      gaugeBoundaryMarker:
          Color.lerp(gaugeBoundaryMarker, other.gaugeBoundaryMarker, t)!,
      barBackground: Color.lerp(barBackground, other.barBackground, t)!,
    );
  }
}

/// BabiLink 用の Material 3 ライト／低輝度ダークテーマファクトリ（v3 Tonal Layering）。
abstract final class AppTheme {
  static ThemeData light({String? fontFamily}) {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF8C473B),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFFBE5D0),
      onPrimaryContainer: Color(0xFF572C0E),
      secondary: Color(0xFF1E688E),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFD8EDF7),
      onSecondaryContainer: Color(0xFF103A4F),
      tertiary: Color(0xFF6B5B4B),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFEAE1D3),
      onTertiaryContainer: Color(0xFF3E352B),
      error: Color(0xFF9C2B2E),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFDE8E8),
      onErrorContainer: Color(0xFF6B171A),
      surface: Color(0xFFF3EFE8),
      onSurface: Color(0xFF221E1B),
      onSurfaceVariant: Color(0xFF59524C),
      outline: Color(0xFF8A8178),
      outlineVariant: Color(0xFFE5DFD6),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFEDE8DF),
      surfaceContainer: Color(0xFFE8E2D8),
      surfaceContainerHigh: Color(0xFFE1DBD0),
      surfaceContainerHighest: Color(0xFFD9D2C6),
      inverseSurface: Color(0xFF2B2724),
      onInverseSurface: Color(0xFFF7F3EE),
      inversePrimary: Color(0xFFF0AD6E),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      palette: BabiLinkPalette.light,
      fontFamily: fontFamily,
    );
  }

  static ThemeData dark({String? fontFamily}) {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFF0AD6E),
      onPrimary: Color(0xFF2E1805),
      primaryContainer: Color(0xFF3E291C),
      onPrimaryContainer: Color(0xFFFCE2CC),
      secondary: Color(0xFF7CC7EA),
      onSecondary: Color(0xFF0A2533),
      secondaryContainer: Color(0xFF1E3947),
      onSecondaryContainer: Color(0xFFD6F0FA),
      tertiary: Color(0xFFC9B9A6),
      onTertiary: Color(0xFF262018),
      tertiaryContainer: Color(0xFF292520),
      onTertiaryContainer: Color(0xFFEAE1D5),
      error: Color(0xFFF5A9A9),
      onError: Color(0xFF3D1011),
      errorContainer: Color(0xFF422122),
      onErrorContainer: Color(0xFFFBD1D1),
      surface: Color(0xFF111316),
      onSurface: Color(0xFFEFECE7),
      onSurfaceVariant: Color(0xFFB9B3AA),
      outline: Color(0xFF7D7871),
      outlineVariant: Color(0xFF2B303A),
      surfaceContainerLowest: Color(0xFF1D2026),
      surfaceContainerLow: Color(0xFF21252C),
      surfaceContainer: Color(0xFF262930),
      surfaceContainerHigh: Color(0xFF2D3139),
      surfaceContainerHighest: Color(0xFF343842),
      inverseSurface: Color(0xFFEAE5DE),
      onInverseSurface: Color(0xFF1E1C1A),
      inversePrimary: Color(0xFF8C473B),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      palette: BabiLinkPalette.dark,
      fontFamily: fontFamily,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required BabiLinkPalette palette,
    String? fontFamily,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: colorScheme.surface,
    );

    return base.copyWith(
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          fontFamily: fontFamily,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.readOnlyCardBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            isDark ? const Color(0xFF2D3038) : const Color(0xFF2B2724),
        contentTextStyle: base.textTheme.bodyMedium?.copyWith(
          color: isDark ? const Color(0xFFF1EDE7) : const Color(0xFFF7F3EE),
          fontFamily: fontFamily,
        ),
        actionTextColor:
            isDark ? const Color(0xFFF0AD6E) : const Color(0xFFF7C99E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: base.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontFamily: fontFamily,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(color: colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: base.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            fontFamily: fontFamily,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: base.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            fontFamily: fontFamily,
          ),
        ),
      ),
    );
  }
}

extension BabiLinkThemeContext on BuildContext {
  BabiLinkPalette get babiPalette =>
      Theme.of(this).extension<BabiLinkPalette>() ?? BabiLinkPalette.light;
}
