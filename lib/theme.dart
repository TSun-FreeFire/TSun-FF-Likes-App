import 'dart:ui';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import 'api.dart';

// =====================================================================
// TSun design system v2 — "Pastel Glass" / "Mono" (Material 3 Expressive)
// Tokens drive both brand modes; every component below reads them.
// =====================================================================

class TsunTokens extends ThemeExtension<TsunTokens> {
  final bool mono;
  final double cardRadius;
  final Color cardColor;
  final Color borderColor;
  final double borderWidth;
  final List<BoxShadow> cardShadow;
  final Gradient accentGradient;
  final Color accentSoft; // tinted icon-chip background
  final Color mutedText;
  final Color faintText;
  const TsunTokens({
    required this.mono,
    required this.cardRadius,
    required this.cardColor,
    required this.borderColor,
    required this.borderWidth,
    required this.cardShadow,
    required this.accentGradient,
    required this.accentSoft,
    required this.mutedText,
    required this.faintText,
  });
  @override
  TsunTokens copyWith() => this;
  @override
  TsunTokens lerp(TsunTokens? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension TsunX on BuildContext {
  TsunTokens get tokens => Theme.of(this).extension<TsunTokens>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
  bool get isMono => tokens.mono;
}

const _font = 'PlusJakartaSans';

TextTheme _typeScale(Color ink, Color muted) {
  TextStyle s(double size, FontWeight w, {Color? c, double h = 1.15, double ls = 0}) =>
      TextStyle(fontFamily: _font, fontSize: size, fontWeight: w,
          color: c ?? ink, height: h, letterSpacing: ls);
  return TextTheme(
    displayLarge: s(44, FontWeight.w800, ls: -1.2),
    displayMedium: s(36, FontWeight.w800, ls: -1.0),
    displaySmall: s(30, FontWeight.w800, ls: -0.8),
    headlineMedium: s(24, FontWeight.w800, ls: -0.5),
    headlineSmall: s(21, FontWeight.w800, ls: -0.4),
    titleLarge: s(18, FontWeight.w700, ls: -0.2),
    titleMedium: s(16, FontWeight.w700),
    titleSmall: s(14, FontWeight.w700),
    bodyLarge: s(15.5, FontWeight.w500, h: 1.4),
    bodyMedium: s(14, FontWeight.w500, h: 1.4),
    bodySmall: s(12.5, FontWeight.w500, c: muted, h: 1.35),
    labelLarge: s(14, FontWeight.w700),
    labelMedium: s(12.5, FontWeight.w700),
    labelSmall: s(11, FontWeight.w700, c: muted, ls: 0.4),
  );
}

InputDecorationTheme _inputTheme({required Color fill, required Color border,
    required Color focus, required double radius}) {
  OutlineInputBorder b(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: c, width: w));
  return InputDecorationTheme(
    filled: true,
    fillColor: fill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: b(border, 1.2),
    enabledBorder: b(border, 1.2),
    focusedBorder: b(focus, 1.8),
    errorBorder: b(const Color(0xFFE5484D), 1.4),
    focusedErrorBorder: b(const Color(0xFFE5484D), 1.8),
    labelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w600, fontSize: 14),
    floatingLabelStyle: TextStyle(fontFamily: _font, fontWeight: FontWeight.w700,
        fontSize: 13, color: focus),
    hintStyle: TextStyle(fontFamily: _font, fontWeight: FontWeight.w500,
        color: focus.withOpacity(0.45)),
  );
}

PageTransitionsTheme get _transitions => const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    });

ThemeData pastelTheme() {
  const ink = Color(0xFF2B1B24);
  const muted = Color(0xFF8A6B7A);
  const primary = Color(0xFFD6336C);
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFFF2A7BB),
    brightness: Brightness.light,
  ).copyWith(
    surface: const Color(0xFFFFFBFC),
    primary: primary,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFFFD9E6),
    secondary: const Color(0xFF7C5CD6),
    error: const Color(0xFFE5484D),
  );
  const tokens = TsunTokens(
    mono: false,
    cardRadius: 26,
    cardColor: Color(0xCCFFFFFF),
    borderColor: Color(0xFFFFFFFF),
    borderWidth: 1.2,
    cardShadow: [
      BoxShadow(color: Color(0x14D6336C), blurRadius: 24, offset: Offset(0, 10)),
      BoxShadow(color: Color(0x0A7C5CD6), blurRadius: 8, offset: Offset(0, 2)),
    ],
    accentGradient: LinearGradient(
      colors: [Color(0xFFFF6B9D), Color(0xFFD6336C), Color(0xFF8E44EC)],
      begin: Alignment.topLeft, end: Alignment.bottomRight),
    accentSoft: Color(0xFFFFE3EE),
    mutedText: muted,
    faintText: Color(0xFFB99CA9),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFFDF3F6),
    fontFamily: _font,
    textTheme: _typeScale(ink, muted),
    extensions: const [tokens],
    pageTransitionsTheme: _transitions,
    cardTheme: CardThemeData(
      elevation: 0,
      color: tokens.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark),
      titleTextStyle: TextStyle(fontFamily: _font, color: ink,
          fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4),
    ),
    inputDecorationTheme: _inputTheme(
        fill: const Color(0xB3FFFFFF), border: const Color(0xFFF3C3D4),
        focus: primary, radius: 18),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: const BorderSide(color: Color(0xFFF3C3D4)),
      backgroundColor: const Color(0xB3FFFFFF),
      selectedColor: primary,
      labelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700, fontSize: 13),
      secondaryLabelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700,
          fontSize: 13, color: Colors.white),
      checkmarkColor: Colors.white,
      showCheckmark: false,
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(0, 54),
      textStyle: const TextStyle(fontFamily: _font, fontSize: 15.5, fontWeight: FontWeight.w800),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 50),
      side: const BorderSide(color: Color(0xFFF3C3D4), width: 1.2),
      textStyle: const TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    )),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      textStyle: const TextStyle(fontFamily: _font, fontSize: 13.5, fontWeight: FontWeight.w700),
    )),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Colors.white : const Color(0xFFC9A7B5)),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? primary : const Color(0xFFF0D7E0)),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFFF3DCE5), thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF2B1B24),
      contentTextStyle: const TextStyle(fontFamily: _font, color: Colors.white,
          fontWeight: FontWeight.w600, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFFFFFBFC),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      dragHandleColor: Color(0xFFEBC6D4),
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFFFFFBFC),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: const TextStyle(fontFamily: _font, color: ink,
          fontSize: 19, fontWeight: FontWeight.w800),
      contentTextStyle: const TextStyle(fontFamily: _font, color: ink,
          fontSize: 14.5, fontWeight: FontWeight.w500, height: 1.4),
    ),
  );
}

ThemeData monoTheme() {
  const ink = Color(0xFF1C1C1C);
  const muted = Color(0xFF5A5A5A);
  const paper = Color(0xFFFDFCF8);
  final scheme = ColorScheme.fromSeed(
    seedColor: ink,
    brightness: Brightness.light,
  ).copyWith(
    surface: paper,
    primary: ink,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFEAEAEA),
    secondary: ink,
    error: ink,
  );
  const tokens = TsunTokens(
    mono: true,
    cardRadius: 6,
    cardColor: Colors.white,
    borderColor: ink,
    borderWidth: 1.5,
    cardShadow: [BoxShadow(color: ink, blurRadius: 0, offset: Offset(3, 3))],
    accentGradient: LinearGradient(colors: [ink, ink]),
    accentSoft: Color(0xFFEEEEEE),
    mutedText: muted,
    faintText: Color(0xFF9A9A9A),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    fontFamily: _font,
    textTheme: _typeScale(ink, muted),
    extensions: const [tokens],
    pageTransitionsTheme: _transitions,
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: ink, width: 1.5),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark),
      titleTextStyle: TextStyle(fontFamily: _font, color: ink,
          fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3),
    ),
    inputDecorationTheme: _inputTheme(
        fill: Colors.white, border: ink, focus: ink, radius: 6),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: ink, width: 1.2),
      backgroundColor: Colors.white,
      selectedColor: ink,
      labelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700, fontSize: 13),
      secondaryLabelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700,
          fontSize: 13, color: Colors.white),
      checkmarkColor: Colors.white,
      showCheckmark: false,
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(0, 54),
      textStyle: const TextStyle(fontFamily: _font, fontSize: 15.5, fontWeight: FontWeight.w800),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 50),
      side: const BorderSide(color: ink, width: 1.5),
      textStyle: const TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    )),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      textStyle: const TextStyle(fontFamily: _font, fontSize: 13.5, fontWeight: FontWeight.w700),
    )),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Colors.white : ink),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? ink : Colors.white),
      trackOutlineColor: WidgetStateProperty.all(ink),
    ),
    dividerTheme: const DividerThemeData(color: ink, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      contentTextStyle: const TextStyle(fontFamily: _font, color: Colors.white,
          fontWeight: FontWeight.w600, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          side: BorderSide(color: ink, width: 1.5),
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      dragHandleColor: ink,
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: ink, width: 1.5)),
      titleTextStyle: const TextStyle(fontFamily: _font, color: ink,
          fontSize: 19, fontWeight: FontWeight.w800),
      contentTextStyle: const TextStyle(fontFamily: _font, color: ink,
          fontSize: 14.5, fontWeight: FontWeight.w500, height: 1.4),
    ),
  );
}

// =====================================================================
// Components
// =====================================================================

/// Page background: pastel mesh gradient / mono paper.
class MeshBackground extends StatelessWidget {
  final Widget child;
  const MeshBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    if (context.isMono) {
      return ColoredBox(color: context.scheme.surface, child: child);
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFDEDF2), Color(0xFFF6EFFE), Color(0xFFE9F4FF)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: Stack(children: [
        Positioned(top: -90, right: -60, child: _blob(const Color(0xFFFFB3CD), 240)),
        Positioned(top: 190, left: -110, child: _blob(const Color(0xFFCDBCF7), 220)),
        Positioned(bottom: -100, right: -40, child: _blob(const Color(0xFFAEDCFF), 230)),
        Positioned.fill(child: child),
      ]),
    );
  }

  Widget _blob(Color c, double size) => ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
        child: Container(width: size, height: size,
            decoration: BoxDecoration(color: c.withOpacity(0.55), shape: BoxShape.circle)),
      );
}

/// The one card used everywhere. Glass in pastel, hard-ink in mono.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  const GlassCard({super.key, required this.child,
    this.padding = const EdgeInsets.all(18), this.onTap, this.gradient});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? t.cardColor : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(t.cardRadius),
        border: Border.all(color: t.borderColor, width: t.borderWidth),
        boxShadow: t.cardShadow,
      ),
      child: child,
    );
    if (onTap == null) return box;
    return PressScale(onTap: onTap!, child: box);
  }
}

/// Press feedback: subtle scale + haptic.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool haptic;
  const PressScale({super.key, required this.child, required this.onTap,
    this.haptic = true});
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          if (widget.haptic) HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? 0.965 : 1,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Staggered fade/slide entrance.
class FadeIn extends StatefulWidget {
  final Widget child;
  final int index;
  const FadeIn({super.key, required this.child, this.index = 0});
  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 45 * widget.index.clamp(0, 10)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final v = Curves.easeOutCubic.transform(_c.value);
          return Opacity(opacity: v,
              child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child));
        },
        child: widget.child,
      );
}

/// Animated integer counter (formats with fmtNum).
class CountUp extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final Duration duration;
  const CountUp(this.value, {super.key, this.style,
    this.duration = const Duration(milliseconds: 750)});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text(fmtNum(v.round()), style: style,
            maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Row(children: [
          Text(title, style: context.tt.titleLarge),
          const Spacer(),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ]),
      );
}

class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const IconBadge(this.icon, {super.key, this.color, this.size = 42});
  @override
  Widget build(BuildContext context) {
    final c = color ?? context.scheme.primary;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: context.isMono ? context.tokens.accentSoft : c.withOpacity(0.13),
        borderRadius: BorderRadius.circular(context.isMono ? 4 : size * 0.34),
        border: context.isMono
            ? Border.all(color: context.scheme.primary, width: 1.2) : null,
      ),
      child: Icon(icon, size: size * 0.52,
          color: context.isMono ? context.scheme.primary : c),
    );
  }
}

/// Bento stat tile with animated count-up.
class BentoTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color? tint;
  final String? sub;
  final TextStyle? valueStyle;
  const BentoTile({super.key, required this.label, required this.value,
    required this.icon, this.tint, this.sub, this.valueStyle});
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            IconBadge(icon, color: tint, size: 36),
            const Spacer(),
            if (sub != null)
              Flexible(child: Text(sub!, style: context.tt.labelSmall,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 10),
          CountUp(value,
              style: valueStyle ?? context.tt.headlineMedium),
          Text(label, style: context.tt.bodySmall,
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );
}

/// Backwards-compatible stat tile (string value).
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const StatTile({super.key, required this.label, required this.value,
    required this.icon});
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconBadge(icon, size: 36),
          const SizedBox(height: 10),
          Text(value, style: context.tt.titleLarge,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(label, style: context.tt.bodySmall),
        ]),
      );
}

/// Animated selectable pill (M3E: selected morphs to filled pill).
class PillChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  const PillChoice({super.key, required this.label, required this.selected,
    required this.onTap, this.icon});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sel = selected;
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: sel && !t.mono ? t.accentGradient : null,
          color: sel ? (t.mono ? context.scheme.primary : null) : t.cardColor,
          borderRadius: BorderRadius.circular(t.mono ? 6 : 999),
          border: Border.all(
              color: sel ? (t.mono ? t.borderColor : Colors.transparent) : t.borderColor,
              width: t.borderWidth),
          boxShadow: sel && !t.mono
              ? const [BoxShadow(color: Color(0x33D6336C), blurRadius: 14, offset: Offset(0, 6))]
              : (t.mono && sel ? t.cardShadow : null),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: sel ? Colors.white : context.scheme.primary),
            const SizedBox(width: 6),
          ],
          Text(label, style: TextStyle(
            fontFamily: _font, fontSize: 13, fontWeight: FontWeight.w700,
            color: sel ? Colors.white : null)),
        ]),
      ),
    );
  }
}

class PillRow extends StatelessWidget {
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onChanged;
  final List<String>? values; // defaults to labels
  const PillRow({super.key, required this.labels, required this.selected,
    required this.onChanged, this.values});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < labels.length; i++)
          PillChoice(
            label: labels[i],
            selected: selected == (values?[i] ?? labels[i]),
            onTap: () => onChanged(values?[i] ?? labels[i]),
          ),
      ]);
}

/// Big gradient CTA.
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;
  const GradientButton({super.key, required this.label, this.icon,
    required this.onPressed, this.busy = false});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onPressed != null && !busy;
    return PressScale(
      haptic: false,
      onTap: enabled
          ? () { HapticFeedback.mediumImpact(); onPressed!(); }
          : () {},
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            gradient: t.accentGradient,
            color: t.mono ? context.scheme.primary : null,
            borderRadius: BorderRadius.circular(t.mono ? 6 : 999),
            border: t.mono ? Border.all(color: t.borderColor, width: t.borderWidth) : null,
            boxShadow: t.mono
                ? t.cardShadow
                : const [BoxShadow(color: Color(0x40D6336C), blurRadius: 20, offset: Offset(0, 10))],
          ),
          child: Center(child: busy
              ? const SizedBox(width: 22, height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) ...[
                    Icon(icon, color: Colors.white, size: 20),
                    const SizedBox(width: 9),
                  ],
                  Text(label, style: const TextStyle(fontFamily: _font,
                      color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                ])),
        ),
      ),
    );
  }
}

/// Player avatar with soft ring; optional Hero.
class AvatarX extends StatelessWidget {
  final String uid;
  final String? url;
  final double size;
  final String? heroTag;
  const AvatarX({super.key, required this.uid, this.url, this.size = 48, this.heroTag});
  @override
  Widget build(BuildContext context) {
    final img = ApiClient.instance.avatarUrl(uid);
    final w = Container(
      width: size, height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: context.isMono ? context.scheme.primary : context.scheme.primary.withOpacity(0.35),
            width: context.isMono ? 1.5 : 2),
      ),
      child: CircleAvatar(
        backgroundColor: context.tokens.accentSoft,
        backgroundImage: NetworkImage(url ?? img),
        onBackgroundImageError: (_, __) {},
        child: Icon(Icons.person_rounded,
            color: context.scheme.primary, size: size * 0.5),
      ),
    );
    return heroTag == null ? w : Hero(tag: heroTag!, child: Material(type: MaterialType.transparency, child: w));
  }
}

/// External vs local split bar.
class SplitBar extends StatelessWidget {
  final int external;
  final int local;
  const SplitBar({super.key, required this.external, required this.local});
  @override
  Widget build(BuildContext context) {
    final total = (external + local) == 0 ? 1 : external + local;
    final ef = external / total;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Row(children: [
        Expanded(flex: (ef * 1000).round().clamp(0, 1000),
            child: Container(height: 10, color: context.scheme.primary)),
        Expanded(flex: ((1 - ef) * 1000).round().clamp(0, 1000),
            child: Container(height: 10,
                color: context.isMono ? const Color(0xFFBDBDBD) : const Color(0xFF8E44EC))),
      ]),
    );
  }
}

/// Progress ring for job targets.
class ProgressRing extends StatelessWidget {
  final double progress; // 0..1
  final double size;
  final Widget? center;
  const ProgressRing({super.key, required this.progress, this.size = 54, this.center});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size, height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(width: size, height: size,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress.clamp(0, 1)),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => CircularProgressIndicator(
                value: v, strokeWidth: 5.5, strokeCap: StrokeCap.round,
                backgroundColor: context.tokens.accentSoft,
                valueColor: AlwaysStoppedAnimation(context.scheme.primary),
              ),
            )),
          if (center != null) center!,
        ]),
      );
}

// =====================================================================
// Loading / empty / error states
// =====================================================================

class _ShimmerWrap extends StatelessWidget {
  final Widget child;
  const _ShimmerWrap({required this.child});
  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: context.isMono ? const Color(0xFFE9E9E4) : const Color(0xFFF6DEE7),
        highlightColor: context.isMono ? const Color(0xFFF7F7F2) : const Color(0xFFFFF4F8),
        child: child,
      );
}

class ShimmerBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;
  const ShimmerBox({super.key, required this.height, this.width, this.radius = 12});
  @override
  Widget build(BuildContext context) => Container(
        height: height, width: width,
        decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(radius)),
      );
}

class ShimmerList extends StatelessWidget {
  final bool grid;
  const ShimmerList({super.key, this.grid = false});
  @override
  Widget build(BuildContext context) => _ShimmerWrap(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 120),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            if (grid) ...[
              const ShimmerBox(height: 120, radius: 24),
              const SizedBox(height: 12),
              Row(children: const [
                Expanded(child: ShimmerBox(height: 104, radius: 24)),
                SizedBox(width: 12),
                Expanded(child: ShimmerBox(height: 104, radius: 24)),
              ]),
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < 5; i++) ...[
              const ShimmerBox(height: 84, radius: 24),
              const SizedBox(height: 12),
            ],
          ],
        ),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? ctaLabel;
  final VoidCallback? onCta;
  const EmptyState({super.key, required this.icon, required this.title,
    this.message, this.ctaLabel, this.onCta});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 92, height: 92,
              decoration: BoxDecoration(
                color: context.tokens.accentSoft,
                borderRadius: BorderRadius.circular(context.isMono ? 8 : 30),
                border: context.isMono
                    ? Border.all(color: context.scheme.primary, width: 1.5) : null,
              ),
              child: Icon(icon, size: 42, color: context.scheme.primary),
            ),
            const SizedBox(height: 18),
            Text(title, style: context.tt.titleLarge, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, style: context.tt.bodySmall, textAlign: TextAlign.center),
            ],
            if (ctaLabel != null && onCta != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(onPressed: onCta,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(ctaLabel!)),
            ],
          ]),
        ),
      );
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Something went wrong',
        message: message,
        ctaLabel: 'Retry',
        onCta: onRetry,
      );
}

Future<bool> confirmDialog(BuildContext context, String title, String body,
    {bool danger = false}) async {
  HapticFeedback.lightImpact();
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: const Color(0xFFE5484D))
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Confirm')),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 9),
        Expanded(child: Text(msg)),
      ]),
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 104),
      duration: const Duration(seconds: 2),
    ));
}

// =====================================================================
// Charts (fl_chart)
// =====================================================================

/// Gradient bar chart for [{label, likes}] items.
class LikesBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final double height;
  const LikesBarChart({super.key, required this.items, this.height = 178});
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return SizedBox(height: height,
          child: const Center(child: Text('No data yet')));
    }
    var maxV = 1.0;
    for (final i in items) {
      final v = (i['likes'] as num?)?.toDouble() ?? 0;
      if (v > maxV) maxV = v;
    }
    final t = context.tokens;
    final barColor = context.scheme.primary;
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: maxV * 1.18,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true, drawVerticalLine: false,
            horizontalInterval: (maxV * 1.18) / 3,
            getDrawingHorizontalLine: (_) => FlLine(
                color: t.mutedText.withOpacity(0.13), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(
              showTitles: true, reservedSize: 26,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= items.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text((items[i]['label'] ?? '').toString(),
                      style: TextStyle(fontFamily: _font, fontSize: 10,
                          fontWeight: FontWeight.w600, color: t.faintText)),
                );
              },
            )),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => context.isMono
                  ? const Color(0xFF1C1C1C) : const Color(0xFF2B1B24),
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                fmtNum(rod.toY.round()),
                const TextStyle(fontFamily: _font, color: Colors.white,
                    fontWeight: FontWeight.w800, fontSize: 13)),
            ),
          ),
          barGroups: [
            for (var i = 0; i < items.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: ((items[i]['likes'] as num?) ?? 0).toDouble(),
                  width: items.length > 10 ? 13 : 20,
                  borderRadius: BorderRadius.vertical(
                      top: Radius.circular(context.isMono ? 2 : 7)),
                  gradient: context.isMono
                      ? null
                      : LinearGradient(
                          colors: [barColor.withOpacity(0.55), barColor],
                          begin: Alignment.bottomCenter, end: Alignment.topCenter),
                  color: context.isMono ? barColor : null,
                  backDrawRodData: BackgroundBarChartRodData(
                      show: true, toY: maxV * 1.18,
                      color: t.accentSoft.withOpacity(0.55)),
                ),
              ]),
          ],
        ),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
      ),
    );
  }
}

/// Compatibility alias — same signature as the v1.0.0 chart.
class SimpleBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const SimpleBarChart({super.key, required this.items});
  @override
  Widget build(BuildContext context) => LikesBarChart(items: items);
}

// =====================================================================
// Floating glass dock (replaces the bottom navigation bar)
// =====================================================================

class DockItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const DockItem(this.icon, this.activeIcon, this.label);
}

class FloatingDock extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<DockItem> items;
  const FloatingDock({super.key, required this.index,
    required this.onSelect, required this.items});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dock = ClipRRect(
      borderRadius: BorderRadius.circular(t.mono ? 10 : 34),
      child: BackdropFilter(
        filter: ImageFilter.blur(
            sigmaX: t.mono ? 0 : 22, sigmaY: t.mono ? 0 : 22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: t.mono ? Colors.white : const Color(0xC7FFFFFF),
            borderRadius: BorderRadius.circular(t.mono ? 10 : 34),
            border: Border.all(color: t.borderColor, width: t.borderWidth),
            boxShadow: t.mono
                ? t.cardShadow
                : const [BoxShadow(color: Color(0x26D6336C),
                    blurRadius: 28, offset: Offset(0, 12))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < items.length; i++)
              _DockButton(item: items[i], selected: i == index,
                  onTap: () => onSelect(i)),
          ]),
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Flexible(child: dock)]),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final DockItem item;
  final bool selected;
  final VoidCallback onTap;
  const _DockButton({required this.item, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: selected ? 15 : 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected && !t.mono ? t.accentGradient : null,
          color: selected && t.mono ? context.scheme.primary : null,
          borderRadius: BorderRadius.circular(t.mono ? 6 : 999),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(selected ? item.activeIcon : item.icon, size: 21,
              color: selected ? Colors.white : t.mutedText),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: selected
                ? Padding(
                    padding: const EdgeInsets.only(left: 7),
                    child: Text(item.label,
                        style: const TextStyle(fontFamily: _font, fontSize: 12.5,
                            fontWeight: FontWeight.w800, color: Colors.white)),
                  )
                : const SizedBox.shrink(),
          ),
        ]),
      ),
    );
  }
}

/// Bottom padding so scroll content clears the floating dock.
const double kDockClearance = 104;
