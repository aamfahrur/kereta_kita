import 'package:flutter/material.dart';

/// Colours Material has no role for. The look borrows from station signs:
/// green enamel, white lettering and signal yellow for "this is yours".
class RailColors extends ThemeExtension<RailColors> {
  const RailColors({
    required this.sign,
    required this.onSign,
    required this.signMuted,
    required this.signal,
    required this.onSignal,
    required this.muted,
    required this.line,
    required this.seatFree,
    required this.seatTaken,
    required this.glass,
    required this.sky,
    required this.horizon,
    required this.hillFar,
    required this.hillNear,
  });

  final Color sign;
  final Color onSign;
  final Color signMuted;
  final Color signal;
  final Color onSignal;
  final Color muted;
  final Color line;
  final Color seatFree;
  final Color seatTaken;
  final Color glass;
  final Color sky;
  final Color horizon;
  final Color hillFar;
  final Color hillNear;

  static const light = RailColors(
    sign: Color(0xFF0B5D4E),
    onSign: Color(0xFFFFFFFF),
    signMuted: Color(0xFFB9DDD2),
    signal: Color(0xFFF7B718),
    onSignal: Color(0xFF10261F),
    muted: Color(0xFF4C6159),
    line: Color(0xFFC3D1CA),
    seatFree: Color(0xFF2F8F7A),
    seatTaken: Color(0xFFD5DDD9),
    glass: Color(0xFF9CC9D6),
    sky: Color(0xFFBFE0DC),
    horizon: Color(0xFFFBE7AE),
    hillFar: Color(0xFF7DB5A2),
    hillNear: Color(0xFF3E8A74),
  );

  static const dark = RailColors(
    sign: Color(0xFF11493D),
    onSign: Color(0xFFF3FAF7),
    signMuted: Color(0xFFA6CFC2),
    signal: Color(0xFFFFC53D),
    onSignal: Color(0xFF10261F),
    muted: Color(0xFF9FB6AC),
    line: Color(0xFF2C4239),
    seatFree: Color(0xFF4FA892),
    seatTaken: Color(0xFF263832),
    glass: Color(0xFF3A6673),
    sky: Color(0xFF0C1E2B),
    horizon: Color(0xFF3B4A4A),
    hillFar: Color(0xFF1D4138),
    hillNear: Color(0xFF143029),
  );

  @override
  RailColors copyWith() => this;

  @override
  RailColors lerp(RailColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return RailColors(
      sign: mix(sign, other.sign),
      onSign: mix(onSign, other.onSign),
      signMuted: mix(signMuted, other.signMuted),
      signal: mix(signal, other.signal),
      onSignal: mix(onSignal, other.onSignal),
      muted: mix(muted, other.muted),
      line: mix(line, other.line),
      seatFree: mix(seatFree, other.seatFree),
      seatTaken: mix(seatTaken, other.seatTaken),
      glass: mix(glass, other.glass),
      sky: mix(sky, other.sky),
      horizon: mix(horizon, other.horizon),
      hillFar: mix(hillFar, other.hillFar),
      hillNear: mix(hillNear, other.hillNear),
    );
  }
}

extension RailContext on BuildContext {
  RailColors get rail => Theme.of(this).extension<RailColors>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;

  /// Whether the system asks for less motion.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}

/// Condensed lettering for names, times and codes, as on a departure board.
TextStyle board(double size, {Color? color, FontWeight? weight}) => TextStyle(
  fontFamily: 'RobotoCondensed',
  fontWeight: weight ?? FontWeight.w700,
  fontSize: size,
  height: 1.1,
  color: color,
  fontFeatures: const [FontFeature.tabularFigures()],
);

ThemeData railTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final rail = dark ? RailColors.dark : RailColors.light;
  final scheme = dark
      ? const ColorScheme.dark(
          primary: Color(0xFF7FD6BD),
          onPrimary: Color(0xFF06231C),
          secondary: Color(0xFFFFC53D),
          onSecondary: Color(0xFF10261F),
          surface: Color(0xFF13231E),
          onSurface: Color(0xFFE4EFEA),
          surfaceContainerLowest: Color(0xFF0B1613),
          surfaceContainerHighest: Color(0xFF1E332C),
          error: Color(0xFFFFB4A9),
          onError: Color(0xFF4A0A05),
        )
      : const ColorScheme.light(
          primary: Color(0xFF0B5D4E),
          onPrimary: Color(0xFFFFFFFF),
          secondary: Color(0xFFF7B718),
          onSecondary: Color(0xFF10261F),
          surface: Color(0xFFFCFEFD),
          onSurface: Color(0xFF10261F),
          surfaceContainerLowest: Color(0xFFE8EFEB),
          surfaceContainerHighest: Color(0xFFDCE7E1),
          error: Color(0xFFB3261E),
          onError: Color(0xFFFFFFFF),
        );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: scheme.surfaceContainerLowest,
    extensions: [rail],
  );
  final text = base.textTheme;
  const corner = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(8)),
    borderSide: BorderSide(color: color, width: width),
  );
  return base.copyWith(
    textTheme: text.copyWith(
      headlineSmall: board(26, color: scheme.onSurface),
      titleLarge: board(21, color: scheme.onSurface),
      titleMedium: board(18, color: scheme.onSurface),
      bodySmall: text.bodySmall!.copyWith(color: rail.muted, fontSize: 13),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surfaceContainerLowest,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      titleTextStyle: board(21, color: scheme.onSurface),
    ),
    dividerTheme: DividerThemeData(color: rail.line, space: 1, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: rail.signal,
        foregroundColor: rail.onSignal,
        disabledBackgroundColor: scheme.surfaceContainerHighest,
        disabledForegroundColor: rail.muted,
        minimumSize: const Size(64, 52),
        shape: corner,
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        side: BorderSide(color: rail.line, width: 1.5),
        minimumSize: const Size(64, 48),
        shape: corner,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(48, 48),
        shape: corner,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surface,
      border: border(rail.line, 1.5),
      enabledBorder: border(rail.line, 1.5),
      focusedBorder: border(scheme.primary, 2),
      errorMaxLines: 3,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: rail.line,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      shape: corner,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: rail.line,
      thumbColor: rail.signal,
    ),
  );
}
