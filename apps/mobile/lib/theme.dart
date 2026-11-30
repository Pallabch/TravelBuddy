import 'package:material_ui/material_ui.dart';

const paper = Color(0xFFF3EEE4);
const card = Color(0xFFFFFCF5);
const ink = Color(0xFF13263A);
const stamp = Color(0xFFB73A2B);
const muted = Color(0xFF5C6570);
const line = Color(0xFFD0C3AA);
const sky = Color(0xFF2F6F8F);

ThemeData travelTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: stamp,
      primary: stamp,
      surface: card,
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: ink, fontSize: 16, height: 1.35),
      bodySmall: TextStyle(color: muted, fontSize: 13, height: 1.35),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: stamp,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
