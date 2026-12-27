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

/// 状態バッジ用の配色ペア（背景・高コントラスト前景）。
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

/// BabiLink 固有の意味的カラー拡張。ライト／低輝度ダーク両方で
/// WCAG AA（4.5:1 以上）のコントラスト比を確保する。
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
    required this.warningBannerBackground,
    required this.warningBannerForeground,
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

  final Color warningBannerBackground;
  final Color warningBannerForeground;
  final Color sampleChipBackground;
  final Color sampleChipForeground;

  final Color gaugeTrack;
  final Color gaugeTargetRange;
  final Color gaugeBoundaryMarker;
  final Color barBackground;

  static const light = BabiLinkPalette(
    hungry: ReasonColorPair(
      background: Color(0xFFFCEADB),
      accent: Color(0xFF914815),
      onBackground: Color(0xFF5C2B08),
    ),
    diaper: ReasonColorPair(
      background: Color(0xFFE1F0F6),
      accent: Color(0xFF185E7A),
      onBackground: Color(0xFF0E3D50),
    ),
    health: ReasonColorPair(
      background: Color(0xFFFCE4E7),
      accent: Color(0xFF942B3E),
      onBackground: Color(0xFF611826),
    ),
    sleepyOrComfort: ReasonColorPair(
      background: Color(0xFFECE7F8),
      accent: Color(0xFF523B8C),
      onBackground: Color(0xFF33215E),
    ),
    inRange: StatusBadgeColors(
      background: Color(0xFFE2F2E8),
      foreground: Color(0xFF1E5C38),
    ),
    low: StatusBadgeColors(
      background: Color(0xFFE3EFF8),
      foreground: Color(0xFF184F78),
    ),
    high: StatusBadgeColors(
      background: Color(0xFFFDE7DF),
      foreground: Color(0xFF8A2C17),
    ),
    unknown: StatusBadgeColors(
      background: Color(0xFFECEAE6),
      foreground: Color(0xFF4E4844),
    ),
    warningBannerBackground: Color(0xFFFFF3DC),
    warningBannerForeground: Color(0xFF6B4200),
    sampleChipBackground: Color(0xFFEDE8F5),
    sampleChipForeground: Color(0xFF473373),
    gaugeTrack: Color(0xFFE9E3DC),
    gaugeTargetRange: Color(0xFFC5E3D0),
    gaugeBoundaryMarker: Color(0xFF3F3A36),
    barBackground: Color(0xFFF1ECE6),
  );

  static const dark = BabiLinkPalette(
    hungry: ReasonColorPair(
      background: Color(0xFF35281E),
      accent: Color(0xFFEBB88F),
      onBackground: Color(0xFFF5D8BF),
    ),
    diaper: ReasonColorPair(
      background: Color(0xFF1C2C33),
      accent: Color(0xFF99CFE3),
      onBackground: Color(0xFFCAE8F4),
    ),
    health: ReasonColorPair(
      background: Color(0xFF362126),
      accent: Color(0xFFEEABB6),
      onBackground: Color(0xFFF7CFD6),
    ),
    sleepyOrComfort: ReasonColorPair(
      background: Color(0xFF282336),
      accent: Color(0xFFC6B7EB),
      onBackground: Color(0xFFE1D8F7),
    ),
    inRange: StatusBadgeColors(
      background: Color(0xFF1D3025),
      foreground: Color(0xFF9FD6B3),
    ),
    low: StatusBadgeColors(
      background: Color(0xFF1C2C38),
      foreground: Color(0xFF9ECBE8),
    ),
    high: StatusBadgeColors(
      background: Color(0xFF3B241E),
      foreground: Color(0xFFF5B4A3),
    ),
    unknown: StatusBadgeColors(
      background: Color(0xFF2B2C31),
      foreground: Color(0xFFCDC8C0),
    ),
    warningBannerBackground: Color(0xFF382D18),
    warningBannerForeground: Color(0xFFF5D59A),
    sampleChipBackground: Color(0xFF2E2740),
    sampleChipForeground: Color(0xFFD8CAF5),
    gaugeTrack: Color(0xFF2C2F37),
    gaugeTargetRange: Color(0xFF2C543E),
    gaugeBoundaryMarker: Color(0xFFDED9D2),
    barBackground: Color(0xFF292C34),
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
    Color? warningBannerBackground,
    Color? warningBannerForeground,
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
      warningBannerBackground:
          warningBannerBackground ?? this.warningBannerBackground,
      warningBannerForeground:
          warningBannerForeground ?? this.warningBannerForeground,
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

/// BabiLink 用の Material 3 ライト／低輝度ダークテーマファクトリ。
abstract final class AppTheme {
  static ThemeData light({String? fontFamily}) {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF8C473B),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFFBE7E2),
      onPrimaryContainer: Color(0xFF5E2820),
      secondary: Color(0xFF1F637A),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFDFF0F6),
      onSecondaryContainer: Color(0xFF103E4E),
      tertiary: Color(0xFF523B8C),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFECE7F8),
      onTertiaryContainer: Color(0xFF33215E),
      error: Color(0xFF9C2B2E),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFDE8E8),
      onErrorContainer: Color(0xFF6B171A),
      surface: Color(0xFFFAF6F1),
      onSurface: Color(0xFF231F1E),
      onSurfaceVariant: Color(0xFF524B47),
      outline: Color(0xFF847B74),
      outlineVariant: Color(0xFFDED6CC),
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: Color(0xFFF4EFE8),
      surfaceContainer: Color(0xFFEEE8E0),
      surfaceContainerHigh: Color(0xFFE7E0D7),
      surfaceContainerHighest: Color(0xFFE0D8CE),
      inverseSurface: Color(0xFF2E2927),
      onInverseSurface: Color(0xFFF7F3EE),
      inversePrimary: Color(0xFFF5B7A9),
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
      primary: Color(0xFFE6A89B),
      onPrimary: Color(0xFF2C120E),
      primaryContainer: Color(0xFF3D2623),
      onPrimaryContainer: Color(0xFFF6D2CA),
      secondary: Color(0xFF99CFE3),
      onSecondary: Color(0xFF0E2630),
      secondaryContainer: Color(0xFF1D323B),
      onSecondaryContainer: Color(0xFFCAE8F4),
      tertiary: Color(0xFFC6B7EB),
      onTertiary: Color(0xFF22163D),
      tertiaryContainer: Color(0xFF2D273E),
      onTertiaryContainer: Color(0xFFE1D8F7),
      error: Color(0xFFF5A9A9),
      onError: Color(0xFF3D1011),
      errorContainer: Color(0xFF422122),
      onErrorContainer: Color(0xFFFBD1D1),
      surface: Color(0xFF141518),
      onSurface: Color(0xFFEDE9E3),
      onSurfaceVariant: Color(0xFFC4BEB5),
      outline: Color(0xFF8C8780),
      outlineVariant: Color(0xFF373A42),
      surfaceContainerLowest: Color(0xFF1D1F24),
      surfaceContainerLow: Color(0xFF22252B),
      surfaceContainer: Color(0xFF262A31),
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
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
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
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            isDark ? const Color(0xFF2D3038) : const Color(0xFF2E2927),
        contentTextStyle: base.textTheme.bodyMedium?.copyWith(
          color: isDark ? const Color(0xFFF1EDE7) : const Color(0xFFF7F3EE),
          fontFamily: fontFamily,
        ),
        actionTextColor:
            isDark ? const Color(0xFFF2B6A8) : const Color(0xFFF5B7A9),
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
