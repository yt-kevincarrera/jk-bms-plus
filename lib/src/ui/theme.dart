import 'package:flutter/material.dart';

/// A palette is owned by the theme, never global mutable state.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.scheme,
    required this.textFaint,
    required this.cold,
    required this.empty,
  });
  final ColorScheme scheme;
  final Color textFaint;
  final Color cold;

  /// The unfilled part of an energy bar.
  final Color empty;
  Color get ink => scheme.surfaceContainerLowest;
  Color get surface => scheme.surface;
  Color get surfaceRaised => scheme.surfaceContainer;
  Color get surfaceHigh => scheme.surfaceContainerHigh;
  Color get hairline => scheme.outlineVariant;

  /// The brand accent. It has three jobs and no others: energy available,
  /// the one primary action on a screen, and where you are (the selected tab,
  /// the recording dot). It never marks a state.
  Color get volt => scheme.primary;
  Color get onVolt => scheme.onPrimary;

  /// A normal state is not coloured: it reads in ink. Colour is earned by
  /// something worth looking at, so "good" and plain data share the text
  /// colour, and only watch, bad and cold carry a hue.
  Color get good => scheme.onSurface;
  Color get goodDim => scheme.surfaceContainerHigh;
  Color get cool => scheme.onSurface;
  Color get watch => scheme.tertiary;
  Color get bad => scheme.error;
  Color get textPrimary => scheme.onSurface;
  Color get textSecondary => scheme.onSurfaceVariant;
  @override
  AppPalette copyWith({
    ColorScheme? scheme,
    Color? textFaint,
    Color? cold,
    Color? empty,
  }) => AppPalette(
    scheme: scheme ?? this.scheme,
    textFaint: textFaint ?? this.textFaint,
    cold: cold ?? this.cold,
    empty: empty ?? this.empty,
  );
  @override
  AppPalette lerp(covariant AppPalette? other, double t) => other == null
      ? this
      : AppPalette(
          scheme: ColorScheme.lerp(scheme, other.scheme, t),
          textFaint: Color.lerp(textFaint, other.textFaint, t)!,
          cold: Color.lerp(cold, other.cold, t)!,
          empty: Color.lerp(empty, other.empty, t)!,
        );
}

extension AppThemeContext on BuildContext {
  AppPalette get colors =>
      Theme.of(this).extension<AppPalette>() ??
      AppTheme.palette(Theme.of(this).brightness);
}

/// Vatio: neutral graphite, ink for everything normal, one volt accent.
abstract final class AppTheme {
  // Stable defaults for pure classification functions and const arguments.
  // Widgets resolve them against their own BuildContext.
  static const ink = Color(0xFF111112);
  static const surface = Color(0xFF111112);
  static const surfaceRaised = Color(0xFF1A1A1C);
  static const surfaceHigh = Color(0xFF242427);
  static const hairline = Color(0xFF2C2C2F);
  static const volt = Color(0xFFD4F53C);
  static const textPrimary = Color(0xFFF2F2EF);
  static const good = textPrimary;
  static const goodDim = surfaceHigh;
  static const cool = textPrimary;
  static const watch = Color(0xFFF2B440);
  static const bad = Color(0xFFFF6B5E);
  static const cold = Color(0xFF8CC2FF);
  static const textSecondary = Color(0xFFA3A39E);
  static const textFaint = Color(0xFF8C8C87);
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static AppPalette palette(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = dark
        ? const ColorScheme.dark(
            primary: volt,
            onPrimary: Color(0xFF121400),
            primaryContainer: surfaceHigh,
            onPrimaryContainer: textPrimary,
            secondary: textPrimary,
            onSecondary: ink,
            secondaryContainer: surfaceHigh,
            onSecondaryContainer: textPrimary,
            tertiary: watch,
            onTertiary: ink,
            tertiaryContainer: Color(0xFF3A2E14),
            onTertiaryContainer: watch,
            error: bad,
            onError: ink,
            surface: surface,
            onSurface: textPrimary,
            onSurfaceVariant: textSecondary,
            surfaceContainerLowest: ink,
            surfaceContainerLow: Color(0xFF151517),
            surfaceContainer: surfaceRaised,
            surfaceContainerHigh: surfaceHigh,
            surfaceContainerHighest: Color(0xFF2A2A2D),
            outline: Color(0xFF5A5A56),
            outlineVariant: hairline,
          )
        : const ColorScheme.light(
            // In light mode the accent gives way to ink: lime on paper
            // cannot be read.
            primary: Color(0xFF141414),
            onPrimary: Color(0xFFF3F3EF),
            primaryContainer: Color(0xFFE6E6E1),
            onPrimaryContainer: Color(0xFF141414),
            secondary: Color(0xFF141414),
            onSecondary: Color(0xFFF3F3EF),
            secondaryContainer: Color(0xFFE6E6E1),
            onSecondaryContainer: Color(0xFF141414),
            tertiary: Color(0xFF8A5200),
            onTertiary: Colors.white,
            tertiaryContainer: Color(0xFFFCEBD0),
            onTertiaryContainer: Color(0xFF6B3F00),
            error: Color(0xFFB3302A),
            onError: Colors.white,
            surface: Color(0xFFF3F3EF),
            onSurface: Color(0xFF141414),
            onSurfaceVariant: Color(0xFF5D5D58),
            surfaceContainerLowest: Color(0xFFF3F3EF),
            surfaceContainerLow: Color(0xFFF7F7F4),
            surfaceContainer: Colors.white,
            surfaceContainerHigh: Color(0xFFE6E6E1),
            surfaceContainerHighest: Color(0xFFDCDCD6),
            outline: Color(0xFF8A8A84),
            outlineVariant: Color(0xFFDCDCD6),
          );
    return AppPalette(
      scheme: scheme,
      textFaint: dark ? textFaint : const Color(0xFF63635E),
      cold: dark ? cold : const Color(0xFF2F64B0),
      empty: dark ? const Color(0xFF2A2A2D) : const Color(0xFFDCDCD6),
    );
  }

  static Color resolve(BuildContext context, Color color) {
    final p = context.colors;
    if (color == volt) return p.volt;
    if (color == good) return p.good;
    if (color == goodDim) return p.goodDim;
    if (color == cool) return p.cool;
    if (color == watch) return p.watch;
    if (color == bad) return p.bad;
    if (color == cold) return p.cold;
    if (color == textPrimary) return p.textPrimary;
    if (color == textSecondary) return p.textSecondary;
    if (color == textFaint) return p.textFaint;
    return color;
  }

  static ThemeData build({Brightness brightness = Brightness.dark}) {
    final p = palette(brightness);
    final base = ThemeData(
      colorScheme: p.scheme,
      useMaterial3: true,
      fontFamily: 'Barlow',
    );
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    );
    return base.copyWith(
      extensions: [p],
      scaffoldBackgroundColor: p.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Barlow',
          color: p.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        // Hierarchy comes from size and space, not from boxes.
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.textSecondary,
        showDragHandle: true,
      ),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: p.textSecondary,
        collapsedIconColor: p.textSecondary,
        textColor: p.textPrimary,
        collapsedTextColor: p.textPrimary,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        // Where you are is one of volt's jobs: a short bar over the icon.
        // The bar is painted by the shape; the fill stays clear so the
        // shape's outer path can be the whole pill the ripple clips to.
        indicatorColor: Colors.transparent,
        indicatorShape: TopBarIndicator(color: p.volt),
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Barlow',
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? p.textPrimary
                : p.textFaint,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? p.textPrimary
                : p.textFaint,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: shape,
          textStyle: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(color: p.hairline),
          foregroundColor: p.textPrimary,
          shape: shape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      // Primary is volt, and Material paints primary into every control it
      // is not told otherwise about. On, chosen and focused are states, so
      // they are ink; volt keeps its three jobs.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.textPrimary),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? null
              : s.contains(WidgetState.selected)
              ? p.surface
              : p.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? null
              : s.contains(WidgetState.selected)
              ? p.textPrimary
              : p.surfaceHigh,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.transparent
              : p.textFaint,
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? null
              : s.contains(WidgetState.selected)
              ? p.textPrimary
              : p.textSecondary,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) &&
                  !s.contains(WidgetState.disabled)
              ? p.textPrimary
              : null,
        ),
        checkColor: WidgetStatePropertyAll(p.surface),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.textPrimary,
        inactiveTrackColor: p.surfaceHigh,
        thumbColor: p.textPrimary,
        overlayColor: p.textPrimary.withValues(alpha: 0.12),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.textSecondary,
        linearTrackColor: p.surfaceHigh,
      ),
      datePickerTheme: DatePickerThemeData(
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.textPrimary : null,
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? p.surface
              : s.contains(WidgetState.disabled)
              ? p.textFaint
              : p.textPrimary,
        ),
        todayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.textPrimary : null,
        ),
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.surface : p.textPrimary,
        ),
        todayBorder: BorderSide(color: p.textPrimary),
        yearBackgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.textPrimary : null,
        ),
        yearForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.surface : p.textPrimary,
        ),
        rangeSelectionBackgroundColor: p.surfaceHigh,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.textPrimary,
        selectionColor: p.textPrimary.withValues(alpha: 0.25),
        selectionHandleColor: p.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceRaised,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: p.textPrimary, width: 1.5),
        ),
        floatingLabelStyle: TextStyle(color: p.textPrimary),
      ),
      chipTheme: base.chipTheme.copyWith(
        showCheckmark: false,
        iconTheme: IconThemeData(color: p.textSecondary, size: 18),
        side: BorderSide(color: p.hairline),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        textColor: p.textPrimary,
        selectedColor: p.textPrimary,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: p.textPrimary,
        displayColor: p.textPrimary,
      ),
    );
  }

  static TextStyle caption(BuildContext context) => TextStyle(
    fontFamily: 'Barlow',
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.25,
    color: context.colors.textSecondary,
  );

  /// Instrument face only for measurements. Null colour inherits the theme.
  static TextStyle readout(double size, {Color? color}) => TextStyle(
    fontFamily: 'BarlowCondensed',
    fontSize: size,
    height: 1.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: color,
    fontFeatures: tabular,
  );
}

/// The selected tab's marker: a 22 x 3 bar along the top of the indicator
/// area, instead of Material's pill behind the icon.
class TopBarIndicator extends ShapeBorder {
  const TopBarIndicator({
    this.color = Colors.transparent,
    this.width = 22,
    this.height = 3,
  });

  /// The bar's own colour. Painted here rather than by the decoration's
  /// fill, because NavigationBar also clips its press ripple to this shape's
  /// outer path, and a 22 x 3 clip left the tap with no visible answer.
  final Color color;
  final double width;
  final double height;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  Rect _bar(Rect rect) =>
      Rect.fromLTWH(rect.center.dx - width / 2, rect.top - 6, width, height);

  /// The whole indicator pill: what the press ripple is clipped to.
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()
    ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(_bar(rect), Radius.circular(height / 2)),
      Paint()..color = color,
    );
  }

  @override
  ShapeBorder scale(double t) =>
      TopBarIndicator(color: color, width: width * t, height: height * t);

  @override
  bool operator ==(Object other) =>
      other is TopBarIndicator &&
      other.color == color &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(color, width, height);
}
