import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ui.dart';

/// Warna dan gaya yang disamakan dengan situs SAKU (variabel CSS di index.html).
class Tk {
  final bool isDark;
  final Color bg, surface, subtle, text, muted, border, cardBorder;
  final Color green, greenBright, greenSoft, red, redSoft, amber, blue;

  const Tk._({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.subtle,
    required this.text,
    required this.muted,
    required this.border,
    required this.cardBorder,
    required this.green,
    required this.greenBright,
    required this.greenSoft,
    required this.red,
    required this.redSoft,
    required this.amber,
    required this.blue,
  });

  static const lightTk = Tk._(
    isDark: false,
    bg: Color(0xFFF3F6F4),
    surface: Color(0xFFFFFFFF),
    subtle: Color(0xFFEDF2EF),
    text: Color(0xFF0F172A),
    muted: Color(0xFF64748B),
    border: Color(0xFFE2E8F0),
    cardBorder: Color(0xFFE2E8F0),
    green: Color(0xFF15803D),
    greenBright: Color(0xFF16A34A),
    greenSoft: Color(0x2016A34A),
    red: Color(0xFFDC2626),
    redSoft: Color(0x1ADC2626),
    amber: Color(0xFFD97706),
    blue: Color(0xFF0284C7),
  );

  static const darkTk = Tk._(
    isDark: true,
    bg: Color(0xFF070B09),
    surface: Color(0xFF101713),
    subtle: Color(0xFF16211B),
    text: Color(0xFFF8FAFC),
    muted: Color(0xFF94A3B8),
    border: Color(0xFF1E2E25),
    cardBorder: Color(0x3D4ADE80),
    green: Color(0xFF4ADE80),
    greenBright: Color(0xFF4ADE80),
    greenSoft: Color(0x294ADE80),
    red: Color(0xFFF87171),
    redSoft: Color(0x24F87171),
    amber: Color(0xFFFBBF24),
    blue: Color(0xFF38BDF8),
  );

  static Tk of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? darkTk : lightTk;

  LinearGradient get hero => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF22C55E), Color(0xFF10B981), Color(0xFF047857)]
            : const [Color(0xFF16A34A), Color(0xFF15803D), Color(0xFF064E3B)],
      );

  List<Color> get buttonColors =>
      isDark ? const [Color(0xFF4ADE80), Color(0xFF10B981)] : const [Color(0xFF16A34A), Color(0xFF15803D)];
  Color get onButton => isDark ? const Color(0xFF052E16) : Colors.white;
}

ThemeData buildTheme(Brightness b) {
  final t = b == Brightness.dark ? Tk.darkTk : Tk.lightTk;
  final base = ThemeData(
    brightness: b,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16A34A), brightness: b)
        .copyWith(primary: t.greenBright, error: t.red),
  );
  return base.copyWith(
    scaffoldBackgroundColor: t.bg,
    textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(bodyColor: t.text, displayColor: t.text),
  );
}

class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF16A34A), Color(0xFF15803D)],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(Icons.account_balance_wallet_outlined, color: Colors.white, size: size * 0.55),
    );
  }
}

/// Bayangan 3D: "bibir" tegas di bawah ditambah bayangan lembut.
List<BoxShadow> raised(Color edge, {double depth = 4}) => [
      BoxShadow(color: edge, offset: Offset(0, depth)),
      BoxShadow(color: const Color(0x260F172A), blurRadius: depth * 3, offset: Offset(0, depth * 1.6)),
    ];

Color darker(Color c) => Color.lerp(c, Colors.black, 0.32)!;

class Border3D extends OutlineInputBorder {
  const Border3D({super.borderSide, super.borderRadius, super.gapPadding});

  @override
  Border3D copyWith({BorderSide? borderSide, BorderRadius? borderRadius, double? gapPadding}) =>
      Border3D(borderSide: borderSide ?? this.borderSide, borderRadius: borderRadius ?? this.borderRadius, gapPadding: gapPadding ?? this.gapPadding);

  @override
  void paint(Canvas canvas, Rect rect, {double? gapStart, double gapExtent = 0.0, double gapPercentage = 0.0, TextDirection? textDirection}) {
    final box = borderRadius.toRRect(rect);
    final edge = Path.combine(PathOperation.difference, Path()..addRRect(box.shift(const Offset(0, 3))), Path()..addRRect(box));
    canvas.drawPath(edge, Paint()..color = borderSide.color);
    super.paint(canvas, rect, gapStart: gapStart, gapExtent: gapExtent, gapPercentage: gapPercentage, textDirection: textDirection);
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.color});

  @override
  Widget build(BuildContext context) {
    final t = Tk.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? t.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.cardBorder),
        boxShadow: raised(t.isDark ? const Color(0xFF000000) : const Color(0xFFD5DEE9)),
      ),
      child: child,
    );
  }
}

/// Tombol bulat berwarna seperti .btn-primary di situs.
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool danger;
  final IconData? icon;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.danger = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final t = Tk.of(context);
    final colors = danger
        ? (t.isDark ? const [Color(0xFFFF4D4D), Color(0xFFDC2626)] : const [Color(0xFFDC2626), Color(0xFFB91C1C)])
        : t.buttonColors;
    final fg = danger ? Colors.white : t.onButton;
    return Opacity(
      opacity: onPressed == null ? 0.6 : 1,
      // Bayangan di luar Material supaya tidak terpotong.
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(999),
          boxShadow: raised(darker(colors.last)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (loading)
                      SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                    else if (icon != null)
                      Icon(icon, size: 18, color: fg),
                    if (loading || icon != null) const SizedBox(width: 8),
                    Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 14)),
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

ButtonStyle secondaryStyle(BuildContext context, {bool tall = false}) {
  final t = Tk.of(context);
  return OutlinedButton.styleFrom(
    shape: const StadiumBorder(),
    side: BorderSide(color: t.border),
    foregroundColor: t.text,
    backgroundColor: t.surface,
    minimumSize: tall ? const Size.fromHeight(50) : null,
  );
}

/// Tombol ikon bulat seperti .icon-btn di situs.
class RoundIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;
  final double size;

  const RoundIconBtn({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    final t = Tk.of(context);
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          margin: const EdgeInsets.only(left: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.3),
            color: color ?? cGreen,
            boxShadow: raised(darker(color ?? cGreen), depth: 3),
          ),
          child: Icon(icon, size: size * 0.5, color: Colors.white),
        ),
      ),
    );
  }
}

InputDecoration fieldDeco(BuildContext context, String label, {String? hint, Widget? prefix}) {
  final t = Tk.of(context);
  OutlineInputBorder ob(Color c, [double w = 1]) =>
      Border3D(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefix,
    filled: true,
    fillColor: t.subtle,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    border: ob(t.border),
    enabledBorder: ob(t.border),
    focusedBorder: ob(t.greenBright, 1.6),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    labelStyle: TextStyle(color: t.muted, fontWeight: FontWeight.w600),
    hintStyle: TextStyle(color: t.muted.withAlpha(170)),
  );
}
