import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import 'api.dart';

// =====================================================================
// TSun design system — "Mono" (Material 3, paper-and-ink)
// One theme only. Paper #FDFCF8, ink #1C1C1C, 1.5px ink borders,
// hard offset shadows (3,3), no gradients, no blur, no tint colors.
//
// Corner-radius scale (use only these):
//   kRadiusSm = 4   chips, icon badges, small insets
//   kRadiusMd = 6   cards, buttons, inputs, pills, dock buttons
//   kRadiusLg = 10  sheets, dialogs, dock shell
//   kRadiusHero = 20  the 92px login hero tile only: matches the corner
//                     radius baked into the TS logo artwork (~22% of size)
// Avatars are rounded squares at 30% of their size.
// =====================================================================

const double kRadiusSm = 4;
const double kRadiusMd = 6;
const double kRadiusLg = 10;
const double kRadiusHero = 20;

const Color kInk = Color(0xFF1C1C1C);
const Color kPaper = Color(0xFFFDFCF8);
const Color kMuted = Color(0xFF5A5A5A);
const Color kFaint = Color(0xFF9A9A9A);
const Color kSoft = Color(0xFFEEEEEE);
const Color kOk = Color(0xFF1FAD6B);
const Color kOkDark = Color(0xFF178A54);
const Color kErr = Color(0xFFE5484D);
const Color kErrDark = Color(0xFFC62F35);

/// The single hard shadow used by every raised surface.
const List<BoxShadow> kHardShadow = [
  BoxShadow(color: kInk, blurRadius: 0, offset: Offset(3, 3)),
];

class TsunTokens extends ThemeExtension<TsunTokens> {
  final double cardRadius;
  final Color cardColor;
  final Color borderColor;
  final double borderWidth;
  final List<BoxShadow> cardShadow;
  final Color accentSoft; // neutral icon-chip / inset background
  final Color mutedText;
  final Color faintText;
  const TsunTokens({
    required this.cardRadius,
    required this.cardColor,
    required this.borderColor,
    required this.borderWidth,
    required this.cardShadow,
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

InputDecorationTheme _inputTheme() {
  OutlineInputBorder b(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(kRadiusMd),
      borderSide: BorderSide(color: c, width: w));
  return InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: b(kInk, 1.2),
    enabledBorder: b(kInk, 1.2),
    focusedBorder: b(kInk, 1.8),
    errorBorder: b(kErr, 1.4),
    focusedErrorBorder: b(kErr, 1.8),
    labelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w600, fontSize: 14),
    floatingLabelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700,
        fontSize: 13, color: kInk),
    hintStyle: TextStyle(fontFamily: _font, fontWeight: FontWeight.w500,
        color: kInk.withOpacity(0.45)),
  );
}

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kInk,
    brightness: Brightness.light,
  ).copyWith(
    surface: kPaper,
    primary: kInk,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFEAEAEA),
    secondary: kInk,
    error: kInk,
  );
  const tokens = TsunTokens(
    cardRadius: kRadiusMd,
    cardColor: Colors.white,
    borderColor: kInk,
    borderWidth: 1.5,
    cardShadow: kHardShadow,
    accentSoft: kSoft,
    mutedText: kMuted,
    faintText: kFaint,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kPaper,
    fontFamily: _font,
    textTheme: _typeScale(kInk, kMuted),
    extensions: const [tokens],
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        side: const BorderSide(color: kInk, width: 1.5),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kPaper,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: kInk,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark),
      titleTextStyle: TextStyle(fontFamily: _font, color: kInk,
          fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3),
    ),
    inputDecorationTheme: _inputTheme(),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusMd)),
      side: const BorderSide(color: kInk, width: 1.2),
      backgroundColor: Colors.white,
      selectedColor: kInk,
      labelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700, fontSize: 13),
      secondaryLabelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w700,
          fontSize: 13, color: Colors.white),
      checkmarkColor: Colors.white,
      showCheckmark: false,
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(0, 54),
      textStyle: const TextStyle(fontFamily: _font, fontSize: 15.5, fontWeight: FontWeight.w800),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusMd)),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 50),
      side: const BorderSide(color: kInk, width: 1.5),
      textStyle: const TextStyle(fontFamily: _font, fontSize: 14, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusMd)),
    )),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      textStyle: const TextStyle(fontFamily: _font, fontSize: 13.5, fontWeight: FontWeight.w700),
    )),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? Colors.white : kInk),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? kInk : Colors.white),
      trackOutlineColor: WidgetStateProperty.all(kInk),
    ),
    dividerTheme: const DividerThemeData(color: kInk, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kInk,
      contentTextStyle: const TextStyle(fontFamily: _font, color: Colors.white,
          fontWeight: FontWeight.w600, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusSm)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          side: BorderSide(color: kInk, width: 1.5),
          borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusLg))),
      dragHandleColor: kInk,
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: kInk, width: 1.5)),
      titleTextStyle: const TextStyle(fontFamily: _font, color: kInk,
          fontSize: 19, fontWeight: FontWeight.w800),
      contentTextStyle: const TextStyle(fontFamily: _font, color: kInk,
          fontSize: 14.5, fontWeight: FontWeight.w500, height: 1.4),
    ),
  );
}

// =====================================================================
// Components
// =====================================================================

/// Page background: plain paper.
class PaperBackground extends StatelessWidget {
  final Widget child;
  const PaperBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: context.scheme.surface, child: child);
}

/// The one card used everywhere. White with ink border + hard shadow;
/// [dark] fills it solid ink (hero cards — text inside must be white).
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool dark;
  const GlassCard({super.key, required this.child,
    this.padding = const EdgeInsets.all(18), this.onTap, this.dark = false});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: dark ? context.scheme.primary : t.cardColor,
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

/// A frame styled exactly like the floating bottom dock's shell
/// (see [FloatingDock]): white surface, [kRadiusLg] corners, ink border,
/// the single hard offset shadow. Wraps content that should sit inside
/// a dock-like box (e.g. a horizontally scrolling filter row).
class DockBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const DockBox({super.key, required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 8)});
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kRadiusLg),
        border: Border.all(color: t.borderColor, width: t.borderWidth),
        boxShadow: t.cardShadow,
      ),
      child: child,
    );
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
  final double size;
  const IconBadge(this.icon, {super.key, this.size = 42});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: context.tokens.accentSoft,
        borderRadius: BorderRadius.circular(kRadiusSm),
        border: Border.all(color: context.scheme.primary, width: 1.2),
      ),
      child: Icon(icon, size: size * 0.52, color: context.scheme.primary),
    );
  }
}

/// Bento stat tile with animated count-up.
class BentoTile extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final String? sub;
  final TextStyle? valueStyle;
  const BentoTile({super.key, required this.label, required this.value,
    required this.icon, this.sub, this.valueStyle});
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            IconBadge(icon, size: 36),
            const Spacer(),
            if (sub != null)
              Flexible(child: Text(sub!, style: context.tt.labelSmall,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 8),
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

/// Animated selectable pill: selected fills solid ink.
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
          color: sel ? context.scheme.primary : t.cardColor,
          borderRadius: BorderRadius.circular(kRadiusMd),
          border: Border.all(color: t.borderColor, width: t.borderWidth),
          boxShadow: sel ? t.cardShadow : null,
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

/// Big solid-ink CTA.
class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;
  const PrimaryButton({super.key, required this.label, this.icon,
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
            color: context.scheme.primary,
            borderRadius: BorderRadius.circular(kRadiusMd),
            border: Border.all(color: t.borderColor, width: t.borderWidth),
            boxShadow: t.cardShadow,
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

/// Player avatar: rounded square, corner radius = 30% of size, ink border.
///
/// The person glyph is a placeholder ONLY: it shows while the image is
/// loading or when it fails / is absent — never on top of a loaded image.
/// (Previously a CircleAvatar carried both a backgroundImage and a child
/// icon, so the glyph always rendered over the photo.)
class AvatarX extends StatelessWidget {
  final String uid;
  final String? url;
  final double size;
  final String? heroTag;
  const AvatarX({super.key, required this.uid, this.url, this.size = 48, this.heroTag});
  @override
  Widget build(BuildContext context) {
    final radius = size * 0.3;
    final placeholder = ColoredBox(
      color: context.tokens.accentSoft,
      child: Center(child: Icon(Icons.person_rounded,
          color: context.scheme.primary, size: size * 0.5)),
    );
    final w = Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: context.tokens.accentSoft,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: context.scheme.primary, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.network(
          url ?? ApiClient.instance.avatarUrl(uid),
          width: size, height: size,
          fit: BoxFit.cover,
          frameBuilder: (_, child, frame, wasSynchronouslyLoaded) =>
              (wasSynchronouslyLoaded || frame != null) ? child : placeholder,
          errorBuilder: (_, __, ___) => placeholder,
        ),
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
            child: Container(height: 10, color: const Color(0xFFBDBDBD))),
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
        baseColor: const Color(0xFFE9E9E4),
        highlightColor: const Color(0xFFF7F7F2),
        child: child,
      );
}

class ShimmerBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;
  const ShimmerBox({super.key, required this.height, this.width, this.radius = kRadiusMd});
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
              const ShimmerBox(height: 120),
              const SizedBox(height: 12),
              Row(children: const [
                Expanded(child: ShimmerBox(height: 104)),
                SizedBox(width: 12),
                Expanded(child: ShimmerBox(height: 104)),
              ]),
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < 5; i++) ...[
              const ShimmerBox(height: 84),
              const SizedBox(height: 12),
            ],
          ],
        ),
      );
}

/// Shimmer placeholder cards with no scroll view of their own — for use
/// as children inside another scroll view (e.g. a single-scroll page).
class ShimmerCards extends StatelessWidget {
  final int count;
  const ShimmerCards({super.key, this.count = 5});
  @override
  Widget build(BuildContext context) => _ShimmerWrap(
        child: Column(children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const ShimmerBox(height: 84),
          ],
        ]),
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
                borderRadius: BorderRadius.circular(kRadiusLg),
                border: Border.all(color: context.scheme.primary, width: 1.5),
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
              ? FilledButton.styleFrom(backgroundColor: kErr)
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

/// One bar of a [LikesBarChart]: a value plus the real calendar date
/// the bar belongs to, so the axis can generate its own labels.
class ChartBar {
  /// The bar's date — a day, a week's start, or a month's start,
  /// depending on the chart. Null when the caller couldn't parse one;
  /// the axis then falls back to [label].
  final DateTime? date;
  final int likes;

  /// Full human label for the tooltip (e.g. a week's date range).
  /// When null, the tooltip falls back to the bar's formatted date.
  final String? tooltip;

  /// Raw fallback axis text, used only when [date] is null.
  final String? label;
  const ChartBar({this.date, required this.likes, this.tooltip, this.label});
}

/// How a [LikesBarChart] renders its x-axis labels.
enum ChartLabelMode {
  /// Day numbers only ("24", "26", "2"); the short month name replaces
  /// the number on the 1st of a month and on the first visible label.
  dayNumbers,

  /// "Nov 2026" style labels — one per monthly bar, never skipped.
  monthYear,
}

const List<String> kShortMonthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const List<String> _fullMonthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String shortMonthName(int month) => kShortMonthNames[month - 1];

/// "24 Nov 2026"
String fullDateLabel(DateTime d) =>
    '${d.day} ${shortMonthName(d.month)} ${d.year}';

/// "Nov 2026"
String monthYearLabel(DateTime d) =>
    '${shortMonthName(d.month)} ${d.year}';

/// X-axis labels for day/week bars. At most [maxLabels] entries are
/// non-null (the rest are hidden so labels never collide); all bars are
/// kept regardless. A shown label is the short month name when it is
/// the first shown label or its date is the 1st of a month — otherwise
/// just the day number: Nov, 26, 28, 30, 2 … 30, Dec, 2, 3.
/// Bars without a date fall back to their raw [ChartBar.label].
List<String?> dayAxisLabels(List<ChartBar> bars, {int maxLabels = 7}) {
  final n = bars.length;
  final step = n <= maxLabels ? 1 : (n / maxLabels).ceil();
  var firstShown = true;
  return List<String?>.generate(n, (i) {
    if (i % step != 0) return null;
    final d = bars[i].date;
    if (d == null) return bars[i].label;
    final isFirst = firstShown;
    firstShown = false;
    if (isFirst || d.day == 1) return shortMonthName(d.month);
    return '${d.day}';
  });
}

/// Best-effort date parsing for chart data: ISO strings ("2026-11-02",
/// "2026-11"), ISO week keys ("2026-W45" → that week's Monday), epoch
/// numbers (seconds or milliseconds), and loose English labels
/// ("Nov 2 – Nov 8, 2026" → Nov 2; "November 2026" → Nov 1).
DateTime? parseChartDate(dynamic v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  if (v is num) {
    if (v <= 0) return null;
    final ms = v > 1000000000000 ? v.toInt() : (v * 1000).toInt();
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  final iso = DateTime.tryParse(s);
  if (iso != null) return iso;
  // DateTime.tryParse rejects year-month-only keys ("2026-11").
  final ym = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(s);
  if (ym != null) {
    return DateTime(int.parse(ym.group(1)!), int.parse(ym.group(2)!));
  }
  final wk = RegExp(r'^(\d{4})-W(\d{1,2})$').firstMatch(s);
  if (wk != null) {
    final year = int.parse(wk.group(1)!);
    final week = int.parse(wk.group(2)!);
    // Monday of ISO week 1 is the Monday of the week containing Jan 4.
    final jan4 = DateTime(year, 1, 4);
    final week1Monday = jan4.subtract(Duration(days: jan4.weekday - 1));
    return week1Monday.add(Duration(days: (week - 1) * 7));
  }
  return _parseLooseDate(s);
}

DateTime? _parseLooseDate(String s) {
  final lower = s.toLowerCase();
  var month = 0;
  String? monthToken;
  for (var m = 0; m < 12 && month == 0; m++) {
    for (final name in [_fullMonthNames[m], kShortMonthNames[m]]) {
      if (lower.contains(name.toLowerCase())) {
        month = m + 1;
        monthToken = name;
        break;
      }
    }
  }
  if (month == 0 || monthToken == null) return null;
  final yearMatch = RegExp(r'\b(?:19|20)\d{2}\b').firstMatch(s);
  if (yearMatch == null) return null;
  final year = int.parse(yearMatch.group(0)!);
  // Drop the month name and year, then the first remaining 1–2 digit
  // number is the day ("Nov 2 – Nov 8, 2026" → 2). Month-only labels
  // ("November 2026") have none and land on the 1st.
  var rest = s.replaceFirst(
      RegExp(RegExp.escape(monthToken), caseSensitive: false), ' ');
  rest = rest.replaceFirst(yearMatch.group(0)!, ' ');
  var day = 1;
  final dm = RegExp(r'\b(\d{1,2})\b').firstMatch(rest);
  if (dm != null) {
    final d = int.parse(dm.group(1)!);
    if (d >= 1 && d <= 31) day = d;
  }
  return DateTime(year, month, day);
}

/// The start date of an analytics period map: explicit date fields
/// first, then the period key, then its human label.
DateTime? periodStartDate(Map<dynamic, dynamic> p) {
  for (final k in ['start', 'from', 'date', 'day']) {
    final d = parseChartDate(p[k]);
    if (d != null) return d;
  }
  return parseChartDate(p['key']) ?? parseChartDate(p['label']);
}

/// Bar chart fed with real dates; the x-axis labels are generated from
/// them (see [ChartLabelMode]) instead of pre-formatted strings.
class LikesBarChart extends StatelessWidget {
  final List<ChartBar> bars;
  final double height;
  final ChartLabelMode labelMode;
  const LikesBarChart({super.key, required this.bars, this.height = 178,
      this.labelMode = ChartLabelMode.dayNumbers});
  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) {
      return SizedBox(height: height,
          child: const Center(child: Text('No data yet')));
    }
    var maxV = 1.0;
    for (final b in bars) {
      if (b.likes > maxV) maxV = b.likes.toDouble();
    }
    // Generate the axis labels from the bar dates: day mode applies
    // the day-number/month-name rule with skipping; month mode labels
    // every bar (there are only a few) with "Nov 2026".
    final labels = labelMode == ChartLabelMode.monthYear
        ? <String?>[
            for (final b in bars)
              b.date != null ? monthYearLabel(b.date!) : b.label,
          ]
        : dayAxisLabels(bars);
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
                if (i < 0 || i >= bars.length) return const SizedBox.shrink();
                final label = labels[i];
                if (label == null || label.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text(label,
                      style: TextStyle(fontFamily: _font, fontSize: 10,
                          fontWeight: FontWeight.w600, color: t.faintText)),
                );
              },
            )),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => kInk,
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              getTooltipItem: (g, gi, rod, ri) {
                const numStyle = TextStyle(fontFamily: _font,
                    color: Colors.white,
                    fontWeight: FontWeight.w800, fontSize: 13);
                if (gi < 0 || gi >= bars.length) {
                  return BarTooltipItem(fmtNum(rod.toY.round()), numStyle);
                }
                final bar = bars[gi];
                // Keep the full date (or the week's range) in the
                // tooltip, above the big number.
                final tip = bar.tooltip ??
                    (bar.date == null
                        ? null
                        : labelMode == ChartLabelMode.monthYear
                            ? monthYearLabel(bar.date!)
                            : fullDateLabel(bar.date!));
                if (tip == null || tip.isEmpty) {
                  return BarTooltipItem(fmtNum(rod.toY.round()), numStyle);
                }
                return BarTooltipItem(
                  tip,
                  const TextStyle(fontFamily: _font, color: Colors.white70,
                      fontWeight: FontWeight.w600, fontSize: 10.5),
                  children: [
                    TextSpan(
                        text: '\n${fmtNum(rod.toY.round())}',
                        style: numStyle),
                  ],
                );
              },
            ),
          ),
          barGroups: [
            for (var i = 0; i < bars.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: bars[i].likes.toDouble(),
                  width: bars.length > 10 ? 13 : 20,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(2)),
                  color: barColor,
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

/// Compatibility alias — same item maps as the v1.0.0 chart; the dates
/// are parsed out of each item's day/date/label fields.
class SimpleBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const SimpleBarChart({super.key, required this.items});
  @override
  Widget build(BuildContext context) => LikesBarChart(bars: [
        for (final i in items)
          ChartBar(
            date: parseChartDate(i['day'] ?? i['date'] ?? i['label']),
            likes: asInt(i['likes']),
            label: i['label']?.toString(),
          ),
      ]);
}

// =====================================================================
// Floating dock (replaces the bottom navigation bar)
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
    final dock = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kRadiusLg),
        border: Border.all(color: t.borderColor, width: t.borderWidth),
        boxShadow: t.cardShadow,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < items.length; i++)
          _DockButton(item: items[i], selected: i == index,
              onTap: () => onSelect(i)),
      ]),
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
          color: selected ? context.scheme.primary : null,
          borderRadius: BorderRadius.circular(kRadiusMd),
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
