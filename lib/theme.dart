import 'package:material_ui/material_ui.dart';

const bgColor = Color(0xFF0E0B1F);
const cardColor = Color(0xFF1D1740);
const cardColor2 = Color(0xFF2A2258);
const neonPink = Color(0xFFFF4FD8);
const neonCyan = Color(0xFF2DE2FF);
const neonYellow = Color(0xFFFFD93D);
const neonGreen = Color(0xFF7CFF6B);
const neonRed = Color(0xFFFF5470);
const choiceColors = [neonPink, neonCyan, neonYellow, neonGreen];

ThemeData gameTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: neonPink, brightness: Brightness.dark).copyWith(
    primary: neonPink,
    secondary: neonCyan,
    surface: cardColor,
  );
  final round = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: bgColor,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
    ),
    cardTheme: CardThemeData(color: cardColor, elevation: 0, shape: round),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: neonPink,
        foregroundColor: Colors.black,
        disabledBackgroundColor: cardColor2,
        disabledForegroundColor: Colors.white38,
        minimumSize: const Size(0, 56),
        shape: round,
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: cardColor2,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 56),
        elevation: 0,
        shape: round,
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: neonCyan,
        side: const BorderSide(color: neonCyan, width: 2),
        minimumSize: const Size(0, 56),
        shape: round,
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: neonCyan)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardColor,
      hintStyle: const TextStyle(color: Colors.white38),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: neonCyan, width: 2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

BoxDecoration glowBox(Color color, {double radius = 20, Color fill = cardColor}) {
  return BoxDecoration(
    color: fill,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: color, width: 2),
    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18)],
  );
}

Widget neonTitle(String text, double size) {
  return ShaderMask(
    shaderCallback: (rect) => const LinearGradient(colors: [neonPink, neonCyan]).createShader(rect),
    child: Text(text, style: TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: Colors.white)),
  );
}

Color avatarColor(String text) {
  var sum = 0;
  for (final c in text.codeUnits) {
    sum += c;
  }
  return choiceColors[sum % choiceColors.length];
}
