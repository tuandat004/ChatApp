import 'package:flutter/material.dart';

/// Centralised design-system colours.
/// WHY: putting colours here means redesigning the app is a 1-file change.
class AppColors {
  AppColors._();

  // ─── Brand Palette ───────────────────────────────────────────
  static const Color primary = Color(0xFF6C63FF);       // vibrant indigo
  static const Color primaryDark = Color(0xFF4B44CC);
  static const Color primaryLight = Color(0xFF9D97FF);
  static const Color accent = Color(0xFFFF6584);        // coral accent

  // ─── Backgrounds ─────────────────────────────────────────────
  static const Color scaffoldDark = Color(0xFF0F0F1A);
  static const Color surfaceDark = Color(0xFF1A1A2E);
  static const Color cardDark = Color(0xFF16213E);
  static const Color inputDark = Color(0xFF1F1F35);

  // ─── Message Bubbles ─────────────────────────────────────────
  static const Color bubbleSent = Color(0xFF6C63FF);
  static const Color bubbleReceived = Color(0xFF1F1F35);

  // ─── Text ────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color textHint = Color(0xFF666680);

  // ─── Status ──────────────────────────────────────────────────
  static const Color online = Color(0xFF4CAF50);
  static const Color offline = Color(0xFF9E9E9E);
  static const Color error = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFAB40);
  static const Color success = Color(0xFF69F0AE);

  // ─── Dividers / Borders ──────────────────────────────────────
  static const Color divider = Color(0xFF2A2A45);
  static const Color border = Color(0xFF2E2E4D);

  // ─── Gradients ───────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF9D97FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF0F0F1A), Color(0xFF1A1A2E)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
